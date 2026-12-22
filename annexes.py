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
import stock
from national_grid import registration

FIRST = 9800000000
MIN_AREA = 14
# This outline on Nelson Street covers a low row, open ground and a taller end
# house. The surface grid drops to the ground between 22 and 25 m.
NELSON, GAP = 9000001146, (21.75, 25.5)
# Roof returns continue about 2.5 m in front of the outline of the end house.
# The mapped pavement leaves room for part of that.
FORWARD = 1.2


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


def paired_gables(a, c, w, town):
    """The end house: a range along the street, two front gables, a rear wing.

    Distances run along the front and out from the outline. The surface grid
    gives the ridge height and direction, both front gables and the wing. The
    range is moved back with its front wall, and the pitch is taken as even.
    """
    length = np.linalg.norm(c-a)
    u = (c-a)/length
    front, ridge, back, rear = FORWARD, FORWARD-2.4, FORWARD-4.8, -8.
    base, half, low = 5.2, 1.6, 1.8
    g, h = length*.25, length*.75
    v = [(0, front, 0), (g-half, front, 0), (g, front, half), (g+half, front, 0),
         (h-half, front, 0), (h, front, half), (h+half, front, 0), (length, front, 0),
         (length, ridge, 2.4), (length, back, 0), (5, back, 0), (5, rear, 0), (2.5, rear, low),
         (0, rear, 0), (0, back, 0), (0, ridge, 2.4),
         (g, front-half, half), (h, front-half, half), (2.5, back+low, low)]
    faces = [(0, 1, 15), (1, 16, 15), (15, 16, 8), (16, 3, 4), (16, 4, 17), (16, 17, 8), (17, 6, 8), (6, 7, 8),
             (1, 2, 16), (2, 3, 16), (4, 5, 17), (5, 6, 17),
             (8, 9, 10), (8, 10, 18), (8, 18, 15), (15, 18, 14),
             (10, 11, 12), (10, 12, 18), (14, 18, 12), (14, 12, 13)]
    at = lambda x, d: (a+u*x+w*d).round(5)
    vertices = [[*at(x, d).tolist(), z] for x, d, z in v]
    # Match the triangle direction of the other roofs.
    flat = np.array(vertices)
    turn = lambda f: np.cross(flat[f[1], :2]-flat[f[0], :2], flat[f[2], :2]-flat[f[0], :2])
    faces = [f if turn(f) > 0 else (f[0], f[2], f[1]) for f in faces]
    sides = {(f[i], f[(i+1) % 3]) for f in faces for i in range(3)}
    rim = [e for e in sorted(sides) if e[::-1] not in sides]
    ring = [vertices[i][:2] for i in (0, 7, 9, 10, 11, 13)]
    outline = sh.Polygon(ring)
    assert abs(sum(turn(f) for f in faces)/2-outline.area) < .01
    door = at(length/2, front)
    road = next(r for r in town['roads'] if r['name'] == 'Nelson Street' and
                sh.LineString([door, door+w*12]).intersects(sh.LineString(r['points'])))
    run = sh.Point(door).distance(sh.LineString([door, door+w*12]).intersection(sh.LineString(road['points'])))-road['width']/2
    roof = dict(kind='gable', base=base, vertices=vertices, faces=[i for f in faces for i in f], edges=[i for e in rim for i in e])
    home = dict(a=ring[0], b=ring[1], splits=[], style='brick', runs=[round(run, 2)], drives=[False], door=0)
    return dict(points=ring, roof=roof, home=home)


def nelson(b, home, transform, town):
    poly = sh.Polygon(b['points'])
    a, c = np.array(home['a']), np.array(home['b'])
    length = np.linalg.norm(c-a)
    u = (c-a)/length
    w = np.array([-u[1], u[0]])
    result = []
    for lo, hi, splits, runs in ((0, GAP[0], [10.9], home['runs'][:2]), (GAP[1], length, [], home['runs'][2:])):
        if lo:
            result.append(paired_gables(a+u*lo, c, w, town))
            continue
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
        if b['id'] in custom or stock.owns(b['id']) or key not in models or models[key]['kind'] == 'clinic' or sh.Polygon(b['points']).area < 55:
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
    # A fixed id, because NelsonStreet.swift adds details to this pair.
    result.append(dict(id=NELSON, annex=FIRST+10165, parts=nelson(b, homes[str(NELSON)], derived, town)))
    e = np.array([r[:3] for r in rows])
    print(len(rows), 'outlines split,', sum(r[3] for r in rows), 'of them homes;', len(skipped), 'need a cut through the front wall')
    print('reserved pixels', int(e[:, 2].sum()), 'mean error before and after', np.average(e[:, :2], axis=0, weights=e[:, 2]).round(2))
    print('front cuts', sorted(skipped, key=lambda s: -s[1])[:20])
    Path('annexes.json').write_text(json.dumps(result, separators=(',', ':'), allow_nan=False)+'\n')
