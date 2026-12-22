"""Check the kerbside cars against the lidar grids and the drawn streets."""
import json
from pathlib import Path

import numpy as np
import shapely as sh

import frontages as F
from kerb_cars import FIRST, SURFACE, fit, record

cars = F.load('kerb_cars')
assert cars == [record(f) for f in fit()], 'Run kerb_cars.py again'
p, u = (np.array([c[k] for c in cars]) for k in ('p', 'u'))
assert np.allclose(np.hypot(*u.T), 1, atol=1e-3)
n = np.stack([-u[:, 1], u[:, 0]], 1)
bodies = [sh.LineString([a - 2.13 * b, a + 2.13 * b]).buffer(.9, cap_style='flat') for a, b in zip(p, u)]
road = sh.union_all(list(sh.polygons(np.array(F.streets['road'])))).buffer(.03)
walls = sh.union_all([sh.Polygon(b['points']) for b in F.town['buildings'] + F.survey['buildings']])
paths = sh.union_all([sh.LineString(r['points']) for r in F.town['roads'] if r['width'] < 3.5])
assert all(road.covers(b) for b in bodies)
assert min(b.distance(walls) for b in bodies) > .5 and min(b.distance(paths) for b in bodies) > .9
tree = sh.STRtree(bodies)
assert len(tree.query(bodies, predicate='intersects')[0]) == len(bodies)

# The survey should show a car near each one, and rarely in the same places
# moved along the road by a few car lengths.
def seen(q):
    d = np.stack(np.meshgrid(np.arange(-1.5, 1.6, .5), np.arange(-1.5, 1.6, .5)), -1).reshape(-1, 2)
    h = [F.rise(q + a * u + b * n, 'surface') for a, b in d]
    return ((np.array(h) > 1.0) & (np.array(h) < 2.3)).any(0)


here, away = seen(p).mean(), np.mean([seen(p + s * u).mean() for s in (-13, 13)])
print(f'{len(cars)} cars. Car-height return nearby: {here:.1%}; 13 m along the road: {away:.1%}')
assert here > .97 and away < .5
