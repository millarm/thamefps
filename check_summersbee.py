"""Audit the Pearce Court courtyard without filling the inner OS ring."""
import json
from pathlib import Path

import numpy as np
import rasterio
import shapefile
import shapely as sh
from national_grid import registration
from check_windows import read, height


def load(path):
    return json.loads(Path(path + '.json').read_text())


town, survey = load('town'), load('survey')
lon, lat = town['origin']
tx = registration()
east, north = tx.transform(lon, lat)
layer = 'build/os.zip/OS OpenMap Local (ESRI Shape File) SP/data/SP_Building.shp'
with shapefile.Reader(layer) as source:
    item, = [f for f in source.iterShapeRecords(bbox=(east-65, north-480, east+65, north-340))
             if f.record['ID'] == '2C0A7035-CBF4-4A14-A235-23AB55E42679']
a, b = tx.transform(*np.array(item.shape.points).T, direction='INVERSE')
outline = np.column_stack(((a-lon)*69060, (lat-b)*111260))
shell, garden = np.split(outline, list(item.shape.parts)[1:])
reference = sh.Polygon(shell, [garden])
origin = shell[5]
u = shell[6]-origin
u /= np.linalg.norm(u)
n = u[::-1]*[-1, 1]
plans = sh.polygons(np.array(load('build/summersbee')))
model = sh.union_all(plans)
assert len(plans) == 9 and model.is_valid and len(model.interiors) == 1
assert sh.Polygon(town['boundary']).contains(model)
core = sh.Polygon(garden).buffer(-1.5)
assert core.disjoint(model)
old = [sh.Polygon(b['points']).buffer(0) for b in town['buildings']+survey['buildings'] if b['id'] != 9000001274]
old.extend(sh.Polygon(p) for p in load('build/windmill'))
assert min(sh.distance(old, model)) > .5
assert not sh.contains_xy(model, *np.array(survey['trees'])[:, :2].T).any()
# Approach the photographed garden from the named road. Test the
# horizontal clearance against the new walls, older blocks and stems.
route = sh.LineString([origin+u*x+n*d for x, d in
                       [(29, -5), (29, 4), (30.7, 9), (33, 14), (46.56, 15), (46.56, 21)]])
nearby = sh.points(np.array(survey['trees'])[:, :2])
clearance = min(route.distance(model), min(sh.distance(old, route)),
                sh.distance(nearby, route).min())
print('Approach to east garden, length and wall or stem clearance', round(route.length, 2), round(clearance, 2))
assert clearance > 1.1
overlap = model.intersection(reference).area
print('OS, model, common area and inner garden m²',
      np.round([reference.area, model.area, overlap, sh.Polygon(model.interiors[0]).area], 2))
assert overlap > .84*reference.area and overlap > .89*model.area
streets = load('streets')
for part in ['walk', 'road']:
    faces = np.array(streets[part])
    local = sh.polygons(faces[np.linalg.norm(faces[:, 0]-origin, axis=1)<85])
    clearance = sh.distance(model, local).min()
    print(part, 'minimum separation', round(clearance, 3))
    assert clearance > .32
    if part == 'walk':
        path = sh.LineString([origin+u*x-n*2.16 for x in [0, 24.8]])
        print('Pavement coverage', path.intersection(sh.union_all(local)).length)
        assert sh.union_all(local).covers(path)

# At a cross-gable the higher of the two slopes is visible to the survey.
with rasterio.open('build/ground.tif') as dtm, rasterio.open('build/surface.tif') as dsm:
    assert dtm.transform == dsm.transform and dtm.crs.to_epsg() == 27700
    i, j = dtm.index(east-65, north-340)
    z = dsm.read(1, window=rasterio.windows.Window(j, i, 130, 140))
    rr, cc = np.indices(z.shape)
    a, b = tx.transform(dtm.transform.c+cc+j+.5, dtm.transform.f-rr-i-.5, direction='INVERSE')
xy = np.stack(((a-lon)*69060, (lat-b)*111260), axis=-1)
mask = sh.contains_xy(model.buffer(-.65), xy[:, :, 0], xy[:, :, 1])
points = xy[mask]
predicted = np.full(len(points), -np.inf)
projected = []
for tri in np.array(load('build/summersbee-roofs')):
    basis = tri[:, [0, 2]]
    projected.append(sh.Polygon(basis))
    s, t = np.linalg.solve((basis[1:]-basis[0]).T, (points-basis[0]).T)
    inside = (s >= 0) & (t >= 0) & (s+t <= 1)
    h = (1-s-t)*tri[0, 1]+s*tri[1, 1]+t*tri[2, 1]
    predicted[inside] = np.maximum(predicted[inside], h[inside])
assert model.symmetric_difference(sh.union_all(projected)).area < .001
assert np.isfinite(predicted).all()
errors = abs(predicted+survey['elevation'][110*311+155]/100-z[mask])
print('Roof samples', len(errors), 'median and p90 error', np.percentile(errors, [50, 90]).round(3))
assert len(errors)>540 and np.median(errors)<.38 and np.percentile(errors, 90)<.98
for shot in ['front', 'east', 'garden', 'roofs']:
    rgb = read('build/summer-'+shot+'.png')
    assert rgb.shape == (3, 800, 1200) and rgb.std() > 25

# Approximate camera fitted to the Tim Russ garden photograph (1024 x 681).
# The two projecting gables are measured from the exported scene. Compare
# their two peaks, three eaves, two footings and the lower doorway.

grid = np.array(survey['elevation']).reshape(-1, 311)/100
eye = origin+51.12*u+12.44*n
forward = origin+42.549*u+20.839*n-eye
forward /= np.linalg.norm(forward)
right = forward[::-1]*[-1, 1]
pitch = .10685
focal = 400/np.tan(np.deg2rad(64.204)/2)
eye_y = height(eye, grid)+1.54


def project(p, y):
    d = (p-eye)@forward
    side = (p-eye)@right
    dy = y-eye_y
    scale = focal/(d*np.cos(pitch)+dy*np.sin(pitch))
    return np.array([600+side*scale, 400+scale*(d*np.sin(pitch)-dy*np.cos(pitch))])


triangles = np.array(load('build/summersbee-roofs')).reshape(9, 4, 3, 3)
def end(i):
    vertices = triangles[i]
    return vertices[2, 2], vertices[0, 1], vertices[0, 2]


def screen(vertex, h=None):
    p = vertex[[0, 2]]
    return project(p, vertex[1]+grid[110, 155] if h is None else height(p, grid)+h)


left, right_end, apex = end(8)
_, corner, peak = end(7)
projected = np.array([screen(left), screen(right_end), screen(right_end, 0), screen(apex),
                      screen(apex, .15), screen(peak), screen(corner), screen(corner, 0)])
photo = np.array([[442,363],[599,355],[599,462],[508,276],[506,441],[593,223],[683,278],[683,449]])
delta = np.linalg.norm(projected*[1024/1200,681/800]-photo, axis=1)
print('Photo alignment in reference pixels', delta.round(2))
assert max(delta) < 14

# Find each peak again on the rendered skyline. A camera change or an
# occluder can break this even if the numeric roof export still matches.
image = read('build/summer-photo.png')
assert image.shape == (3, 800, 1200)
sky = (image[2]-image[0] > 13) & (image[2] > 155)
for index in [3, 5]:
    x, y = projected[index]
    xs = np.arange(round(x)-9, round(x)+10)
    edge = (~sky[:, xs]).argmax(axis=0)
    top = edge.min()
    peak_pixel = np.array([xs[edge == top].mean(), top])
    deviation = np.linalg.norm(peak_pixel*[1024/1200, 681/800]-photo[index])
    print('Rendered apex', peak_pixel.round(2), 'photo error', round(deviation, 2))
    assert abs(top-y)<6 and deviation<10
