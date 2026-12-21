"""Check Windmill Road against the OS footprint, EA surface and reverse garden photo."""
import json
from pathlib import Path

import numpy as np
import rasterio
import shapefile
import shapely as sh
from national_grid import registration
from check_windows import height, read


def load(name):
    return json.loads(Path(name + '.json').read_text())


town, survey = load('town'), load('survey')
grid = np.array(survey['elevation']).reshape(-1, 311)/100
lon, lat = town['origin']
tx = registration()
east, north = tx.transform(lon, lat)
layer = 'build/os.zip/OS OpenMap Local (ESRI Shape File) SP/data/SP_Building.shp'
features = {}
with shapefile.Reader(layer) as source:
    for f in source.iterShapeRecords(bbox=(east+5, north-455, east+60, north-370)):
        a, b = tx.transform(*np.array(f.shape.points).T, direction='INVERSE')
        features[f.record['ID']] = np.column_stack(((a-lon)*69060, (lat-b)*111260))
reference = sh.Polygon(features['FEEB0FC5-0C73-4980-B0F2-473F097114FD'])
west = features['2C0A7035-CBF4-4A14-A235-23AB55E42679']
origin = west[5]
u = west[6]-origin
u /= np.linalg.norm(u)
n = u[::-1]*[-1, 1]


def at(x, d):
    return origin+x*u+d*n


plans = [sh.Polygon(p) for p in load('build/windmill')]
model = sh.union_all(plans)
original, = [b for b in survey['buildings'] if b['id'] == 9000001274]
flat = sh.Polygon(original['points'])
assert len(plans) == 6 and model.is_valid and model.geom_type == 'Polygon'
assert sh.Polygon(town['boundary']).contains(model)
others = [sh.Polygon(b['points']).buffer(0) for b in town['buildings']+survey['buildings']
          if b['id'] != 9000001274]
others.extend(sh.Polygon(p) for p in load('build/summersbee'))
assert min(sh.distance(others, model)) > .5
assert not sh.contains_xy(model, *np.array(survey['trees'])[:, :2].T).any()
print('OS, old and new area in m²', np.round([reference.area, flat.area, model.area], 2))
for footprint in [flat, model]:
    print('Common area and symmetric difference', round(reference.intersection(footprint).area, 2),
          round(reference.symmetric_difference(footprint).area, 2))
assert model.symmetric_difference(reference).area < flat.symmetric_difference(reference).area
streets = load('streets')
for part in ['walk', 'road']:
    faces = np.array(streets[part])
    local = sh.polygons(faces[np.linalg.norm(faces[:, 0]-at(49, 5), axis=1)<90])
    separation = sh.distance(model, local).min()
    print(part, 'minimum separation', round(separation, 3))
    assert separation > .15
    if part == 'walk':
        path = sh.LineString([at(67.19, -13), at(67.778, 29)])
        print('Pavement coverage', path.intersection(sh.union_all(local)).length)
        assert sh.union_all(local).covers(path)

with rasterio.open('build/surface.tif') as dsm:
    assert dsm.crs.to_epsg() == 27700
    i, j = dsm.index(east-10, north-350)
    z = dsm.read(1, window=rasterio.windows.Window(j, i, 90, 110))
    rr, cc = np.indices(z.shape)
    a, b = tx.transform(dsm.transform.c+cc+j+.5, dsm.transform.f-rr-i-.5, direction='INVERSE')
xy = np.stack(((a-lon)*69060, (lat-b)*111260), axis=-1)
mask = sh.contains_xy(model.buffer(-.65), xy[:, :, 0], xy[:, :, 1])
points = xy[mask]
predicted = np.full(len(points), -np.inf)
projected = []
for tri in np.array(load('build/windmill-roofs')):
    basis = tri[:, [0, 2]]
    matrix = (basis[1:]-basis[0]).T
    if abs(np.linalg.det(matrix)) < 1e-6:
        continue
    projected.append(sh.Polygon(basis))
    s, t = np.linalg.solve(matrix, (points-basis[0]).T)
    inside = (s >= 0) & (t >= 0) & (s+t <= 1)
    h = (1-s-t)*tri[0, 1]+s*tri[1, 1]+t*tri[2, 1]
    predicted[inside] = np.maximum(predicted[inside], h[inside])
assert model.symmetric_difference(sh.union_all(projected)).area < .001
assert np.isfinite(predicted).all()
errors = abs(predicted+grid[110, 155]-z[mask])
common = sh.contains_xy(flat.buffer(-.65), *points.T)
old_height = height(np.mean(original['points'], axis=0), grid)+load('roofs')['9000001274']['base']
old_errors = abs(old_height-z[mask][common])
print('All roof samples', len(errors), 'median and p90 error', np.percentile(errors, [50, 90]).round(3))
print('Common samples', common.sum(), 'mean error before and after',
      np.round([old_errors.mean(), errors[common].mean()], 3))
assert len(errors)>530 and np.median(errors)<.31 and np.percentile(errors, 90)<.8
assert errors[common].mean() < .6*old_errors.mean()

# Camera fitted to the reverse garden view in the Tim Russ listing.
# Use the actual triangle export, not the survey targets, to project
# the stepped eaves. Photo dimensions are 1024 x 681.
eye = at(42.175, 29.089)
forward = at(47.614, 18.393)-eye
forward /= np.linalg.norm(forward)
right = forward[::-1]*[-1, 1]
pitch = .113
focal = 400/np.tan(np.deg2rad(70.333)/2)
eye_y = height(eye, grid)+2.03
vertices = np.array(load('build/windmill-roofs')).reshape(-1, 3)


def screen(x, d, ground=False):
    target = at(x, d)
    delta = vertices[:, [0, 2]]-target
    j = np.argmin(np.linalg.norm(delta, axis=1))
    assert np.linalg.norm(delta[j]) < .001
    point = vertices[j, [0, 2]]
    y = height(point, grid) if ground else vertices[j, 1]+grid[110, 155]
    depth = (point-eye)@forward
    side = (point-eye)@right
    dy = y-eye_y
    scale = focal/(depth*np.cos(pitch)+dy*np.sin(pitch))
    return np.array([600+side*scale, 400+scale*(depth*np.sin(pitch)-dy*np.cos(pitch))])


projected = np.array([screen(44.82, 11.86), screen(44.82, 11.86, True),
                      screen(50.24, 21), screen(50.24, 23.66), screen(50.24, 23.66, True)])
ref = np.array([[345, 292], [345, 459], [649, 371], [782, 359], [800, 514]])
delta = np.linalg.norm(projected*[1024/1200, 681/800]-ref, axis=1)
print('Return and stair corners in reference pixels', delta.round(2))
assert max(delta)<24

# Read the vertical edge where the hip projects in front of the link.
# Compare the visible return in the game to the photograph independently
# of the numeric geometry export. Sample above the bench and below the fascia.
garden = read('build/windmill-garden.png')
assert garden.shape == (3, 800, 1200)
scale = 1200/1024
x = int(ref[0, 0]*scale)
strip = garden[:, 402:451, x-18:x+18]
jump = abs(np.diff(strip, axis=2)).mean(axis=(0, 1))
edge = (jump.argmax()+x-17.5)/scale
print('Garden return in rendered and reference pixels', round(edge, 2), ref[0, 0])
assert jump.max() > 19 and abs(edge-ref[0, 0]) < 10
for shot in ['front', 'road', 'aerial']:
    frame = read('build/windmill-'+shot+'.png')
    assert frame.shape == (3, 800, 1200) and frame.std() > 27
