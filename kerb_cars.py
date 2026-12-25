"""Find cars parked along residential streets in the 1 m lidar grids.

A parked car is an isolated solid rise about 4 m long, 2 m wide and 1.5 m high.
Each one is compared with a car-shaped template lined up with the road, then
moved the short distance needed to stand inside the game's carriageway. The
grids show where cars stood when the area was flown, not where they are today.
They carry no colour, so paint and body shape are invented. Run after roads,
buildings, trees or lamps change.
"""
import json
import re
from pathlib import Path

import numpy as np
from scipy import ndimage
import shapely as sh

import door_paths
import frontages as F

town, survey, streets = F.town, F.survey, F.streets
SURFACE = F.rasters['surface'] - F.rasters['ground']
FIRST = F.rasters['first'] - F.rasters['ground']
CENTRE = 170
OTHERS = 181


def components():
    """Isolated returns between bonnet and roof height, clear of any canopy."""
    mask = (SURFACE > .7) & (SURFACE < 2.3) & (FIRST < 2.6)
    label, _ = ndimage.label(mask, np.ones((3, 3)))
    def place(r, c):
        x, y = F.to_world.transform(*(F.grid * (c + .5, r + .5)))
        return np.column_stack(((x - F.lon) * 69060, (F.lat - y) * 111260)), SURFACE[r, c]

    for i, part in enumerate(ndimage.find_objects(label), 1):
        inside = label[part] == i
        r0, c0 = part[0].start, part[1].start
        rows, cols = np.nonzero(inside)
        if 5 <= len(rows) <= 13:
            yield (*place(rows + r0, cols + c0), False)
        elif 13 < len(rows) <= 90:
            # Cars nose to tail run together at bonnet height. Their roofs
            # stay apart, so take each separate roof in the row as one car.
            roofs, count = ndimage.label(inside & (SURFACE[part] > 1.17), np.ones((3, 3)))
            cars = [np.nonzero(roofs == k + 1) for k in range(count)]
            cars = [place(r + r0, c + c0) for r, c in cars if 2 <= len(r) <= 9]
            if len(cars) > 1:
                mids = [(p.min(0) + p.max(0)) / 2 for p, _ in cars]
                for k, (p, high) in enumerate(cars):
                    gap = min(np.linalg.norm(mids[k] - m) for j, m in enumerate(mids) if j != k)
                    if 4.3 < gap < 8:
                        yield p, high, True


def lanes():
    """Room for the player and the weaving drones on the street courses."""
    text = Path('Courses.swift').read_text()
    start = text.index('let courses=[')
    for block in text[start:text.index('\n]\n', start)].split('Course(name:')[1:]:
        points = [tuple(map(float, q)) for q in re.findall(r'P\((-?[\d.]+),(-?[\d.]+)\)', block)]
        if 'pitch:' not in block and len(points) > 4:
            sway = float(re.search(r'sway:([\d.]+)', block)[1])
            yield sh.LineString(points).buffer(sway + .3)


def along(line, p):
    at = line.project(sh.Point(p))
    a, b = (np.array(line.interpolate(np.clip(at + d, 0, line.length)).coords[0]) for d in (-3, 3))
    return at, (b - a) / np.linalg.norm(b - a), np.array(line.interpolate(at).coords[0])


def extent(d, u):
    """Side of a car-sized box that the cells cover along one axis."""
    return np.ptp(d @ u) + abs(u).sum() * .75


def fit(report=False):
    roads = [r for r in town['roads'] if r['width'] >= 3.5 and r['name']]
    lines = [sh.LineString(r['points']) for r in roads]
    tree = sh.STRtree(lines)
    bound = sh.Polygon(town['boundary']).buffer(-3)
    solid = [sh.Polygon(b['points']).buffer(.6) for b in town['buildings'] + survey['buildings']]
    solid += [sh.Point(t[:2]).buffer(.6) for t in survey['trees'] + F.load('woodland')]
    solid += [sh.Point(t['p']).buffer(.5) for t in F.load('lamps') + F.load('stops')]
    solid += [sh.LineString([b['a'], b['b']]).buffer(.4) for b in F.load('frontages')['boundaries']]
    # Leave every footpath open where it meets the road.
    solid += [sh.LineString(r['points']).buffer(.95) for r in town['roads'] if r['width'] < 3.5]
    # And the end of every garden path.
    solid += door_paths.pads(.45)
    # Nobody parks on a crossing or its zigzags.
    solid += [sh.Polygon(c['zone']) for c in F.load('furniture')['crossings']]
    course = sh.union_all(list(lanes()))
    sh.prepare(course)
    # Keep clear of the cars already standing in bays and on drives.
    solid += [sh.Point(q[0], q[2]).buffer(3.4) for q in F.load('Vehicles')[:OTHERS]]
    avoid = sh.STRtree(solid)
    carriageway = sh.union_all(list(sh.polygons(np.array(streets['road'])))).buffer(.02)
    sh.prepare(carriageway)
    sh.prepare(bound)
    found, angles, stats = [], [], {}

    def drop(why):
        stats[why] = stats.get(why, 0) + 1

    for p, high, row in components():
        q = (p.min(0) + p.max(0)) / 2
        point = sh.Point(q)
        if not bound.contains(point) or np.hypot(*q) < CENTRE:
            continue
        near = tree.query(point, predicate='dwithin', distance=5)
        if not len(near):
            continue
        k = min(near, key=lambda i: lines[i].distance(point) - roads[i]['width'] / 2)
        half = roads[k]['width'] / 2
        at, u, foot = along(lines[k], q)
        n = np.array([-u[1], u[0]])
        offset = (q - foot) @ n
        if abs(offset) > half + .9:
            continue
        stats['returns beside roads'] = stats.get('returns beside roads', 0) + 1
        d = p - p.mean(0)
        w, v = np.linalg.eigh(np.cov(d.T))
        if not row and w[1] > 2.2 * w[0]:
            angles.append(np.degrees(np.arccos(min(1, abs(v[:, 1] @ u)))))
        shape = (extent(d, u) < 4.6 and extent(d, n) < 2.8 and abs(offset) < half) if row else (
            3.2 < extent(d, u) < 5.9 and extent(d, n) < 3.1)
        if not (shape and 1.15 < high.max() < 2.1):
            drop('wrong shape for a car along the road')
            continue
        if min(at, lines[k].length - at) < 6:
            drop('at a road end or junction')
            continue
        # The road widths are estimates. Keep the measured side and distance
        # along, and move the car sideways onto the drawn carriageway.
        side = np.sign(offset) or 1
        target = side * min(max(abs(offset), half - 1.35), half - 1.03)
        if abs(target - offset) > 1.5:
            drop('too far from the drawn kerb')
            continue
        c = foot + n * target
        body = sh.LineString([c - 2.14 * u, c + 2.14 * u]).buffer(.95, cap_style='flat')
        if not carriageway.covers(body):
            drop('off the drawn carriageway')
            continue
        if avoid.query(body, predicate='intersects').size:
            drop('touches a building, tree, lamp, stop, wall or footpath')
            continue
        if course.intersects(body):
            drop('in the way of a shooting course')
            continue
        others = [i for i in tree.query(body, predicate='dwithin', distance=4) if i != k and roads[i]['name'] != roads[k]['name']]
        if others:
            drop('at a road end or junction')
            continue
        found.append(dict(p=c, u=u, side=side, moved=abs(target - offset), body=body, road=roads[k]['name'],
                          size=(extent(d, u), extent(d, n), high.max()), row=row, free=half + abs(target) - .95))
    out = []
    for f in sorted(found, key=lambda f: f['moved']):
        # Never leave two cars abreast, or bumpers touching.
        if all(f['body'].distance(o['body']) > (.45 if f['side'] * o['side'] * np.sign(f['u'] @ o['u']) > 0 else 3.6) for o in out):
            out.append(f)
        else:
            drop('overlaps another car or closes the road')
    if report:
        print(stats, len(out), 'of which in rows', sum(f['row'] for f in out))
        a = np.array(angles)
        print('elongated returns', len(a), 'within 15 degrees of the road %.0f%% (random: 17%%)' % (100 * np.mean(a < 15)))
        print('moved sideways: median %.2f, 95%% %.2f' % tuple(np.percentile([f['moved'] for f in out], (50, 95))))
        print('size', np.median([f['size'] for f in out if not f['row']], 0), 'free width min', min(f['free'] for f in out))
        from collections import Counter
        print(Counter(f['road'] for f in out).most_common(25))
    out.sort(key=lambda f: (round(f['p'][0]), f['p'][1]))
    return out


def record(f):
    # Most drivers park facing the traffic flow, on the left. One in six
    # here faces the other way. The grids cannot show which end is which.
    seed = int(abs(f['p'][0]) * 10) + int(abs(f['p'][1]) * 10)
    u = f['u'] * -f['side'] * (-1 if seed % 6 == 0 else 1)
    top = f['size'][2]
    shape = 1 if top > 1.56 else 2 if top < 1.36 else 0
    return dict(p=[round(float(v), 2) for v in f['p']], u=[round(float(v), 4) for v in u / np.hypot(*u)], shape=shape)


if __name__ == '__main__':
    rows = [record(f) for f in fit(True)]
    Path('kerb_cars.json').write_text('[\n' + ',\n'.join(json.dumps(r) for r in rows) + '\n]\n')
