"""Find chimney stacks and front garden boundaries beside the generated homes.

Both come from the 1 m Environment Agency grids and the existing footprints.
A chimney is a small solid return standing clear of the fitted roof, near the ridge. A front
boundary is a continuous narrow rise along the back of the pavement. The grids
give position and approximate height. They cannot tell a brick wall from a
clipped hedge, so rises under 0.95 m are walls and taller ones are hedges.
"""
import json
from pathlib import Path

import numpy as np
from pyproj import Transformer
import rasterio
import shapely as sh

from annexes import divide
import old_rows
import split_drives
import stock


def load(name):
    return json.loads(Path(name + '.json').read_text())


town, survey, homes, roofs, streets = map(load, ('town', 'survey', 'homes', 'roofs', 'streets'))
divide(town, survey, homes, roofs)
roofs.update(load('wings'))
lon, lat = town['origin']
to_grid = Transformer.from_crs(4326, 27700, always_xy=True)
to_world = Transformer.from_crs(27700, 4326, always_xy=True)
rasters = {}
for name in ('ground', 'first', 'surface'):
    with rasterio.open(f'build/{name}.tif') as ds:
        assert ds.res == (1, 1) and ds.crs.to_epsg() == 27700
        rasters[name], grid = ds.read(1).astype(float), ds.transform
old = stock.outdated_cells(rasters['ground'].shape, grid)
for name in ('first', 'surface'):
    rasters[name][old] = rasters['ground'][old]
footprints = {str(b['id']): b['points'] for b in town['buildings'] + survey['buildings']}


def cell(p):
    p = np.atleast_2d(p)
    e, n = to_grid.transform(lon + p[:, 0] / 69060, lat - p[:, 1] / 111260)
    c, r = ~grid * (e, n)
    return r.astype(int), c.astype(int)


def rise(p, layer='first'):
    k = cell(p)
    return rasters[layer][k] - rasters['ground'][k]


def cells(poly):
    x0, y0, x1, y1 = poly.bounds
    r, c = cell([(x0, y0), (x1, y0), (x0, y1), (x1, y1)])
    c, r = np.meshgrid(np.arange(c.min() - 1, c.max() + 2), np.arange(r.min() - 1, r.max() + 2))
    c, r = c.ravel(), r.ravel()
    x, y = to_world.transform(*(grid * (c + .5, r + .5)))
    p = np.column_stack(((x - lon) * 69060, (lat - y) * 111260))
    k = sh.contains_xy(poly, *p.T)
    return p[k], r[k], c[k]


def roof_height(roof, p):
    out = np.full(len(p), np.nan)
    v = np.array(roof['vertices'])
    for a, b, c in v[np.array(roof['faces']).reshape(-1, 3)]:
        m = np.array([a[:2] - c[:2], b[:2] - c[:2]]).T
        if abs(np.linalg.det(m)) < 1e-9:
            continue
        s, t = np.linalg.solve(m, (p - c[:2]).T)
        k = (s > -1e-6) & (t > -1e-6) & (s + t < 1 + 1e-6)
        out[k] = s[k] * a[2] + t[k] * b[2] + (1 - s - t)[k] * c[2]
    return out


def chimneys():
    for key, home in homes.items():
        roof = roofs.get(key)
        # The brick cottage terraces already have stacks on their party walls.
        if stock.owns(key) or not roof or roof['kind'] in ('estimated', 'flat') or (home['style'] == 'cottage' and home['splits']):
            continue
        p, r, c = cells(sh.Polygon(footprints[key]).buffer(-.4))
        if len(p) < 12:
            continue
        top = rasters['surface'][r, c]
        model = roof_height(roof, p)
        over = top - model
        over -= np.nanmedian(over)
        peak = max(v[2] for v in roof['vertices'])
        kept = []
        for q in np.argsort(-np.nan_to_num(over, nan=-9)):
            if not over[q] > .75 or len(kept) == 3:
                break
            # Lower down, the same shape can be a dormer or a small gable.
            if model[q] < .55 * peak:
                continue
            near = rasters['surface'][r[q]-1:r[q]+2, c[q]-1:c[q]+2]
            # One raised cell, sometimes two, with roof on every side.
            if top[q] < near.max() or np.sort(near.ravel())[4] > top[q] - .55:
                continue
            if rasters['first'][r[q], c[q]] - top[q] > .4 or any(np.hypot(*(p[q] - k)) < 2.5 for k in kept):
                continue
            kept.append(p[q])
            base = roof['base'] + model[q]
            yield dict(home=int(key), x=round(p[q][0], 2), z=round(p[q][1], 2), low=round(base - .55, 2),
                       high=round(base + float(np.clip(over[q], .85, 1.9)), 2))


def boundaries():
    # "front" in the neighbourhood files: stone, brick, hedge or none.
    local = {key: row['front'] for f in sorted(Path('areas').glob('*.json')) for key, row in json.loads(f.read_text()).items() if row.get('front')}
    paved = sh.STRtree([sh.Polygon(q) for q in streets['road'] + streets['walk']])
    solid = sh.STRtree([sh.Polygon(q) for q in streets['road'] + streets['walk']]
                       + [sh.Polygon(q).buffer(.3) for q in footprints.values()]
                       + [sh.Polygon(q).buffer(0) for q in town['lots'] + town['bays']]
                       + [sh.LineString(q['points']).buffer(q['width'] / 2 + .2) for q in town['roads']]
                       + split_drives.pads())
    planted = np.array([(g['x'], g['z']) for g in load('gardens')])
    plots = []
    for key, h in homes.items():
        a, b = np.array(h['a']), np.array(h['b'])
        length = np.linalg.norm(b - a)
        u = (b - a) / length
        n = np.array([-u[1], u[0]])
        if 'wing' in h or 'garageRun' in h:
            continue
        limits = [0, *h['splits'], length]
        for j, run in enumerate(h['runs']):
            if run >= 3.5:
                lo, hi = limits[j:j+2]
                side = 1 if (int(key) + j) % 2 == 0 else -1
                door = .5 * (lo + hi) + (h['doors'][j] if 'doors' in h else h.get('door', side * min((hi - lo) * .263, 2.4)))
                plots.append((key, j, a, u, n, lo, hi, run, door, 1.62 if h['drives'][j] else .62))
    paths = sh.STRtree([sh.LineString([a + u*d, a + u*d + n*run]).buffer(gap - .05, cap_style='flat')
                        for _, _, a, u, n, _, _, run, d, gap in plots])
    for key, j, a, u, n, lo, hi, run, door, gap in plots:
        # The path tucks under the pavement. Find where the paving starts.
        reach = []
        across = np.linspace(lo + .3, hi - .3, 7)
        for x in across:
            ray = sh.LineString([a + u*x + n*1.2, a + u*x + n*(run + 3)])
            hits = [ray.intersection(paved.geometries[i]) for i in paved.query(ray, predicate='intersects')]
            reach.append(min((sh.Point(a + u*x).distance(g) for g in hits), default=np.nan))
        seen = np.isfinite(reach)
        if seen.sum() < 5:
            continue
        # Many pavements run at a slight angle to the house.
        skew, near = np.polyfit(across[seen], np.array(reach)[seen], 1)
        edge = lambda x: near + skew * x
        if np.abs(edge(across[seen]) - np.array(reach)[seen]).max() > .45 or abs(skew) > .5 or min(edge(lo), edge(hi)) < 2.6:
            continue
        for start, end in ((lo, door - gap), (door + gap, hi)):
            if end - start < 1.6:
                continue
            known = local.get(key)
            if known == 'none':
                continue
            if known:
                # Seen from the street, so no lidar evidence is needed.
                # The height is a plain estimate.
                p, q = (a + u * x + n * (edge(x) - .3) for x in (start, end))
                strip = sh.LineString([p, q])
                if not solid.query(strip.buffer(.12), predicate='intersects').size and not paths.query(strip.buffer(.04), predicate='intersects').size:
                    yield dict(a=p.round(2).tolist(), b=q.round(2).tolist(), height=dict(stone=.5, brick=.65, hedge=1.1)[known],
                               hedge=known == 'hedge', home=int(key), **(dict(stone=True) if known == 'stone' else {}))
                continue
            x = np.arange(start + .25, end, .5)[:, None]
            row = lambda d, layer='first': rise(a + u * x + n * (edge(x) + d), layer)
            lines = {d: row(d) for d in (-1, -.5, 0)}
            best = max(lines, key=lambda d: np.median(lines[d]))
            line = np.max([*lines.values()], axis=0)
            height = float(np.median(line))
            # Demand a continuous rise with clear ground behind and in front.
            if not .3 <= height <= 2.1 or np.mean(line > .22) < .65:
                continue
            behind = min(np.median(row(best - d)) for d in (1.5, 2, 2.5))
            if behind > .45 * height or np.median(row(1.5)) > .35 * height:
                continue
            at = min(best, -.3)
            p, q = (a + u * x + n * (edge(x) + at) for x in (start, end))
            strip = sh.LineString([p, q])
            if solid.query(strip.buffer(.12), predicate='intersects').size or paths.query(strip.buffer(.04), predicate='intersects').size:
                continue
            axis = (q - p) / np.linalg.norm(q - p)
            d = np.abs((planted - p) @ [-axis[1], axis[0]])
            along = (planted - p) @ axis
            mine = along[(d < 1.1) & (along > -.6) & (along < end - start + .6)]
            if np.mean([np.any(abs(mine - s) < .8) for s in np.arange(.25, end - start, .5)]) > .4:
                continue
            split = row(best) - row(best, 'surface')
            hedge = height >= .95 or np.median(split) > .2
            # A 1 m cell mixes the top of a thin wall with the ground beside it.
            top = np.clip(height, .95, 1.9) if hedge else np.clip(height + .15, .5, .95)
            yield dict(a=p.round(2).tolist(), b=q.round(2).tolist(), height=round(float(top), 2), hedge=bool(hedge), home=int(key))


def turned():
    """Houses whose front an areas entry puts on another wall. That entry
    describes the new front, so the guesses by street do not apply."""
    return {k for f in Path('areas').glob('*.json') for k, v in json.loads(f.read_text()).items() if v.get('faces')}


def finishes():
    """Upper floors in pale render or grey-green cladding, on streets I could view.

    Broadwaters Avenue, Van Dieman's Road and the south-east end of Chinnor
    Road have pale upper floors over brick on most blocks. Which houses is a
    guess that leaves out about a third. Hollier's Close has cladding on every
    house in view.
    """
    roads = [(r['name'], sh.LineString(r['points'])) for r in town['roads'] if r['name'] and r['width'] >= 3.5]
    rendered, clad = [], []
    skip = turned()
    for key, h in homes.items():
        if key in skip or h['style'] != 'south' or roofs[key]['base'] < 4:
            continue
        a, b = np.array(h['a']), np.array(h['b'])
        middle = (a + b) / 2
        out = np.array([a[1] - b[1], b[0] - a[0]]) / np.linalg.norm(b - a)
        name, line = min(roads, key=lambda r: r[1].distance(sh.Point(middle + out * 6)))
        if line.distance(sh.Point(middle)) > 22:
            continue
        if name in ('Broadwaters Avenue', "Van Dieman's Road") or name == 'Chinnor Road' and middle[1] > 560:
            if int(key) % 3 != 1:
                rendered.append(int(key))
        elif name == 'Holliers Close':
            clad.append(int(key))
    return rendered, clad


def tiled_fronts():
    """Two-storey houses on Cotmore Gardens, which share one local design.

    The street name selects them. The grids do not: a low step in front of the
    first floor is just as common on other streets.
    """
    roads = [(r['name'], sh.LineString(r['points'])) for r in town['roads'] if r['name'] and r['width'] >= 3.5]
    skip = turned()
    for key, h in homes.items():
        if key in skip:
            continue
        a, b = np.array(h['a']), np.array(h['b'])
        out = np.array([a[1] - b[1], b[0] - a[0]]) / np.linalg.norm(b - a)
        near = min(roads, key=lambda r: r[1].distance(sh.Point((a + b) / 2 + out * 6)))
        if near[0] == 'Cotmore Gardens' and near[1].distance(sh.Point((a + b) / 2)) < 22 and roofs[key]['base'] > 4 and h['style'] == 'south':
            yield int(key)


if __name__ == '__main__':
    result = dict(chimneys=list(chimneys()), boundaries=list(boundaries()), tiled=list(tiled_fronts()))
    result['rendered'], result['clad'] = finishes()
    print(len(result['rendered']), 'rendered upper floors,', len(result['clad']), 'clad')
    print(len(result['tiled']), 'tiled fronts')
    result['boundaries'] += old_rows.walls()
    b = result['boundaries']
    print(len(result['chimneys']), 'stacks on', len({c['home'] for c in result['chimneys']}), 'homes')
    for k in (False, True):
        rows = [r for r in b if r['hedge'] == k]
        if not rows:
            continue
        print(len(rows), 'hedges' if k else 'walls', round(sum(np.hypot(*np.subtract(r['a'], r['b'])) for r in rows)), 'm',
              np.percentile([r['height'] for r in rows], [10, 50, 90]).round(2))
    Path('frontages.json').write_text(json.dumps(result, separators=(',', ':')) + '\n')
