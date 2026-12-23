"""Put front doors where the files in areas/ say they are.

An entry's "doors" is "left", "centre" or "right" as seen from the street, or
a list with one value for each house from the left (null keeps a door). Sides
use the same offset as the generated doors, so a house keeps its layout and is
only mirrored. homes.py applies this at the end. To preview one area:

    build/geo/bin/python -B area_doors.py     (then rebuild)
    git checkout homes.json                   (before committing)
"""
import json
from pathlib import Path

import numpy as np
import shapely as sh


def wanted():
    for f in sorted(Path('areas').glob('*.json')):
        for key, row in json.loads(f.read_text()).items():
            if row.get('doors'):
                yield int(key), row['doors']


def apply(plans, town, buildings):
    """plans maps an integer id to its frontage, as in homes.json."""
    roads = [r for r in town['roads'] if r['width'] >= 3.5 or not r.get('grass') and not r.get('parkWalk')]
    lines = [sh.LineString(r['points']) for r in roads]
    near = sh.STRtree(lines)
    ids = [b['id'] for b in buildings]
    walls = sh.STRtree([sh.Polygon(b['points']).buffer(0) for b in buildings])
    moved = 0
    for key, places in wanted():
        h = plans[key]
        assert not any(q in h for q in ('wing', 'garageRun', 'marston')), f'{key} has a model of its own'
        a, b = np.array(h['a']), np.array(h['b'])
        length = np.linalg.norm(b-a)
        u = (b-a)/length
        n = np.array([-u[1], u[0]])
        limits = [0, *h['splits'], length]
        count = len(h['runs'])
        places = [places]*count if isinstance(places, str) else places
        assert len(places) == count, f'{key} has {count} houses'
        doors = []
        for j, (lo, hi) in enumerate(zip(limits, limits[1:])):
            side = 1 if (key+j) % 2 == 0 else -1
            off = min((hi-lo)*.263, 2.4)
            old = h['doors'][j] if 'doors' in h else h.get('door', side*off)
            new = {'left': -off, 'centre': 0., 'right': off, None: old}[places[j]]
            doors.append(round(float(new), 3))
            if abs(new-old) < .02:
                continue
            moved += 1
            door = a+u*((lo+hi)/2+new)
            ray = sh.LineString([door+n*.09, door+n*19])
            found = []
            for i in near.query(ray, predicate='intersects'):
                end = lines[i].intersection(ray).distance(sh.Point(door))-roads[i]['width']/2
                path = sh.LineString([door+n*.09, door+n*max(end, .2)])
                if 1.1 < end < 16 and all(ids[k] == key for k in walls.query(path.buffer(.52, cap_style='flat'), predicate='intersects')):
                    wide = all(ids[k] == key for k in walls.query(path.buffer(1.38, cap_style='flat'), predicate='intersects'))
                    found.append((round(end, 2), wide))
            h['runs'][j], wide = min(found, default=(0, False))
            h['drives'][j] = bool(h['drives'][j] and wide)
        h['doors'] = doors
        h.pop('door', None)
    print('Doors moved for local entries', moved)


if __name__ == '__main__':
    load = lambda f: json.loads(Path(f).read_text())
    town = load('town.json')
    plans = {int(k): v for k, v in load('homes.json').items()}
    apply(plans, town, town['buildings']+load('survey.json')['buildings'])
    Path('homes.json').write_text(json.dumps(plans, separators=(',', ':'), sort_keys=True))
