"""Move OpenStreetMap outlines onto the buildings that the lidar shows.

Batches of outlines were probably traced from aerial images that were a metre
or two out of line. Slide each group of joined outlines over the Environment
Agency surface and find where walls and open ground separate best. The local
offset of the same batch guides groups that are unclear or disagree with it.

town.json holds the moved outlines and positions.json the offsets, so running
this again starts from the mapped positions. survey.py selects Ordnance Survey
outlines with the mapped positions, which keeps the building ids unchanged.
"""
import collections
import json
import re
from pathlib import Path

import numpy as np
import rasterio
import shapely as sh
from scipy.ndimage import map_coordinates

from national_grid import registration

FILE = Path('positions.json')
STEP = .25
REACH = 5
CLEAR = .5


def shifts():
    return {int(k): v for k, v in json.loads(FILE.read_text()).items()} if FILE.exists() else {}


def mapped(town):
    """The buildings where OpenStreetMap has them."""
    moved = shifts()
    return [dict(b, points=[[round(x-moved[b['id']][0], 2), round(y-moved[b['id']][1], 2)] for x, y in b['points']])
            if b['id'] in moved else b for b in town['buildings']]


def named():
    """Buildings that the code refers to have details at fixed places."""
    text = ''.join(p.read_text() for g in ('*.swift', '*.py') for p in Path('.').glob(g))
    return {int(k.replace('_', '')) for k in re.findall(r'(?<![\d.])\d[\d_]{5,}\b', text)}


def groups(polys):
    tree = sh.STRtree(polys)
    parent = list(range(len(polys)))

    def find(i):
        while parent[i] != i:
            i = parent[i]
        return i
    for i, j in zip(*tree.query(polys, predicate='dwithin', distance=.35)):
        parent[find(i)] = find(j)
    out = collections.defaultdict(list)
    for i in range(len(polys)):
        out[find(i)].append(i)
    return list(out.values())


def main():
    town = json.loads(Path('town.json').read_text())
    survey = json.loads(Path('survey.json').read_text())
    lon, lat = town['origin']
    grid_from = registration()
    with rasterio.open('build/ground.tif') as g, rasterio.open('build/surface.tif') as t:
        affine, height = t.transform, t.read(1)-g.read(1)
    built = np.clip((height-1.5)/1.5, 0, 1).astype(np.float32)

    def sample(p):
        e, n = grid_from.transform(lon+p[:, 0]/69060, lat-p[:, 1]/111260)
        c, r = ~affine*(np.asarray(e), np.asarray(n))
        return map_coordinates(built, [r-.5, c-.5], order=1, mode='constant')

    d = np.arange(-REACH, REACH+.01, STEP)
    gx, gy = np.meshgrid(d, d)
    offsets = np.c_[gx.ravel(), gy.ravel()]

    def score(poly):
        x0, y0, x1, y1 = poly.bounds
        x, y = np.meshgrid(np.arange(x0-2, x1+2, .7), np.arange(y0-2, y1+2, .7))
        p = np.c_[x.ravel(), y.ravel()]
        inner = p[sh.contains_xy(poly, *p.T)]
        outer = p[sh.contains_xy(poly.buffer(1.8), *p.T) & ~sh.contains_xy(poly.buffer(.4), *p.T)]
        if len(inner) < 25 or len(outer) < 10:
            return None
        means = [sample((q[:, None]+offsets).reshape(-1, 2)).reshape(len(q), -1).mean(0) for q in (inner, outer)]
        return (means[0]-means[1]).reshape(gx.shape)

    old = mapped(town)
    polys = [sh.Polygon(b['points']).buffer(0) for b in old]
    fixed = named()
    # A road under an archway is mapped to the building's own corners.
    ends = {tuple(p) for road in town['roads'] for p in road['points']}
    fixed |= {b['id'] for b in old if any(tuple(p) in ends for p in b['points'])}
    rows = []
    for members in groups(polys):
        whole = sh.union_all([polys[i] for i in members])
        # The centre was matched to photographs building by building.
        still = any(old[i]['id'] in fixed or old[i]['name'] for i in members) or whole.distance(sh.Point(0, 0)) < 218
        s = score(whole.buffer(.2).buffer(-.2)) if whole.area < 4000 else None
        row = dict(members=members, whole=whole, still=still, score=s,
                   batch=collections.Counter(old[i]['id']//1000000 for i in members).most_common(1)[0][0],
                   at=np.array(whole.centroid.coords[0]))
        if s is not None:
            penalised = s-.004*np.hypot(gx, gy)
            k = np.unravel_index(penalised.argmax(), s.shape)
            row.update(best=np.array([gx[k], gy[k]]), clear=s[k] > CLEAR and np.hypot(gx[k], gy[k]) < REACH-.3)
        rows.append(row)
    known = [r for r in rows if r.get('clear')]
    roads = sh.STRtree([sh.Polygon(q).buffer(0) for q in json.loads(Path('streets.json').read_text())['road']])
    # Leave room for a person to pass on both sides of a path's centre line.
    paths = sh.STRtree([sh.LineString(r['points']).buffer(max(r['width']/2, .5)+.4) for r in town['roads'] if r['width'] < 3.5])
    others = [sh.Polygon(b['points']).buffer(0) for b in survey['buildings']]
    others = sh.STRtree(others)
    everything = sh.STRtree(polys)
    zero = len(d)//2
    result = {}
    counts = collections.Counter()

    def over(tree, p):
        return sum(tree.geometries[k].intersection(p).area for k in tree.query(p))
    planned = []
    for r in rows:
        if r['still'] or r['score'] is None:
            counts['hand-made, named, central or on a road' if r['still'] else 'too small or large'] += 1
            continue
        near = sorted((q for q in known if q['batch'] == r['batch'] and q is not r), key=lambda q: np.hypot(*(q['at']-r['at'])))[:12]
        near = [q for q in near if np.hypot(*(q['at']-r['at'])) < 260]
        local = np.median([q['best'] for q in near], axis=0) if len(near) > 3 else None
        shift = None
        if r['clear'] and (local is None or np.hypot(*(r['best']-local)) < 1.6):
            shift = r['best']
        elif local is not None:
            shift = np.round(local/STEP)*STEP
        if shift is None or np.hypot(*shift) < .5:
            counts['no clear offset' if shift is None else 'already within half a metre'] += 1
            continue
        i, j = (int(round(v/STEP))+zero for v in shift[::-1])
        if r['score'][i, j] < r['score'][zero, zero]+.01:
            counts['lidar does not support a move'] += 1
            continue
        planned.append((r, shift))
    # Roads, paths and the survey outlines stay put, so measure those once.
    moved = {}
    fixtures = []
    for r, shift in planned:
        own = set(r['members'])
        growth = blocked = 0
        for i in own:
            moved[i] = sh.transform(polys[i], lambda p, s=shift: p+s)
            growth += over(roads, moved[i])+over(others, moved[i])-over(roads, polys[i])-over(others, polys[i])
            growth -= sum(polys[k].intersection(polys[i]).area for k in everything.query(polys[i]) if k not in own)
            blocked = max(blocked, over(paths, moved[i])-over(paths, polys[i]))
        fixtures.append((r, shift, growth, blocked > .1))
    # Check the neighbours with every remaining move in place, and drop the
    # moves that make an overlap worse until none does.
    planned = [f for f in fixtures if not f[3]]
    while True:
        going = {i for r, *_ in planned for i in r['members']}
        final = [moved[i] if i in going else p for i, p in enumerate(polys)]
        tree = sh.STRtree(final)
        keep = []
        for f in planned:
            own = set(f[0]['members'])
            after = f[2]+sum(final[k].intersection(final[i]).area for i in own for k in tree.query(final[i]) if k not in own)
            if after <= .5:
                keep.append(f)
        if len(keep) == len(planned):
            break
        planned = keep
    counts['would overlap a road, path or building'] = len(fixtures)-len(planned)
    planned = [f[:2] for f in planned]
    for r, shift in planned:
        counts['moved'] += 1
        for i in r['members']:
            result[old[i]['id']] = [round(float(v), 2) for v in shift]
            old[i] = dict(old[i], points=[[round(x+shift[0], 2), round(y+shift[1], 2)] for x, y in old[i]['points']])
    town['buildings'] = old
    size = np.array([np.hypot(*s) for _, s in planned])
    gain = np.array([[r['score'][zero, zero], r['score'][tuple(int(round(v/STEP))+zero for v in s[::-1])]] for r, s in planned])
    print('Groups', dict(counts), 'buildings moved', len(result))
    print('Move in metres: median', np.median(size).round(2), 'p90', np.percentile(size, 90).round(2), 'longest', size.max().round(2))
    print('Separation of walls from open ground, before and after', gain.mean(0).round(3))
    Path('town.json').write_text(json.dumps(town, separators=(',', ':')))
    FILE.write_text('{\n'+',\n'.join(f'"{k}": {json.dumps(v)}' for k, v in sorted(result.items()))+'\n}\n')


if __name__ == '__main__':
    main()
