"""Divide blocks whose tall and low parts both reach the street front.

annexes.py leaves the front wall whole. Some outlines need a cut through it,
for example a terrace with a taller end house, or a house beside a garage that
the map joins to it. This takes the same search, with the same test on
reserved lidar pixels, and shares the houses between the two parts. A cut
moves a party wall by at most 1.6 m. A low part keeps no front door if the
houses all stand on the other side.

Run it after area_roofs.py. It replaces its own rows in annexes.json, which
carry "cut". Blocks with local shapes are left out, because those shapes are
placed along the whole front. To cut one, set "cut" in its areas entry to the
number of houses left of the cut, seen from the street. They are then spaced
evenly on each side. Number and measure its shapes from the cut front, and
list those of the second part, if it has houses too, in "second". "floors": 2
keeps the eaves of the tall part high enough for upstairs windows.

The search can miss a cut that a street view shows, for example where a tree
hides part of a roof. "at" then gives its distance in metres from the left
end, and must still improve the fit on the reserved pixels. "eaves" sets
the eaves of the tall part and keeps its ridge, where gables along the front
hide them from the survey.
"""
import json
import re
import warnings
from pathlib import Path

import numpy as np
import rasterio
import shapely as sh

import annexes as X
import roofs as R
import stock
from area_doors import approach
from area_roofs import two_floors
from national_grid import registration

FIRST = X.FIRST+11000
load = X.load


def placed(b, home, transform, current, at):
    """The same parts and errors as annexes.search, for a cut at a known place."""
    poly = sh.Polygon(b['points'])
    p, z, train = R.samples(poly, transform)
    a, c = np.array(home['a']), np.array(home['b'])
    parts = X.pieces(poly, a, (c-a)/np.linalg.norm(c-a), at)
    if not parts:
        raise ValueError(f'no cut at {at} m of {b["id"]}')
    held = R.mesh_height(p[~train], current)
    before = np.nanmean(np.minimum(abs(held-z[~train]), 3))
    fitted, after = [], []
    for part in parts:
        model = R.fit(part, dict(id=-1, height=b['height']), R.samples(part, transform))
        if model[0] == 'estimated':
            raise ValueError(f'no roof beside the cut at {at} m of {b["id"]}')
        inside = sh.contains_xy(part, *p.T) & ~train
        fitted.append(model)
        after.append(X.errors(model, p[inside], z[inside]))
    after = np.concatenate(after).mean()
    if after > before-.1:
        raise ValueError(f'the cut at {at} m of {b["id"]} does not help: {before:.2f} to {after:.2f}')
    return before, after, (~train).sum(), parts, fitted


def even(count, total, at, length):
    """Houses spaced evenly on each side of the cut, "count" of them before it."""
    if not 0 <= count <= total:
        raise ValueError('cut needs a number of houses')
    limits = [at*i/count for i in range(count)]
    after = total-count
    limits += [at+(length-at)*i/after for i in range(after+1)] if after else [at]
    if not count:
        return [None, (0, total, at, length)], limits
    if not after:
        return [(0, total, 0, at), None], limits
    return [(0, count, 0, at), (count, total, at, length)], limits


def share(home, key, at, eaves):
    """Houses for each side of the cut, as (first, last, left, right), or None."""
    length = float(np.linalg.norm(np.subtract(home['b'], home['a'])))
    limits = [0, *home['splits'], length]
    n = len(limits)-1
    if n > 1:
        j = min(range(1, n), key=lambda j: abs(limits[j]-at))
        if abs(limits[j]-at) <= 1.6:
            return [(0, j, 0, at), (j, n, at, length)], limits
    # The houses all stand on one side, beside something lower.
    if at < limits[1] and eaves[0] < min(4.2, eaves[1]-1.2):
        return [None, (0, n, at, length)], limits
    if at > limits[-2] and eaves[1] < min(4.2, eaves[0]-1.2):
        return [(0, n, 0, at), None], limits
    return None, limits


def front(home, key, row, limits, ring, paths, moved=False):
    """The frontage of one part. Doors stay where they were if they can."""
    first, last, left, right = row
    a, b = np.array(home['a']), np.array(home['b'])
    u = (b-a)/np.linalg.norm(b-a)
    n = np.array([-u[1], u[0]])
    ends = []
    for x in (left, right):
        near = ring[np.argmin(np.hypot(*(ring-(a+u*x)).T))]
        if np.hypot(*(near-(a+u*x))) > .02:
            return None
        ends.append(near.tolist())
    edge = [left, *limits[first+1:last], right]
    runs, drives, doors = [], [], []
    for j in range(first, last):
        lo, hi = edge[j-first], edge[j-first+1]
        if hi-lo < 3.6:
            return None
        width = limits[j+1]-limits[j]
        side = 1 if (key+j) % 2 == 0 else -1
        old = home['doors'][j] if 'doors' in home else home.get('door', side*min(width*.263, 2.4))
        old += (limits[j]+limits[j+1])/2
        new = min(max(old, lo+.85), hi-.85)
        run, drive = home['runs'][j], home['drives'][j]
        if moved or abs(new-old) > .01:
            run, wide, _ = approach(a+u*new, n, key, *paths)
            drive = bool(drive and wide)
        runs.append(run)
        drives.append(drive)
        doors.append(round(float(new-(lo+hi)/2), 3))
    result = dict(a=ends[0], b=ends[1], splits=[round(x-left, 3) for x in edge[1:-1]],
                  runs=runs, drives=drives, doors=doors, style=home['style'])
    if home.get('footpath'):
        result['footpath'] = True
    return result


if __name__ == '__main__':
    warnings.filterwarnings('ignore')
    town, survey, homes, models, wings = map(load, ('town', 'survey', 'homes', 'roofs', 'wings'))
    R.lon, R.lat = town['origin']
    with rasterio.open('build/ground.tif') as g, rasterio.open('build/surface.tif') as top:
        R.grid, R.surface = top.transform, top.read(1)-g.read(1)
    original, derived = registration(), registration(legacy=True)
    mapped = {b['id'] for b in town['buildings']}
    buildings = town['buildings']+survey['buildings']
    source = ''.join(f.read_text() for f in Path('.').glob('*.swift'))
    custom = {int(k.replace('_', '')) for k in re.findall(r'\b\d[\d_]{5,}\b', source)}
    local = {k: v for f in Path('areas').glob('*.json') for k, v in json.loads(f.read_text()).items()}
    roads = [r for r in town['roads'] if r['width'] >= 3.5 or not r.get('grass') and not r.get('parkWalk')]
    lines = [sh.LineString(r['points']) for r in roads]
    paths = (roads, lines, sh.STRtree(lines), sh.STRtree([sh.Polygon(b['points']).buffer(0) for b in buildings]), [b['id'] for b in buildings])
    result = [r for r in load('annexes') if not r.get('cut')]
    done = {r['id'] for r in result}
    rows, left_out = [], []
    for b in buildings:
        key, home = str(b['id']), homes.get(str(b['id']))
        if (not home or b['id'] in custom | done or stock.owns(b['id']) or key in wings or models.get(key, {}).get('kind') in (None, 'clinic', 'estimated')
                or np.hypot(*np.mean(b['points'], axis=0)) < 150 or sh.Polygon(b['points']).area < 55
                or any(q in home for q in ('wing', 'garageRun', 'marston'))):
            continue
        entry = local.get(key, {})
        transform = original if b['id'] in mapped else derived
        found = placed(b, home, transform, models[key], entry['at']) if 'at' in entry else X.search(b, home, transform, models[key])
        if not found:
            continue
        before, after, count, parts, fitted = found
        at = np.mean(b['points'], axis=0).round().astype(int).tolist()
        if 'cut' not in entry and (entry.get('shapes') or entry.get('ridge') or entry.get('storeys')):
            left_out.append((key, at, 'local details'))
            continue
        a, c = np.array(home['a']), np.array(home['b'])
        length = np.linalg.norm(c-a)
        u = (c-a)/length
        spans = []
        for part in parts:
            on = [float((np.array(q)-a)@u) for q in part.exterior.coords if sh.LineString([a, c]).distance(sh.Point(q)) < .02]
            spans.append((min(on), max(on)) if len(on) > 1 else None)
        if None in spans or min(q-p for p, q in spans) < 1.3:
            left_out.append((key, at, 'cut along the front'))
            continue
        if spans[0][0] > spans[1][0]:
            parts, fitted, spans = parts[::-1], fitted[::-1], spans[::-1]
        cut = spans[0][1]
        # A porch in front can pull the eaves of a two-storey part too low.
        if entry.get('floors') == 2:
            tall = max(0, 1, key=lambda i: fitted[i][2]+fitted[i][3])
            data = R.samples(parts[tall], original if b['id'] in mapped else derived)
            fitted[tall] = two_floors(fitted[tall], data)
        # Gables along a front lift the fitted eaves. A street view can place them.
        if 'eaves' in entry:
            tall = max(0, 1, key=lambda i: fitted[i][2]+fitted[i][3])
            kind, shape, base, rise = fitted[tall]
            fitted[tall] = kind, shape, entry['eaves'], round(base+rise-entry['eaves'], 3)
        eaves = [m[2] for m in fitted]
        # A tree over the outline can pass for a tall part.
        if max(eaves) > 8:
            left_out.append((key, at, 'eaves too high'))
            continue
        if 'cut' in entry:
            sides, limits = even(entry['cut'], len(home['runs']), cut, float(length))
        else:
            sides, limits = share(home, b['id'], cut, eaves)
        if not sides:
            left_out.append((key, at, f'cut at {cut:.1f} of {length:.1f} m, houses at {[round(x, 1) for x in limits]}, eaves {np.round(eaves, 1).tolist()}'))
            continue
        made = []
        for part, model, row in zip(parts, fitted, sides):
            ring = np.array(part.exterior.coords)[:-1].round(3)
            if sh.LinearRing(ring).is_ccw != sh.LinearRing(b['points']).is_ccw:
                ring = ring[::-1]
            piece = dict(points=ring.tolist(), roof=R.mesh(sh.Polygon(ring), model))
            if row:
                piece['home'] = front(home, b['id'], row, limits, ring, paths, 'cut' in entry)
            made.append(piece)
        if any('home' in p and p['home'] is None for p in made):
            left_out.append((key, at, 'house too narrow'))
            continue
        # The first part keeps the id, so it must hold a front door.
        if 'home' not in made[0]:
            made = made[::-1]
        result.append(dict(id=b['id'], annex=FIRST+len(rows), cut=True, parts=made))
        rows.append((before, after, count))
        print(key, at, f'{before:.2f} -> {after:.2f} cut at {cut:.1f} of {length:.1f} m, eaves', np.round(eaves, 1).tolist(), 'houses', [len(p['home']['runs']) if 'home' in p else 0 for p in made])
    for r in left_out:
        print('left out', *r)
    e = np.array(rows)
    print(len(rows), 'fronts cut, mean error on reserved pixels', np.average(e[:, :2], axis=0, weights=e[:, 2]).round(2).tolist())
    Path('annexes.json').write_text(json.dumps(result, separators=(',', ':'), allow_nan=False)+'\n')
