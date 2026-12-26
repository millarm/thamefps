"""Put front doors where the files in areas/ say they are.

An entry's "doors" is "left", "centre" or "right" as seen from the street, or
a list with one value for each house from the left (null keeps a door). Sides
use the same offset as the generated doors, so a house keeps its layout and is
only mirrored. homes.py applies this at the end. To preview one area:

An entry can also correct the frontage itself. "faces" is the compass direction
("n", "ne", "e" ...) of the real front, for a house whose doors were put on an
end wall. "homes" is the real number of houses in the building. Both give an
even split and no drives. "width" is the length of the real front in metres, to
choose between walls that face the same way. An entry with both can stand in for a front that
homes.py did not find.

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


COMPASS = ('n', 'ne', 'e', 'se', 's', 'sw', 'w', 'nw')


def refront(plans, buildings, roads, lines, near, walls, ids):
    """Move a frontage to another wall, or divide it into another number of houses."""
    outlines = {b['id']: b['points'] for b in buildings}
    changed = 0
    for f in sorted(Path('areas').glob('*.json')):
        for key, row in json.loads(f.read_text()).items():
            if not row.get('faces') and not row.get('homes'):
                continue
            key = int(key)
            if key not in plans:
                # No wall looks straight at a road, so the entry decides both.
                assert row.get('faces') and row.get('homes'), f'{key} has no front'
                corner = outlines[key][0]
                plans[key] = dict(a=corner, b=corner, splits=[], runs=[], drives=[], style='south' if corner[1] > 250 else 'brick')
            h = plans[key]
            assert not any(q in h for q in ('wing', 'garageRun', 'marston')), f'{key} has a model of its own'
            a, b = np.array(h['a']), np.array(h['b'])
            count = row.get('homes', len(h['runs']))
            if row.get('faces'):
                angle = COMPASS.index(row['faces'])*np.pi/4
                wanted = np.array([np.sin(angle), -np.cos(angle)])
                corners = np.array(outlines[key])
                if sh.is_ccw(sh.LinearRing(corners)):
                    corners = corners[::-1]
                def suits(wall):
                    d = wall[1]-wall[0]
                    length = np.linalg.norm(d)
                    return length*max(0, np.array([-d[1], d[0]])@wanted/length)**2
                sides = [w for w in zip(corners, np.roll(corners, -1, axis=0))
                         if 'width' not in row or abs(np.linalg.norm(w[1]-w[0])-row['width']) < .3]
                a, b = max(sides, key=suits)
            length = np.linalg.norm(b-a)
            if (np.allclose(a, h['a'], atol=.01) and np.allclose(b, h['b'], atol=.01) and count == len(h['runs'])):
                continue
            assert 3.35 < length/count < 18.5, f'{key} has {length:.1f} m for {count} houses'
            changed += 1
            u = (b-a)/length
            n = np.array([-u[1], u[0]])
            pitch = length/count
            off = min(pitch*.263, 2.4)
            runs, narrow = [], False
            for j in range(count):
                door = a+u*((j+.5)*pitch+(1 if (key+j) % 2 == 0 else -1)*off)
                run, _, i = approach(door, n, key, roads, lines, near, walls, ids)
                runs.append(run)
                narrow |= i is not None and roads[i]['width'] < 3.5
            h.update(a=a.tolist(), b=b.tolist(), splits=[round(float(j*pitch), 3) for j in range(1, count)],
                     runs=runs, drives=[False]*count)
            for q in ('doors', 'door', 'footpath'):
                h.pop(q, None)
            if narrow:
                h['footpath'] = True
    print('Frontages corrected for local entries', changed)


def approach(door, n, key, roads, lines, near, walls, ids):
    """Free length from a door to the nearest road, room for a drive, and the road."""
    ray = sh.LineString([door+n*.09, door+n*19])
    found = []
    for i in near.query(ray, predicate='intersects'):
        end = lines[i].intersection(ray).distance(sh.Point(door))-roads[i]['width']/2
        path = sh.LineString([door+n*.09, door+n*max(end, .2)])
        if 1.1 < end < 16 and all(ids[k] == key for k in walls.query(path.buffer(.52, cap_style='flat'), predicate='intersects')):
            wide = all(ids[k] == key for k in walls.query(path.buffer(1.38, cap_style='flat'), predicate='intersects'))
            found.append((round(end, 2), wide, int(i)))
    return min(found, default=(0, False, None))


def apply(plans, town, buildings):
    """plans maps an integer id to its frontage, as in homes.json."""
    roads = [r for r in town['roads'] if r['width'] >= 3.5 or not r.get('grass') and not r.get('parkWalk')]
    lines = [sh.LineString(r['points']) for r in roads]
    near = sh.STRtree(lines)
    ids = [b['id'] for b in buildings]
    walls = sh.STRtree([sh.Polygon(b['points']).buffer(0) for b in buildings])
    refront(plans, buildings, roads, lines, near, walls, ids)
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
            door = a+u*((lo+hi)/2+doors[-1])
            h['runs'][j], wide, _ = approach(door, n, key, roads, lines, near, walls, ids)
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
