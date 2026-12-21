"""Measure the Blake Way reconstruction over the original OS outline."""
import json

import numpy as np
import rasterio
import shapely as sh

import blake
import roofs
from national_grid import registration


def load(name):
    with open(name+'.json') as f:
        return json.load(f)


town, survey, homes, models = map(load, ['town', 'survey', 'homes', 'roofs'])
roofs.lon, roofs.lat = town['origin']
with rasterio.open('build/ground.tif') as ground, rasterio.open('build/surface.tif') as top:
    assert top.transform == ground.transform and top.crs.to_epsg() == 27700
    roofs.grid = top.transform
    roofs.surface = top.read(1)-ground.read(1)

outline = sh.Polygon([(654.6, -143.33), (662.32, -152.54), (632.45, -177.6), (624.73, -168.4)])
data = roofs.samples(outline, registration(legacy=True))
points, z, train = data
model = roofs.fit(outline, {'id': 9000000648, 'height': 2.2}, data)
a, b = np.array(outline.exterior.coords)[1:3]
old = roofs.mesh(outline, roofs.street_gable(a, b, data, model))
assert old['base'] == 3.584 and max(v[2] for v in old['vertices']) == 3.562
previous = roofs.mesh_height(points, old)
current = np.zeros_like(previous)
addresses = (np.loadtxt('build/thame-points.csv', delimiter=',')[:, ::-1]-town['origin'])*[69060, -111260]
road = sh.union_all([sh.LineString(r['points']) for r in town['roads'] if r['name']=='Blake Way'])
gardens = sh.points([[p['x'], p['z']] for p in load('gardens')])
boundary = sh.Polygon(town['boundary']).buffer(0)
blocks, drives, paths = [], [], []
neighbours = sh.STRtree([sh.Polygon(b['points']).buffer(0) for b in town['buildings']+survey['buildings']
                         if b['id'] not in blake.houses])
for key in blake.houses:
    building, = [b for b in survey['buildings'] if b['id']==key]
    poly = sh.Polygon(building['points'])
    mask = sh.contains_xy(poly, *points.T)
    current[mask] = roofs.mesh_height(points[mask], models[str(key)])
    home = homes[str(key)]
    a, b = np.array(home['a']), np.array(home['b'])
    u = (b-a)/np.linalg.norm(b-a)
    n = u[::-1]*[-1, 1]
    wing = home['wing']
    assert wing['mono'] and wing['garage']
    centre = a+u*wing['x']
    mouth = centre+n*wing['depth']
    lower = sh.LineString([centre, mouth]).buffer(wing['half'], cap_style='flat')
    mask = sh.contains_xy(lower, *points.T)
    depth = np.sum((mouth-points[mask])*n, axis=1)
    current[mask] = 2.54+(wing['peak']-2.54)*depth/wing['depth']
    block = sh.union(poly, lower)
    assert sh.contains_xy(block, *addresses.T).sum()==1
    assert boundary.covers(block) and not neighbours.query(block, predicate='intersects').size
    door = a+(b-a)*(.237 if key%2 else .763)
    path = sh.LineString([door, door+n*home['runs'][0]]).buffer(.485, cap_style='flat')
    paths.append(path)
    if blocks:
        assert 1.3 < blocks[-1].distance(block) < 1.8
    blocks.append(block)
    end = wing['driveEnd']
    assert abs(road.distance(sh.Point(end))-2.7)<.015
    drive = sh.LineString([mouth, end]).buffer(1.48, cap_style='flat')
    assert boundary.covers(drive) and not sh.contains(drive, gardens).any()
    drives.append(drive)
area = sh.union_all(blocks)
access = sh.union_all(drives+paths)
assert area.intersection(access).area < .001
assert abs(access.area-sum(p.area for p in drives+paths)) < .001
assert not neighbours.query(access, predicate='intersects').size
print('Exposed former footprint (m²)', round(outline.difference(area).area, 2))
for label, pred in [('single', previous), ('split', current)]:
    error = abs(pred-z)
    for subset in [error, error[~train]]:
        print(label, len(subset), 'cells, median / mean / p90 / max absolute height differences (m)',
              np.round([np.median(subset), subset.mean(), np.percentile(subset, 90), subset.max()], 3))
    assert np.isfinite(error).all()
assert len(error)==395 and len(error[~train])==78
assert np.median(error[~train])<.10 and error[~train].mean()<.60
assert error.mean()<.35*abs(previous-z).mean()


def views():
    from check_windows import read
    street, centre, above = [read('build/blake-'+name+'.png') for name in ('street', 'centre', 'roofs')]
    assert all(im.shape==(3, 800, 1200) for im in (street, centre, above))
    # Blue and red shutters alternate near the turning head. Check the
    # centre plot again from opposite its drive.
    for image, x, y, channel in [(street, 122, 515, 0), (street, 524, 509, 2),
                                  (street, 804, 514, 0), (centre, 616, 548, 0),
                                  (centre, 1096, 566, 2)]:
        colour = np.median(image[:, y-20:y+20, x-20:x+20], axis=(1, 2))
        assert colour[channel]>colour[2-channel]+18, colour
    # At eye height the gutter is below the upper sill. The darker tiled
    # plane spans most of the width above the middle shutter.
    grey = centre[:, :, 535:725].mean(axis=(0, 2))
    assert grey[378:386].mean() > grey[408:470].mean()+32
    assert grey[480:486].mean() > grey[408:470].mean()+22
    # Four grass lanes separate the five drives beyond the projecting roofs.
    r, g, b = above[:, 621:646]
    grass = (g>1.14*r) & (g>1.15*b)
    for x in [166, 451, 719, 983]:
        assert grass[:, x-10:x+10].mean()>.95, x
    for x in [65, 263, 615, 812, 1070]:
        assert grass[:, x-16:x+16].mean()<.02, x
    print('Verified shutters, lower roof, five drive surfaces and four grass breaks')


if __name__ == '__main__':
    import sys
    if '--views' in sys.argv:
        views()
