"""Audit the four field frames exported by the native test against OSM and EA."""
import json
from pathlib import Path
import xml.etree.ElementTree as ET

import numpy as np
from pyproj import Transformer
import rasterio
from shapely import contains_xy
from shapely.geometry import LineString, Polygon

town = json.loads(Path("town.json").read_text())
perimeter = Polygon(town["boundary"])
lon, lat = town["origin"]
osm = ET.parse("thame.osm")
nodes = {n.get("id"): ((float(n.get("lon")) - lon) * 69060,
                       (lat - float(n.get("lat"))) * 111260) for n in osm.findall("node")}
plans = json.loads(Path("build/fields.json").read_text())
ids = [1452032639, 1452032640, 97418063, 1452032641]
assert len(plans) == len(ids)
east, north = Transformer.from_crs(4326, 27700, always_xy=True).transform(lon, lat)
with rasterio.open("build/ground.tif") as dtm, rasterio.open("build/first.tif") as first:
    assert dtm.transform == first.transform and dtm.crs.to_epsg() == 27700
    i, j = dtm.index(east-1380, north-130)
    win = rasterio.windows.Window(j, i, 550, 340)
    g = dtm.read(1, window=win)
    h = first.read(1, window=win) - g
    r, c = np.indices(g.shape)
    e, n = dtm.window_transform(win) * (c+.5, r+.5)
    x, y = Transformer.from_crs(27700, 4326, always_xy=True).transform(e, n)
    x, y = (x-lon)*69060, (lat-y)*111260

for key, plan in zip(ids, plans):
    way = osm.find(f"way[@id='{key}']")
    tags = {t.get("k"): t.get("v") for t in way.findall("tag")}
    ref = Polygon([nodes[n.get("ref")] for n in way.findall("nd")])
    field = Polygon(plan)
    assert field.is_valid and perimeter.contains(field)
    separation = perimeter.boundary.distance(field)
    assert separation > 12
    overlap = ref.intersection(field).area / ref.union(field).area
    assert overlap > .99
    assert all(field.distance(LineString(road["points"])) > road["width"]/2 for road in town["roads"])
    inside = contains_xy(field.buffer(-1), x, y)
    assert np.count_nonzero(inside) > .75*field.area
    print(key, tags['sport'], f'{overlap:.3%} overlap, {separation:.2f} m inside, '
          f'{g[inside].min():.2f} to {g[inside].max():.2f} m ODN')
    if key == 1452032640:
        route = LineString(json.loads(Path('build/courses.json').read_text())['Touchline'])
        assert len(route.coords) == 13 and route.is_simple
        # The orthogonal horizontal components of a flight are 2.46 and
        # 0.95 m times sine and cosine. Include 1.2 m for rotor clearance.
        sweep = route.buffer(2.46+1.2)
        assert ref.contains(sweep) and perimeter.contains(sweep)
        print(f'Touchline {route.length:.2f} m, centreline {route.distance(ref.boundary):.2f} m '
              f'inside rugby pitch, flight envelope {sweep.distance(perimeter.boundary):.2f} m inside boundary')
    if key == 1452032639:
        a, b, d, c = np.asarray(plan)
        u = (c-a) / np.linalg.norm(c-a)
        mid = np.mean(plan, axis=0)
        along = (x-mid[0])*u[0]+(y-mid[1])*u[1]
        across = -(x-mid[0])*u[1]+(y-mid[1])*u[0]
        for sign in (-1, 1):
            # Select returns near the ends of the mapped ground independently
            # of the fitted bar positions. These are one-metre cells.
            band = (abs(along-50*sign) < 4) & (abs(across) < 8) & (h > 1.3)
            residual = abs(along[band] - (sign*50.3-1.6))
            print('Goal', sign, len(residual), 'cells, median longitudinal residual',
                  round(np.median(residual), 2), 'm')
            assert len(residual) >= 5 and np.median(residual) < .4

# Compare visible posts with the positions projected from the exported site
# axes. Test the elevation change between the eye and each goal as well.
from check_windows import height, read

elevation = np.array(json.loads(Path('survey.json').read_text())['elevation']).reshape(-1, 311)/100
focal = 400 / np.tan(np.deg2rad(53/2))
for name, plan, eye, aim, goal, w, top, pitch in [
        ('football', plans[0], (-38, 7, 1.68), -51.9, (-51.9, 2.1), 3.715, 2.44, -.036),
        ('rugby', plans[1], (31, -7, 1.70), 50, (50, 0), 2.80, 9.5, .098),
        ('hockey', plans[2], (29, 7, 1.68), 45.7, (45.7, 0), 1.855, 2.14, -.042)]:
    a, b, d, c = np.array(plan)
    u, v = (c-a)/np.linalg.norm(c-a), (b-a)/np.linalg.norm(b-a)
    origin = np.mean(plan, axis=0)
    pos = origin + u*eye[0] + v*eye[1]
    forward = origin + aim*u - pos
    forward /= np.linalg.norm(forward)
    right = forward[::-1] * [-1, 1]
    post = origin + goal[0]*u + goal[1]*v
    level = height(post, elevation)-height(pos, elevation)-eye[2]
    rgb = read('build/' + name + '.png')
    grey = rgb.mean(axis=0)
    for sign in (-1, 1):
        ray = post + sign*w*v - pos
        rise = level + np.linspace(.22, top-.1, 60)
        z = (ray@forward)*np.cos(pitch) + rise*np.sin(pitch)
        px = np.rint(599.5 + focal*(ray@right)/z).astype(int)
        py = np.rint(399.5 - focal*(rise*np.cos(pitch)-(ray@forward)*np.sin(pitch))/z).astype(int)
        assert np.all((py >= 0) & (py < 800))
        # Sample across the upright and compare it with the background
        # on either side. The rugby posts are darker than the sky above
        # the horizon but brighter than the grass, so compare row by row.
        profile = np.array([grey[py, px+k] for k in range(-13, 14)])
        contrast = np.abs(profile-profile[[0, -1]].mean(axis=0)).mean(axis=1)
        peak = contrast[11:16].max()
        background = np.median(contrast[[1, 3, 5, 21, 23, 25]])
        print(name, sign, 'post contrast', round(peak, 1), 'background', round(background, 1))
        assert peak > 30 and peak > 2.5*background

# Compare each user-facing route marker with the measured course coordinates.
points = np.asarray(route.coords)
bounds = np.array(plans[1])
extent = np.ptp(bounds, axis=0)
scale = min(196/(extent[0]+10), 116/(extent[1]+10))
offset = points - (bounds.min(axis=0)+bounds.max(axis=0))/2
for name, width in [('course-6',1024), ('touchline-compact',800)]:
    menu = read('build/'+name+'.png')
    assert menu.shape[2] == width
    for i, (x, y) in enumerate(np.rint([width-149,136]+offset*scale).astype(int)):
        red, green, blue = menu[:,y-2:y+2,x-2:x+2].mean(axis=(1,2))
        if i == 0:
            assert red > 210 and red > blue+80
        else:
            assert green > 175 and blue > red+45, (name,i,x,y,red,green,blue)
    print(name, 'verified start and all twelve drone positions')

# Compare the off-screen chevron with the centred opening view.
def cue(name, x, y):
    red, green, blue = read('build/'+name+'.png')[:,y-17:y+17,x-17:x+17]
    return np.count_nonzero((red>230)&(abs(green-157)<15)&(abs(blue-96)<15))

for direction, x, y in [('left',358,268), ('right',666,268), ('up',512,132)]:
    ink = cue('touchline-'+direction, x, y)
    print(direction, 'turn cue pixels', ink)
    assert ink > 75 and cue('start-6', x, y) < 10
