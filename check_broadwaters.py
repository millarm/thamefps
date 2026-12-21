"""Compare both reconstructions on the original, unsplit survey sample."""
import json

import numpy as np
import rasterio
import shapely as sh

import broadwaters
from check_windows import read
from national_grid import registration
import roofs

with open('town.json') as f:
    roofs.lon, roofs.lat = json.load(f)['origin']
with open('survey.json') as f:
    buildings = json.load(f)['buildings']
with open('roofs.json') as f:
    models = json.load(f)
with rasterio.open('build/ground.tif') as ground, rasterio.open('build/surface.tif') as top:
    assert top.transform == ground.transform and top.crs.to_epsg() == 27700
    roofs.grid = top.transform
    roofs.surface = top.read(1)-ground.read(1)

original = sh.Polygon([(199.36, 506.54), (195, 518.05), (207.95, 522.95), (212.3, 511.44)])
points, z, train = roofs.samples(original, registration(legacy=True))
points, z = points[~train], z[~train]
assert len(z) == 27
# The previous fit used a pair of equal slopes either side of the centre valley.
parts = next(p for kind, p, _ in roofs.candidates(original) if kind == 'double')
old = roofs.mesh(original, ('double', parts, 3.179, 3.446))
before = abs(roofs.mesh_height(points, old)-z)
# Retain ground returns in the open court in the comparison.
predicted = np.zeros(len(z))
plans = {b['id']: sh.Polygon(b['points']) for b in buildings if b['id'] in broadwaters.HEIGHTS}
assert set(plans) == set(broadwaters.HEIGHTS)
assert 20 < original.area-sh.union_all(list(plans.values())).area < 21
for key, poly in plans.items():
    assert poly.difference(original).area < .001
    assert all(poly.intersection(other).area < .001 for k, other in plans.items() if k != key)
    mask = sh.contains_xy(poly, *points.T)
    predicted[mask] = roofs.mesh_height(points[mask], models[str(key)])
after = abs(predicted-z)
for label, errors in [('paired', before), ('split', after)]:
    print(label, len(errors), 'cells, median / mean / maximum absolute error (m)',
          np.round([np.median(errors), errors.mean(), errors.max()], 3))
assert np.median(after) < .3 and after.mean() < .6

# In the fixed street view sample each first-floor light, with brick directly
# beneath it. The original shallow eave suppressed the entire upper storey.
front = read('build/broad-front.png')


def colour(image, x, y):
    _, height, width = image.shape
    i, j = round(width*x), round(height*y)
    return np.median(image[:, j-10:j+10, i-10:i+10], axis=(1, 2))


for x in [.22, .32, .455, .66, .82]:
    glass = colour(front, x, .45)
    brick = colour(front, x, .58)
    assert glass[2]-glass[0] > 12 and brick[0]-brick[2] > 40, (x, glass, brick)
print('Verified all five upper lights and the brick band below')

garden = read('build/broad-garden.png')
for y in [.54, .58, .64, .70]:
    red, green, blue = colour(garden, .535, y)
    assert green > max(red, blue)+10, (y, red, green, blue)
east = colour(garden, .36, .54)
west = colour(garden, .66, .54)
assert east[2] > east[0]+4 and west[0] > west[2]+8
print('Verified exposed lawn between pitched and flat extensions')
