"""Measure the playable line against the exported footways and check both previews."""
import json
from pathlib import Path

import numpy as np
import shapely as sh
from check_windows import read

roads = json.loads(Path('town.json').read_text())['roads']
points = np.array(json.loads(Path('build/courses.json').read_text())['Swan Walk'])
assert points.shape == (10, 2)
route = sh.LineString(points)
assert route.is_simple and round(route.length) == 61
# The covered sections are unnamed. Join the five footway fragments
# endpoint to endpoint, with the OSM courtyard perimeter excluded.
walk = [points[0].tolist()]
for j in [1, 2, 6, 7, 8]:
    end = points[j].tolist()
    [link] = [r['points'] for r in roads if r['width'] == 1.8
              and r['points'][-1] == walk[-1] and r['points'][0] == end]
    walk.extend(link[-2::-1])
[lane] = [r['points'][:3] for r in roads if r['width'] == 3.5
          and r['points'][0] == walk[-1] and r['points'][2] == points[-1].tolist()]
for name, actual, reference, limit in [('Footway', points[:-1], walk, .25),
                                        ('Lane', points[-2:], lane, .45)]:
    error = sh.hausdorff_distance(sh.LineString(actual), sh.LineString(reference), densify=.05)
    print(f'{name} centreline deviation {error:.3f} m')
    assert error < limit

dx, dy = np.ptp(points, axis=0)
scale = min(196/(dx+10), 116/(dy+10))
offset = points-(points.min(axis=0)+points.max(axis=0))/2
for name, width in [('course-8', 1024), ('walk-compact', 800)]:
    menu = read('build/'+name+'.png')
    assert menu.shape[2] == width
    for i, (x, y) in enumerate(np.rint([width-149, 136]+offset*scale).astype(int)):
        red, green, blue = menu[:, y-2:y+2, x-2:x+2].mean(axis=(1, 2))
        if i == 0:
            assert red > 210 and red > blue+80
        else:
            assert green > 175 and blue > red+45, (name, i, red, green, blue)
    print(name, 'verified start and nine targets')

# These encounters start with armour. Look for both the orange core and
# cyan ring as the sight comes up, including under each low ceiling.
for site in ['hotel', 'shops', 'turn', 'passage', 'lane']:
    r, g, b = read('build/walk-'+site+'.png')[:, 238:322, 472:552]
    core = np.count_nonzero((r > 212) & (g > 65) & (g < 157) & (b < 86))
    ring = np.count_nonzero((r < 80) & (g > 161) & (b > 153))
    assert core >= 150 and ring >= 30, (site, core, ring)
    print(site, 'core and armour pixels', core, ring)
