"""Separate low extensions and garages from the taller houses they adjoin.

Some mapped outlines cover both a two-storey building and a lower part. One
fitted roof then sits too low on the first and too high on the second. This
tries one straight cut parallel or perpendicular to the street front, or to
the longest wall, and fits a roof to each side with roofs.py. The cut is
chosen on the training pixels only. It is kept if the reserved pixels, which
play no part in the choice, also fit clearly better.
"""
import json
import re
import warnings
from pathlib import Path

import numpy as np
import rasterio
import shapely as sh

import roofs as R
from national_grid import registration

FIRST = 9800000000
MIN_AREA = 14
# This outline on Nelson Street covers a low row, open ground and a taller end
# house. The surface grid drops to the ground between 22 and 25 m.
NELSON, GAP = 9000001146, (21.75, 25.5)


def load(name):
    return json.loads(Path(name+'.json').read_text())


def divide(town, survey, homes, roofs=None):
    """Apply annexes.json to the loaded data, as the game does."""
    rows = {r['id']: r for r in load('annexes')}
    for data in (town, survey):
        result = []
        for b in data['buildings']:
            if b['id'] not in rows:
                result.append(b)
                continue
            row = rows[b['id']]
            for key, part in zip((row['id'], row['annex']), row['parts']):
                result.append(dict(b, id=key, points=part['points']))
                if 'home' in part:
                    homes[str(key)] = part['home']
                if roofs is not None:
                    roofs[str(key)] = part['roof']
        data['buildings'] = result


def errors(model, points, z):
    predicted = model[2]+model[3]*R.shape(points, model[1])
    return np.minimum(abs(predicted-z), 3)


def pieces(poly, origin, u, at):
    w = np.array([-u[1], u[0]])
    result = []
    for lo, hi in ((-400, at), (at, 400)):
        box = sh.Polygon([origin+u*x+w*y for x, y in ((lo, -400), (hi, -400), (hi, 400), (lo, 400))])
        part = poly.intersection(box)
        if part.geom_type != 'Polygon' or part.area < MIN_AREA or part.interiors:
            return None
        # A thin sliver is not a room.
        if part.buffer(-1.05).is_empty:
            return None
        # Fit to the stored coordinates, so the roof reaches its outline.
        result.append(sh.Polygon(np.array(part.exterior.coords).round(3)))
    return result


def nelson(b, home, transform):
    poly = sh.Polygon(b['points'])
    a, c = np.array(home['a']), np.array(home['b'])
    length = np.linalg.norm(c-a)
    u = (c-a)/length
    w = np.array([-u[1], u[0]])
    result = []
    for lo, hi, splits, runs in ((0, GAP[0], [10.9], home['runs'][:2]), (GAP[1], length, [], home['runs'][2:])):
        box = sh.Polygon([a+u*x+w*y for x, y in ((lo-(lo == 0)*9, -60), (hi+(hi == length)*9, -60), (hi+(hi == length)*9, 60), (lo-(lo == 0)*9, 60))])
        part = poly.intersection(box)
        assert part.geom_type == 'Polygon'
        ring = np.array(part.exterior.coords)[:-1].round(3)
        if sh.LinearRing(ring).is_ccw != sh.LinearRing(b['points']).is_ccw:
            ring = ring[::-1]
        ends = [ring[np.argmin(np.hypot(*(ring-(a+u*x)).T))] for x in (lo, hi)]
        assert all(np.hypot(*(e-(a+u*x))) < .01 for e, x in zip(ends, (lo, hi)))
        part = sh.Polygon(ring)
        data = R.samples(part, transform)
        model = R.fit(part, dict(id=-1, height=b['height']), data)
        assert model[0] != 'estimated'
        print('Nelson Street', round(hi-lo, 1), 'm', model[0], 'eaves', round(model[2], 2), 'rise', round(model[3], 2))
        front = dict(a=ends[0].tolist(), b=ends[1].tolist(), splits=splits, style=home['style'], runs=runs, drives=[False]*len(runs))
        result.append(dict(points=ring.tolist(), roof=R.mesh(part, model), home=front))
    return result


def search(b, home, transform, current):
    poly = sh.Polygon(b['points'])
    data = R.samples(poly, transform)
    if data is None:
        return None
    p, z, train = data
    if (~train).sum() < 8:
        return None
    held = R.mesh_height(p[~train], current)
    before = np.nanmean(np.minimum(abs(held-z[~train]), 3))
    before_train = np.nanmean(np.minimum(abs(R.mesh_height(p[train], current)-z[train]), 3))
    if before_train < .7:
        return None
    q = np.array(b['points'])
    if home:
        a, c = np.array(home['a']), np.array(home['b'])
    else:
        i = np.argmax(np.hypot(*(np.roll(q, -1, 0)-q).T))
        a, c = q[i], np.roll(q, -1, 0)[i]
    along = (c-a)/np.linalg.norm(c-a)
    best = None
    for u in (along, np.array([-along[1], along[0]])):
        d = (q-a)@u
        for at in np.arange(d.min()+2, d.max()-1.9, .25):
            parts = pieces(poly, a, u, at)
            if not parts:
                continue
            fitted, cost, count = [], 0, 0
            for part in parts:
                samples = R.samples(part, transform)
                model = R.fit(part, dict(id=-1, height=b['height']), samples)
                if model[0] == 'estimated':
                    break
                inside = sh.contains_xy(part, *p.T) & train
                cost += errors(model, p[inside], z[inside]).sum()
                count += inside.sum()
                fitted.append(model)
            if len(fitted) < 2 or abs(fitted[0][2]-fitted[1][2]) < 1.2:
                continue
            cost /= count
            if best is None or cost < best[0]:
                best = cost, parts, fitted
    if best is None or best[0] > before_train-.35:
        return None
    cost, parts, fitted = best
    e = []
    for part, model in zip(parts, fitted):
        inside = sh.contains_xy(part, *p.T) & ~train
        e.append(errors(model, p[inside], z[inside]))
    after = np.concatenate(e).mean()
    if after > before-.35:
        return None
    if fitted[0][2] < fitted[1][2]:
        parts, fitted = parts[::-1], fitted[::-1]
    return before, after, (~train).sum(), parts, fitted


if __name__ == '__main__':
    warnings.filterwarnings('ignore')
    town, survey, homes, models = map(load, ('town', 'survey', 'homes', 'roofs'))
    R.lon, R.lat = town['origin']
    with rasterio.open('build/ground.tif') as g, rasterio.open('build/surface.tif') as top:
        R.grid, R.surface = top.transform, top.read(1)-g.read(1)
    original, derived = registration(), registration(legacy=True)
    mapped = {b['id'] for b in town['buildings']}
    # Buildings named in the code have their own models or measured details.
    source = ''.join(f.read_text() for f in Path('.').glob('*.swift'))
    custom = {int(k.replace('_', '')) for k in re.findall(r'\b\d[\d_]{5,}\b', source)}
    result, rows, skipped = [], [], []
    for b in town['buildings']+survey['buildings']:
        key = str(b['id'])
        if b['id'] in custom or key not in models or models[key]['kind'] == 'clinic' or sh.Polygon(b['points']).area < 55:
            continue
        # The centre was matched to photographs building by building.
        if np.hypot(*np.mean(b['points'], axis=0)) < 150 or b['id'] == NELSON:
            continue
        home = homes.get(key)
        found = search(b, home, original if b['id'] in mapped else derived, models[key])
        if not found:
            continue
        before, after, count, parts, fitted = found
        if home:
            # The front wall, its doors and its garden must stay together.
            front = sh.LineString([home['a'], home['b']])
            whole = [i for i in (0, 1) if front.interpolate(.5, True).distance(parts[i]) < .3 and
                     all(sh.Point(e).distance(parts[i]) < .35 for e in (home['a'], home['b']))]
            if not whole:
                skipped.append((b['id'], round(before-after, 2)))
                continue
            keep = whole[0]
            corners = np.array(parts[keep].exterior.coords).round(3)
            assert all((corners == np.round(e, 3)).all(axis=1).any() for e in (home['a'], home['b'])), b['id']
        else:
            keep = 0
        order = (keep, 1-keep)
        rows.append((before, after, count, bool(home)))
        entry = dict(id=b['id'], annex=FIRST+len(result), parts=[])
        for i in order:
            ring = np.array(parts[i].exterior.coords)[:-1].round(3)
            if sh.LinearRing(ring).is_ccw != sh.LinearRing(b['points']).is_ccw:
                ring = ring[::-1]
            part = sh.Polygon(ring)
            entry['parts'].append(dict(points=ring.tolist(), roof=R.mesh(part, fitted[i])))
        result.append(entry)
    b = next(b for b in survey['buildings'] if b['id'] == NELSON)
    result.append(dict(id=NELSON, annex=FIRST+len(result), parts=nelson(b, homes[str(NELSON)], derived)))
    e = np.array([r[:3] for r in rows])
    print(len(rows), 'outlines split,', sum(r[3] for r in rows), 'of them homes;', len(skipped), 'need a cut through the front wall')
    print('reserved pixels', int(e[:, 2].sum()), 'mean error before and after', np.average(e[:, :2], axis=0, weights=e[:, 2]).round(2))
    print('front cuts', sorted(skipped, key=lambda s: -s[1])[:20])
    Path('annexes.json').write_text(json.dumps(result, separators=(',', ':'), allow_nan=False)+'\n')
