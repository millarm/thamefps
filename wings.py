"""Fit joined roofs to homes whose outline has wings.

roofs.py gives each outline one ridge. An L or T shaped house has a ridge along
each wing. Split the outline into the largest rectangles that fit inside it,
give each a hipped or gabled roof at one pitch, and keep the highest at every
point. A joined roof replaces the single one only if it is clearly closer to
survey pixels that were left out of the fit. An entry in areas/ with "ridge":
"joined" records hipped wings seen from the street. It needs no such gain, but
the roof must still fit the pixels. With "storeys": 2 its eaves are at least
4.65 m up, as in area_roofs.py, under the same ridge.
"""
import itertools
import json
import re
import warnings
from collections import Counter
from pathlib import Path

import numpy as np
import rasterio
import shapely as sh

import roofs as R
import stock
from national_grid import registration

KINDS = {'flat', 'gable', 'hip', 'double', 'estimated'}


def load(name):
    return json.loads(Path(name+'.json').read_text())


def rectangles(poly):
    """Largest rectangles inside a right-angled outline, in its own axes."""
    ring = np.array(poly.exterior.coords)
    d = np.diff(ring, axis=0)
    size = np.hypot(*d.T)
    # Average the edge directions, folding right angles together.
    turn = np.angle((size*np.exp(4j*np.arctan2(d[:, 1], d[:, 0]))).sum())/4
    axes = np.array([[np.cos(turn), np.sin(turn)], [-np.sin(turn), np.cos(turn)]])
    q = ring[:-1]@axes.T
    levels = []
    for v in q.T:
        rows = []
        for x in np.sort(v):
            if rows and x-rows[-1][-1] < .45:
                rows[-1].append(x)
            else:
                rows.append([x])
        levels.append([np.mean(r) for r in rows])
    xs, ys = levels
    if not 3 <= len(xs) <= 7 or not 3 <= len(ys) <= 7:
        return None
    local = sh.Polygon(q)
    full = np.array([[local.intersection(sh.box(x0, y0, x1, y1)).area > .7*(x1-x0)*(y1-y0)
                      for y0, y1 in zip(ys, ys[1:])] for x0, x1 in zip(xs, xs[1:])])
    found = []
    for i0, i1 in itertools.combinations(range(len(xs)), 2):
        for j0, j1 in itertools.combinations(range(len(ys)), 2):
            if full[i0:i1, j0:j1].all():
                found.append((i0, j0, i1, j1))
    inside = lambda a, b: a != b and a[0] >= b[0] and a[1] >= b[1] and a[2] <= b[2] and a[3] <= b[3]
    found = [a for a in found if not any(inside(a, b) for b in found)]
    boxes = [(xs[a], ys[b], xs[c], ys[e]) for a, b, c, e in found]
    if not 2 <= len(boxes) <= 3 or min(min(b[2]-b[0], b[3]-b[1]) for b in boxes) < 2.2:
        return None
    # The rectangles must describe the outline, not just fit inside it.
    if local.symmetric_difference(sh.union_all([sh.box(*b) for b in boxes])).area > .05*local.area:
        return None
    return axes, boxes, local


def planes(box, hipped):
    """Height above the eaves for a pitch of one, as the least of some planes."""
    x0, y0, x1, y1 = box
    wide = x1-x0 > y1-y0
    sides = [[1, 0, -x0], [-1, 0, x1]], [[0, 1, -y0], [0, -1, y1]]
    long, ends = (sides[1], sides[0]) if wide else sides
    return np.array(long+(ends if hipped else []), float)


def rise(q, parts):
    p = np.column_stack((q, np.ones(len(q))))
    return np.maximum.reduce([(p@k.T).min(axis=1) for k in parts]).clip(0)


def fit(z, design):
    w = np.ones(len(z))
    for _ in range(8):
        m, n = np.average(design, weights=w), np.average(z, weights=w)
        slope = np.clip(np.sum(w*(design-m)*(z-n))/(np.sum(w*(design-m)**2)+1e-9), .3, 1.25)
        base = np.clip(n-slope*m, 2.15, 9)
        e = abs(z-base-slope*design)
        w = .3/np.maximum(e, .3)
    return base, slope, np.minimum(e, 2.2).mean()


def ears(loop):
    """Triangles of a simple polygon, keeping corners that lie along an edge."""
    p, left, result = np.array(loop), list(range(len(loop))), []
    side = lambda a, b, c: (b[0]-a[0])*(c[1]-a[1])-(b[1]-a[1])*(c[0]-a[0])
    if sum(side(p[0], p[i], p[i+1]) for i in range(1, len(p)-1)) < 0:
        left.reverse()
    while len(left) > 2:
        best = None
        for i in range(len(left)):
            a, b, c = left[i-1], left[i], left[(i+1) % len(left)]
            area = side(p[a], p[b], p[c])
            longest = max(np.hypot(*(p[a]-p[b])), np.hypot(*(p[b]-p[c])), np.hypot(*(p[c]-p[a])))
            if area/longest < 3e-4:
                continue
            if any(min(side(p[a], p[b], p[k]), side(p[b], p[c], p[k]), side(p[c], p[a], p[k]))/longest > -3e-4
                   for k in left if k not in (a, b, c)):
                continue
            if best is None or area/longest**2 > best[0]:
                best = area/longest**2, i, (a, b, c)
        if best is None:
            return None
        result.append(best[2])
        left.pop(best[1])
    return result


def mesh(local, axes, parts, base, slope):
    """Exact joined surface. Neighbouring faces share every corner."""
    x0, y0, x1, y1 = local.bounds
    start = [np.array(p+(1,)) for p in ((x0-1, y0-1), (x1+1, y0-1), (x1+1, y1+1), (x0-1, y1+1))]
    lines = [local.exterior]
    for k, own in enumerate(parts):
        rest = [p for i, p in enumerate(parts) if i != k]
        for plane in own:
            first, cells = start, []
            for other in own:
                if other is not plane:
                    first = R.clip(first, other-plane)
            # Beat every other wing, each through its own lowest plane.
            for pick in itertools.product(*[range(len(p)) for p in rest]):
                cell = first
                for p, i in zip(rest, pick):
                    for other in p:
                        if other is not p[i]:
                            cell = R.clip(cell, other-p[i])
                    cell = R.clip(cell, plane-p[i])
                if len(cell) > 2:
                    cells.append(sh.Polygon([c[:2] for c in cell]))
            cells = [c for c in cells if c.area > 1e-6]
            region = sh.union_all(cells, grid_size=1e-4)
            for r in getattr(region, 'geoms', [region]):
                if r.geom_type == 'Polygon' and not r.is_empty:
                    lines.append(r.boundary.intersection(local))
    network = sh.union_all(lines, grid_size=1e-4)
    faces = [f for f in sh.polygonize([network]).geoms if f.area > 1e-5]
    # Outlines are not perfectly square, so folds can miss a corner by a few
    # millimetres. Move close points together: corners first, then the rim.
    corners = np.array(sh.set_precision(local, 1e-4).exterior.coords)[:-1]
    points, index, triangles = list(corners), {tuple(np.round(p, 4)): i for i, p in enumerate(corners)}, []
    nodes = {tuple(np.round(p, 4)) for f in faces for p in f.exterior.coords}
    for k in sorted(nodes, key=lambda k: (local.exterior.distance(sh.Point(k)) > .001, k)):
        if k not in index:
            gap = np.hypot(*(np.array(points)-k).T)
            index[k] = int(gap.argmin()) if gap.min() < .03 else len(points)
            if index[k] == len(points):
                points.append(np.array(k))
    for f in faces:
        ids = [index[tuple(np.round(p, 4))] for p in f.exterior.coords[:-1]]
        ids = [a for a, b in zip(ids, ids[1:]+ids[:1]) if a != b]
        if len(set(ids)) < 3:
            continue
        cut = ears(np.array(points)[ids])
        if cut is None or f.interiors or len(set(ids)) < len(ids):
            return None
        triangles += [[ids[i] for i in t] for t in cut]
    height = rise(np.array(points), parts)*slope
    # Level ridges stay level after rounding.
    for h in np.unique(height.round(3)):
        height[abs(height-h) < .003] = h
    vertices = [[*(p@axes).round(5).tolist(), round(float(h), 5)] for p, h in zip(points, height)]
    flat = np.array(vertices)
    turn = lambda f: (flat[f[1], 0]-flat[f[0], 0])*(flat[f[2], 1]-flat[f[0], 1])-(flat[f[1], 1]-flat[f[0], 1])*(flat[f[2], 0]-flat[f[0], 0])
    triangles = [f if turn(f) > 0 else [f[0], f[2], f[1]] for f in triangles]
    count = Counter((f[i], f[(i+1) % 3]) for f in triangles for i in range(3))
    rim = [e for e in sorted(count) if not count[e[::-1]]]
    area, edge = sum(map(turn, triangles))/2, sum(np.hypot(*(flat[a, :2]-flat[b, :2])) for a, b in rim)
    if max(count.values()) > 1 or abs(area-local.area) > .004 or abs(edge-local.length) > .004:
        return None
    # The outline is not quite square, so its corners may stray from the eaves.
    if height[:len(corners)].max() > .5:
        return None
    return dict(kind='wings', base=round(float(base), 3), vertices=vertices,
                faces=[int(i) for f in triangles for i in f], edges=[int(i) for e in rim for i in e])


def search(b, transform, current, hipped=False, floors=None):
    """Fit on four pixels in five and return both errors on the fifth.

    Mapped outlines can sit a metre or so away from the survey. Each roof looks
    for its own offset, on the fitted pixels only, so neither gains from it.
    """
    poly = sh.Polygon(b['points'])
    split = rectangles(poly)
    if split is None:
        return None
    axes, boxes, local = split
    options = [[planes(k, h) for k, h in zip(boxes, hips)] for hips in itertools.product((True,) if hipped else (True, False), repeat=len(boxes))]
    new = old = None
    for shift in itertools.product(np.arange(-1.5, 1.6, .5), repeat=2):
        data = R.samples(sh.transform(poly, lambda c: c+shift), transform)
        if data is None:
            continue
        p, z, train = data
        p = p-shift
        good = (z > 1.9) & (z < 14)
        if (good & ~train).sum() < 6 or (good & train).sum() < 20:
            continue
        # Prefer the mapped place, and places the roof actually fills.
        charge = .02*np.hypot(*shift)+2*(1-good[train].mean())
        z = z.astype(float)
        fitted, test = good & train, good & ~train
        level = R.mesh_height(p, current)
        cost = np.nanmean(np.minimum(abs(level[fitted]-z[fitted]), 2.2))+charge
        if old is None or cost < old[0]:
            old = cost, np.minimum(abs(level[test]-z[test]), 3)
        for parts in options:
            design = rise(p@axes.T, parts)
            base, slope, cost = fit(z[fitted], design[fitted])
            cost += charge
            if new is None or cost < new[0]-.005:
                new = cost, np.minimum(abs(base+slope*design[test]-z[test]), 3), parts, base, slope, shift
    if new is None or old is None:
        return None
    _, after, parts, base, slope, shift = new
    if floors == 2 and base < 4.65:
        top = max(min(k[2]-k[0], k[3]-k[1]) for k in boxes)/2
        base, slope = 4.65, slope-(4.65-base)/top
    before = old[1][np.isfinite(old[1])]
    if len(before) < 6:
        return None
    return before, after, [len(p) == 4 for p in parts], base, slope, shift, lambda: mesh(local, axes, parts, base, slope)


if __name__ == '__main__':
    warnings.filterwarnings('ignore')
    town, survey, homes, models = map(load, ('town', 'survey', 'homes', 'roofs'))
    # Offices keep a joined roof although nobody lives there.
    works = {k for k, v in load('works').items() if v['kind'] == 'office'}
    R.lon, R.lat = town['origin']
    with rasterio.open('build/ground.tif') as g, rasterio.open('build/surface.tif') as top:
        R.grid, R.surface = top.transform, top.read(1)-g.read(1)
    original, derived = registration(), registration(legacy=True)
    mapped = {b['id'] for b in town['buildings']}
    # Buildings named in the code have their own models or measured details.
    # Maple Road only adds brickwork and a hedge to these roofs.
    source = ''.join(f.read_text() for f in Path('.').glob('*.swift') if f.name != 'MapleRoad.swift')
    custom = {int(k.replace('_', '')) for k in re.findall(r'\b\d[\d_]{5,}\b', source)}
    custom |= {r['id'] for r in load('annexes')}
    seen = {k: v.get('storeys') for f in Path('areas').glob('*.json') for k, v in json.loads(f.read_text()).items() if v.get('ridge') == 'joined'}
    result, rows, tried, failed, tested = {}, [], 0, [], []
    for b in town['buildings']+survey['buildings']:
        key = str(b['id'])
        if b['id'] in custom or stock.owns(b['id']) or (key not in homes and key not in works) or models.get(key, {}).get('kind') not in KINDS:
            continue
        if 'wing' in homes.get(key, {}) or 'garageRun' in homes.get(key, {}):
            continue
        found = search(b, original if b['id'] in mapped else derived, models[key], key in seen, seen.get(key))
        if not found:
            continue
        tried += 1
        tested.append((found[0].mean(), found[1].mean()))
        before, after, hips, base, slope, shift, build = found
        if after.mean() > .7 or after.mean() > before.mean()-.1 and key not in seen:
            continue
        roof = build()
        if roof is None:
            failed.append(key)
            continue
        result[key] = roof
        rows.append((len(before), before.mean(), after.mean(), base, slope, sum(hips)/len(hips), np.hypot(*shift), key))
    # A house that lost_houses.py has just added gets its front after the first pass.
    assert set(seen) & set(homes) <= set(result), set(seen)-set(result)
    e = np.array([r[:7] for r in rows])
    print(tried, 'homes with wings tested,', len(result), 'given a joined roof,', len(failed), 'without a clean mesh', failed[:8])
    print('reserved pixels', int(e[:, 0].sum()), 'mean error before and after', np.average(e[:, 1:3], axis=0, weights=e[:, 0]).round(2))
    print('eaves and pitch', np.percentile(e[:, 3], [10, 50, 90]).round(2), np.percentile(e[:, 4], [10, 50, 90]).round(2), 'hipped', e[:, 5].mean().round(2), 'median offset', np.median(e[:, 6]).round(2))
    errors = np.array(tested)
    print('all tested homes, median error before and after', np.median(errors, axis=0).round(2))
    print({r[7]: [round(float(x), 2) for x in r[1:6]] for r in rows if r[7].startswith('6654498')})
    Path('wings.json').write_text(json.dumps(result, separators=(',', ':'), allow_nan=False)+'\n')
