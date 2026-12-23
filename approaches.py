"""End the paving before each house where it meets the kerb.

homes.py measures one length for a drive or path, along its middle. A house
at an angle to the road needs a longer and a shorter side, or a corner of the
paving lies on the carriageway. This measures both sides against the drawn
road. Run it after homes.py and split_drives.py.
"""
import json
from pathlib import Path

import numpy as np
import shapely as sh

from annexes import divide

DRIVE, PATH = 2.72, .97


def load(name):
    return json.loads(Path(f'{name}.json').read_text())


def ends(road, door, along, out, run, width):
    """Lengths at both sides, a little longer or as short as the road demands."""
    found = []
    for s in (-.5, 0, .5):
        p = door+along*width*s
        ray = sh.LineString([p+out*.1, p+out*(run+1.2)])
        hit = ray.intersection(road)
        found.append(run if hit.is_empty else hit.distance(sh.Point(p)))
    left, middle, right = found
    # On a curved kerb the straight end must also clear the middle.
    over = max(0, (left+right)/2-middle)
    return [round(max(.3, e-over-.02), 2) for e in (left, right)]


def main():
    town, survey, homes, roofs, streets = map(load, ('town', 'survey', 'homes', 'roofs', 'streets'))
    divide(town, survey, homes, roofs)
    road = sh.union_all([sh.Polygon(q).buffer(0) for q in streets['road']])
    sh.prepare(road)
    out, before, after = {}, [], []
    for key, h in homes.items():
        a, b = np.array(h['a']), np.array(h['b'])
        length = np.linalg.norm(b-a)
        u = (b-a)/length
        n = np.array([-u[1], u[0]])
        limits = [0, *h['splits'], length]
        rows = []
        for j, (lo, hi) in enumerate(zip(limits, limits[1:])):
            run = h['runs'][j]
            if run <= 1.8:
                rows.append([0, 0])
                continue
            side = 1 if (int(key)+j) % 2 == 0 else -1
            door = a+u*((lo+hi)/2+(h['doors'][j] if 'doors' in h else h.get('door', side*min((hi-lo)*.263, 2.4))))
            width = DRIVE if h['drives'][j] else PATH
            l, r = ends(road, door, u, n, run, width)
            rows.append([l, r])
            half = u*width/2
            before.append(sh.Polygon([door-half, door+half, door+half+n*run, door-half+n*run]).intersection(road).area)
            after.append(sh.Polygon([door-half, door+half, door+half+n*r, door-half+n*l]).intersection(road).area)
        out[key] = rows
    garages = load('split_drives')
    for o in garages:
        if o['doors']:
            p, n = np.array(o['p']), np.array(o['n'])
            o['ends'] = ends(road, p, np.array([n[1], -n[0]]), n, o['run']+.12, o['width'])
    Path('split_drives.json').write_text('[\n'+',\n'.join(json.dumps(o) for o in garages)+'\n]\n')
    Path('approaches.json').write_text(json.dumps(out, separators=(',', ':'))+'\n')
    before, after = np.array(before), np.array(after)
    print(len(before), 'approaches, on the road before and after:', (before > .02).sum(), (after > .02).sum(),
          'largest overlap (m2)', before.max().round(2), after.max().round(3))


if __name__ == '__main__':
    main()
