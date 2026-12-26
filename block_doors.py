"""Choose which wall of a mapped garage holds its doors.

The maps outline several hundred small low blocks beside the houses and give
no use for them. Most are garages. A block counts as one if it is the size of a
garage, its eaves are low, a house stands near and a car could reach it. The
doors go on the wall with the easiest clear way to a road. A block much longer
than it is wide has its door on the short side, unless it is a row.

block_garages.json lists the blocks whose doors were seen in street views, by
the compass direction they face. Those win over the estimate, and they test it:
run this file with --check to count how often the estimate agrees. All other
doors, their number, colours and paving are estimates. garages.py and
split_drives.py deal with some blocks already, and this file leaves them out.
Run it after outbuildings.py, which does not depend on it, and before gardens.py.
"""
import json
import sys
from pathlib import Path

import numpy as np
import shapely as sh

import split_drives
from garages import facing
from positions import named


def load(name):
    return json.loads(Path(f'{name}.json').read_text())


town, survey, homes, roofs, streets = map(load, ('town', 'survey', 'homes', 'roofs', 'streets'))
SEEN = load('block_garages')
shapes = {b['id']: sh.Polygon(b['points']).buffer(0) for b in town['buildings']+survey['buildings']}
ids = list(shapes)


def shed(o):
    c, u = np.array(o['p']), np.array(o['u'])
    a, b = u*o['l']/2, np.array([-u[1], u[0]])*o['w']/2
    return sh.Polygon([c-a-b, c+a-b, c+a+b, c-a+b])


# Garages and sheds that outbuildings.py finds stand in the way too.
others = [shed(o) for o in load('outbuildings')]
ids += [0]*len(others)
solid = sh.STRtree(list(shapes.values())+others)
roads = [sh.LineString(r['points']) for r in town['roads'] if r['width'] >= 3]
ways = sh.STRtree(roads)
public = [sh.Polygon(q).buffer(0) for q in streets['road']+streets['walk']]
kerbs = sh.STRtree(public)
fronts = sh.STRtree([sh.LineString([h['a'], h['b']]) for h in homes.values()])


def size(poly):
    ring = np.array(poly.minimum_rotated_rectangle.exterior.coords)
    return sorted(np.linalg.norm(ring[1:3]-ring[:2], axis=1))


def walls(points):
    """Clockwise walls as start, end, direction, outward normal and length."""
    ring = np.array(points)
    if sh.is_ccw(sh.LinearRing(ring)):
        ring = ring[::-1]
    for i, (a, b) in enumerate(zip(ring, np.roll(ring, -1, 0))):
        length = np.linalg.norm(b-a)
        if length > .3:
            u = (b-a)/length
            yield i, a, b, u, np.array([-u[1], u[0]]), length


def blocked(shape, own, slack=.05):
    return any(ids[k] != own and solid.geometries[k].intersection(shape).area > slack for k in solid.query(shape))


def best_wall(b):
    """The wall a car could reach most easily, or nothing."""
    poly = shapes[b['id']]
    short, long = size(poly)
    options = []
    host = int(fronts.query_nearest(poly, all_matches=False)[0])
    p, q = (np.array(list(homes.values())[host][k]) for k in 'ab')
    home = np.array([p[1]-q[1], q[0]-p[0]])/np.linalg.norm(q-p)
    verge = sh.union_all([public[k] for k in kerbs.query(poly.buffer(12))])
    for i, a, c, u, n, length in walls(b['points']):
        mid = (a+c)/2
        depth = max((np.array(q)-mid)@-n for q in b['points'])
        if length < 2.45 or depth < 4:
            continue
        if short < 4.4 and long < 9 and long > 1.22*short and length > 1.15*short:
            continue
        # A row of three or more has its doors along the front.
        if long > 7.8 and long > 1.3*short and short > 4.2 and length < 1.15*short:
            continue
        half = min(length/2-.15, 2.6)
        side = lambda run: sh.Polygon([mid+n*.1-u*half, mid+n*.1+u*half, mid+n*run+u*half, mid+n*run-u*half])
        if blocked(side(4.2), b['id']):
            continue
        start = mid+n*3.5
        k = ways.query_nearest(sh.Point(start), all_matches=False)[0]
        end = np.array(sh.get_coordinates(sh.shortest_line(sh.Point(start), roads[k]))[1])
        far = np.linalg.norm(end-start)
        turn = 1-(end-start)@n/max(far, .1)
        # Several roads may be near, so the way out may go around a corner.
        if blocked(sh.LineString([mid+n*.2, start, end]).buffer(.9), b['id'], .4):
            far += 25
        # Cars stand in front of a garage, so it rarely opens onto the kerb.
        gap = sh.LineString([a, c]).distance(verge)
        cost = far+4*turn*min(1, far/6)+(8 if gap < 3 else 0)-4*max(0, n@home)
        options.append((cost, i))
    return min(options) if options else None


def candidates():
    skip = set(named()) | {int(k) for k in load('yard_garages')} | {int(k) for k in load('garages')}
    skip |= {row['id'] for row in load('split_drives')} | {i for row in load('annexes') for i in (row['id'], row['annex'])}
    works = [shapes[k] for k in town['industrial'] if k in shapes]
    edge = sh.Polygon(town['boundary']).buffer(-3)
    for b in town['buildings']+survey['buildings']:
        key, poly = str(b['id']), shapes[b['id']]
        if key in SEEN:
            yield b
            continue
        if key in homes or b['id'] in skip or b.get('name') or key not in roofs:
            continue
        c = np.array(poly.centroid.coords[0])
        short, long = size(poly)
        if not (13 < poly.area < 110 and 2.4 < short < 7.6 and long < 26 and 1.95 < roofs[key]['base'] < 3.45):
            continue
        # A roof this high belongs to a barn or a house.
        if roofs[key]['base']+max(v[2] for v in roofs[key]['vertices']) > 5.6:
            continue
        if np.hypot(*c) < 218 or not edge.contains(poly) or any(w.intersects(poly) for w in works):
            continue
        if fronts.query_nearest(poly, return_distance=True, all_matches=False)[1][0] > 38:
            continue
        yield b


def main(check=False):
    if check:
        every = {b['id']: b for b in town['buildings']+survey['buildings']}
        truth = {**{k: v['faces'] for k, v in load('yard_garages').items() if v['basis'] == 'viewed' and 'at' not in v},
                 **{k: v['faces'] for k, v in SEEN.items() if v['basis'] == 'viewed'}}
        good = 0
        for key, want in truth.items():
            got, seen = best_wall(every[int(key)]), facing(every[int(key)]['points'], want)
            good += bool(got) and got[1] == seen
            print(key, want, 'agrees' if got and got[1] == seen else f'differs {got} {seen}')
        print(good, 'of', len(truth))
        return
    out, used = [], []
    taken = [sh.Point(t[:2]).buffer(.35) for t in survey['trees']+town['trees']]
    taken += [sh.Polygon(q).buffer(0) for q in streets['road']+streets['walk']+streets['drives']]
    # Front paths and drives that are already there.
    taken += split_drives.strips(.05, blocks=False)
    taken += [sh.LineString(o['points']).buffer(o.get('width', 1)/2+.05) for o in load('door_paths')]
    for h in homes.values():
        a, b = np.array(h['a']), np.array(h['b'])
        n = np.array([a[1]-b[1], b[0]-a[0]])/np.linalg.norm(b-a)
        taken.append(sh.Polygon([a, b, b+n*1.2, a+n*1.2]))
        limits = [0, *h['splits'], np.linalg.norm(b-a)]
        for j, (lo, hi) in enumerate(zip(limits, limits[1:])):
            if h['runs'][j] > 1.8:
                p, q = a+(b-a)*lo/limits[-1], a+(b-a)*hi/limits[-1]
                taken.append(sh.Polygon([p, q, q+n*h['runs'][j], p+n*h['runs'][j]]))
    taken = sh.STRtree(taken)
    for b in candidates():
        seen = SEEN.get(str(b['id']))
        if seen:
            wall = facing(b['points'], seen['faces'])
        else:
            got = best_wall(b)
            if got is None or got[0] > 45:
                continue
            wall = got[1]
        _, a, c, u, n, length = next(w for w in walls(b['points']) if w[0] == wall)
        count = seen['doors'] if seen else max(1, int(length/2.75+.12))
        row = dict(id=b['id'], a=a.round(3).tolist(), b=c.round(3).tolist(), doors=count, apron=0)
        if seen:
            row.update({k: seen[k] for k in ('paint', 'wide') if k in seen})
        mid, half = (a+c)/2, u*(length/2-.2)
        for depth in (5.5, 4.5, 3.5, 2.5, 1.5):
            pad = sh.Polygon([mid+n*.03-half, mid+n*.03+half, mid+n*depth+half, mid+n*depth-half])
            if not blocked(pad, b['id'], 0) and not taken.query(pad, predicate='intersects').size and not any(pad.intersects(p) for p in used):
                row['apron'] = depth
                used.append(pad)
                break
        out.append(row)
    print(len(out), 'garages,', sum(r['doors'] for r in out), 'doors,', sum(r['apron'] > 0 for r in out), 'with paving')
    Path('block_doors.json').write_text('[\n'+',\n'.join(json.dumps(r) for r in out)+'\n]\n')


if __name__ == '__main__':
    main('--check' in sys.argv)
