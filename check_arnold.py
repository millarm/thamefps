"""Audit the entire former Arnold Way block, including exposed ground."""
import json

import numpy as np
import rasterio
import shapely as sh

import arnold
from national_grid import registration
import roofs


def load(name):
    with open(name+'.json') as f:
        return json.load(f)


town = load('town')
roofs.lon, roofs.lat = town['origin']
with rasterio.open('build/ground.tif') as ground, rasterio.open('build/surface.tif') as top:
    assert top.transform == ground.transform and top.crs.to_epsg() == 27700
    roofs.grid = top.transform
    roofs.surface = top.read(1)-ground.read(1)

models, homes = load('roofs'), load('homes')
outline = sh.Polygon([(-133.01, 402.58), (-137.8, 414.36), (-107.25, 426.8), (-102.45, 415.02)])
points, z, train = roofs.samples(outline, registration(legacy=True))
parts = next(p for kind, p, _ in roofs.candidates(outline) if kind == 'gable')
old = roofs.mesh(outline, ('gable', parts, 3.311, 4.853))
previous = roofs.mesh_height(points, old)
plans = {b['id']: sh.Polygon(b['points']) for b in load('survey')['buildings']
         if b['id'] in arnold.ranges}
assert set(plans) == set(arnold.ranges)
assert {key for key in plans if str(key) in homes} == {arnold.WEST, arnold.MIDDLE, arnold.EAST}
addresses = (np.loadtxt('build/thame-points.csv', delimiter=',')[:, ::-1]-town['origin'])*[69060, -111260]
inside = addresses[sh.contains_xy(outline, *addresses.T)]
assert len(inside) == 3
for key in (arnold.WEST, arnold.MIDDLE, arnold.EAST):
    assert sh.contains_xy(plans[key], *inside.T).sum() == 1
current = np.zeros_like(previous)
for key, poly in plans.items():
    assert all(poly.intersection(other).area < .001 for k, other in plans.items() if k != key)
    mask = sh.contains_xy(poly, *points.T)
    current[mask] = roofs.mesh_height(points[mask], models[str(key)])
    if key in (arnold.CENTRAL_SIDE, arnold.EAST_SIDE):
        a, b = np.array(poly.exterior.coords)[:2]
        u = (b-a)/np.linalg.norm(b-a)
        n = u[::-1]*[-1, 1]
        run = 6.43 if key == arnold.CENTRAL_SIDE else 6.66
        drive = sh.LineString([(a+b)/2, (a+b)/2+n*run]).buffer(1.28, cap_style='flat')
        assert drive.intersection(sh.union_all(list(plans.values()))).area < .001
        end = sh.Point((a+b)/2+n*run)
        assert any(abs(sh.LineString(r['points']).distance(end)-1.75) < .01
                   for r in town['roads'] if r['width'] == 3.5)
print('Exposed former footprint (m²)', round(outline.difference(sh.union_all(list(plans.values()))).area, 2))
for label, pred in [('single', previous), ('split', current)]:
    error = abs(pred-z)
    for subset in [error, error[~train]]:
        print(label, len(subset), 'cells, median / mean / p90 absolute height differences (m)',
              np.round([np.median(subset), subset.mean(), np.percentile(subset, 90)], 3))
    assert np.isfinite(error).all()
assert len(error) == 355 and len(error[~train]) == 71
assert np.median(error[~train]) < .2 and error[~train].mean() < .75
assert error.mean() < .5*abs(previous-z).mean()


def views():
    from check_windows import read
    street = read('build/arnold-street.png')
    centre = read('build/arnold-centre.png')
    above = read('build/arnold-roofs.png')
    assert all(im.shape == (3, 800, 1200) for im in [street, centre, above])
    # Blue and green shutters seen obliquely from the junction.
    for x, y, channel in [(552, 497, 2), (811, 509, 1)]:
        colour = np.median(street[:, y-6:y+6, x-6:x+6], axis=(1, 2))
        assert colour[channel] > colour[0]+12, colour
    # From directly across the spur, the brick drive reaches the shutter.
    red, green, blue = np.median(centre[:, 729:741, 364:376], axis=(1, 2))
    assert red > green+12 and green > blue+6
    # Trace the centre of the middle footpath. The old planting layer
    # placed a shrub over its midpoint when the front entrance moved.
    for y in range(540, 666, 5):
        x = round(714+.22*(y-515))
        red, green, blue = np.median(above[:, y-3:y+4, x-5:x+6], axis=(1, 2))
        assert red > green > blue and green > 135, (x, y, red, green, blue)
    # Two distinct grass breaks interrupt the three long tiled ranges.
    r, g, b = above[:, 243:255]
    grass = (g > r*1.14) & (g > b*1.12)
    for x in [490, 786]:
        assert grass[:, x-12:x+12].mean() > .95
    for x in [310, 680, 968]:
        assert grass[:, x-60:x+60].mean() < .02
    print('Verified both shutters, central paving and breaks between roof ranges')


if __name__ == '__main__':
    import sys
    if '--views' in sys.argv:
        views()
