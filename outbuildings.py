"""Find garages and sheds that no map outline covers.

OpenStreetMap and OS OpenMap Local leave out most small outbuildings. The 2022
EA surface shows them as compact, solid, low blocks. This step looks at raised
cells which nothing in the model explains, fits a rectangle to each block and
keeps the ones with straight sides and a smooth, solid top. Hedges, trees and
vehicles fail at least one of those tests. A block is called a garage if it is
large enough for a car and can be reached from a road. That is an estimate, as
are its door, roof covering and colours.
"""
import json
from collections import Counter
from pathlib import Path

import numpy as np
import rasterio
import shapely as sh
from scipy.ndimage import binary_opening, find_objects, label

import split_drives
import stock
from national_grid import registration
from terraces import coverage, fit, rect


def load(name):
    return json.loads(Path(name+'.json').read_text())


town, survey, streets = load('town'), load('survey'), load('streets')
lon, lat = town['origin']
grid = registration(legacy=True)
with rasterio.open('build/ground.tif') as g, rasterio.open('build/surface.tif') as s, rasterio.open('build/first.tif') as f:
    ground = g.read(1)
    height, first = s.read(1)-ground, f.read(1)-ground
    cells = s.transform
    old = stock.outdated_cells(ground.shape, cells)
height[old] = first[old] = 0


# Position and size read from the raised cells, doors from the street views.
# "u" runs along the ridge, or along the longer side of a pyramid roof.
SEEN = [
    # A double garage in front of a house on Overton Drive. Lidar shows its gable.
    dict(p=[978.1, -138.6], u=[-.407, .913], l=6.0, w=5.4, eave=2.4, ridge=3.6, roof='long', use='garage', doors=1, side=0, apron=5, wide=True, paint='#2b3550'),
    # A deep garage in front of a house on Bannister Road, with one wide door.
    dict(p=[1381.7, 451.0], u=[.572, .82], l=8.8, w=5.7, eave=2.35, ridge=4.4, roof='long', use='garage', doors=1, side=0, apron=3, wide=True, paint='#6d4030'),
    # Between two houses at the end of Hunt Road, with a pair of dark doors.
    dict(p=[1275.9, 434.7], u=[.823, -.568], l=6, w=5.4, eave=2.6, ridge=4.2, roof='long', use='garage', doors=2, side=2, apron=3.5, paint='#3b3029'),
    # Behind the brick wall on Cheshire Road. The doors were out of sight.
    dict(p=[1304.7, 505.6], u=[.63, .776], l=6.6, w=5.4, eave=2.6, ridge=4.0, roof='hip', use='garage', doors=2, side=3, apron=2.5),
    # Two garages side by side on Bannister Road, one with a wide door and one
    # with a pair. The search had found only a strip of the second.
    dict(p=[1434.2, 414.6], u=[.58, .815], l=6, w=6, eave=2.5, ridge=4.4, roof='long', use='garage', doors=1, side=2, apron=3.5, wide=True, paint='#6d4030'),
    dict(p=[1435.3, 421.6], u=[.58, .815], l=6.2, w=6.2, eave=2.6, ridge=4.7, roof='long', use='garage', doors=2, side=2, apron=3.5, paint='#2c2f33'),
    # In front of a house on Henrietta Road, which hid it from the search.
    dict(p=[509.0, -110.1], u=[.79, .61], l=5.4, w=5.4, eave=2.5, ridge=3.9, roof='long', use='garage', doors=1, side=0, apron=4, wide=True, paint='#3b3f42'),
]


def pixel(p):
    x, y = np.atleast_2d(p).T
    e, n = grid.transform(lon+x/69060, lat-y/111260)
    return np.column_stack((e-469000, 207100-n))


def local(q):
    q = np.atleast_2d(q)
    a, b = grid.transform(q[:, 0]+469000, 207100-q[:, 1], direction='INVERSE')
    return np.column_stack(((a-lon)*69060, (lat-b)*111260))


def paint(mask, shapes, grow):
    for q in shapes:
        poly = sh.Polygon(pixel(q)).buffer(grow)
        l, t, r, b = map(int, poly.bounds)
        yy, xx = np.mgrid[t:b+1, l:r+1]
        k = sh.contains_xy(poly, xx+.5, yy+.5)
        mask[yy[k], xx[k]] = True


def blocks():
    """Fitted rectangles in grid cells with their mean and edge heights."""
    known = np.zeros(height.shape, bool)
    paint(known, [b['points'] for b in town['buildings']+survey['buildings']], .55)
    paint(known, load('modelled'), .55)
    raised = (height > 1.75) & (height < 4.6) & (first-height < .5) & ~known
    # Drop one-cell strips: fences and the rims of taller roofs.
    square2 = np.ones((2, 2))
    whole = binary_opening(raised, square2)
    masks = [whole]
    # A flat roof often touches a hedge or a neighbour. Looking at one level
    # at a time parts them.
    for base in np.arange(1.75, 4.1, .2):
        masks.append(binary_opening(whole & (np.abs(height-base-.3) <= .3), square2))
    found = []
    for mask in masks:
        tag, n = label(mask)
        for i, sl in enumerate(find_objects(tag), 1):
            k = tag[sl] == i
            area = int(k.sum())
            if not 7 <= area <= 260:
                continue
            ys, xs = np.nonzero(k)
            cells = np.column_stack((xs+sl[1].start+.5, ys+sl[0].start+.5))
            # Skip obviously ragged shapes before the slower fit.
            box = sh.MultiPoint(cells).minimum_rotated_rectangle.buffer(.5, join_style='mitre')
            if area < .62*box.area:
                continue
            l, t = cells.min(axis=0)-3
            r, b = cells.max(axis=0)+3
            yy, xx = np.mgrid[int(t):int(b)+1, int(l):int(r)+1]
            if yy.min() < 0 or xx.min() < 0 or yy.max() >= height.shape[0] or xx.max() >= height.shape[1]:
                continue
            around = np.column_stack((xx.ravel()+.5, yy.ravel()+.5))
            got = fit(cells, around, (tag[yy, xx] == i).ravel().astype(float))
            if got is None:
                continue
            found.append(measure(*got, area, around, xx, yy))
    return [f for f in found if f]


def pitched():
    """Garages that blocks() misses: pyramid roofs, and roofs joined to a neighbour."""
    known = np.zeros(height.shape, bool)
    paint(known, [b['points'] for b in town['buildings']+survey['buildings']], .55)
    paint(known, load('modelled'), .55)
    raised = (height > 1.75) & (height < 5) & (first-height < .5) & ~known
    found = []
    # Wider openings cut the thin bridge to the next roof or hedge.
    for width in (3, 4):
        tag, n = label(binary_opening(raised, np.ones((width, width))))
        for i, sl in enumerate(find_objects(tag), 1):
            k = tag[sl] == i
            area = int(k.sum())
            if not 14 <= area <= 90:
                continue
            ys, xs = np.nonzero(k)
            cells = np.column_stack((xs+sl[1].start+.5, ys+sl[0].start+.5))
            l, t = cells.min(axis=0)-3
            r, b = cells.max(axis=0)+3
            yy, xx = np.mgrid[int(t):int(b)+1, int(l):int(r)+1]
            if yy.min() < 0 or xx.min() < 0 or yy.max() >= height.shape[0] or xx.max() >= height.shape[1]:
                continue
            around = np.column_stack((xx.ravel()+.5, yy.ravel()+.5))
            got = fit(cells, around, (tag[yy, xx] == i).ravel().astype(float))
            if got is None:
                continue
            q, score = got
            row = measure(q, score, area, around, xx, yy)
            if row is None or score < .7 or not 3.4 < q[3] < 8 or q[2] > 12.5:
                continue
            inner = coverage([*q[:2], q[2]-.6, q[3]-.6, q[4]], around) > .5
            z, d = height[yy, xx].ravel()[inner], around[inner]-q[:2]
            c = np.abs(d[:, 0]*np.cos(q[4])+d[:, 1]*np.sin(q[4]))
            a = np.abs(-d[:, 0]*np.sin(q[4])+d[:, 1]*np.cos(q[4]))
            best = None
            for kind, x, half in (('long', a, q[3]/2), ('short', c, q[2]/2), ('hip', np.maximum(a, c-(q[2]-q[3])/2), q[3]/2)):
                A = np.column_stack((np.ones(len(z)), x))
                w = np.linalg.lstsq(A, z, rcond=None)[0]
                error = np.sqrt(np.mean((A@w-z)**2))
                if best is None or error < best[0]:
                    best = error, kind, w, half
            error, kind, w, half = best
            # A clear slope tells a roof from a clipped tree.
            if error > .33 or error > .7*np.std(z) or not -1.2 < w[1] < -.25:
                continue
            row['pitch'] = kind, float(w[0]+w[1]*half), float(w[0])
            found.append(row)
    return sorted(found, key=lambda b: -b['area']*(b['score']-.5))


def measure(q, score, area, around, xx, yy):
    """Heights inside a rectangle and how well a simple roof explains them."""
    inner = coverage([*q[:2], max(q[2]-1.2, 1), max(q[3]-1.2, 1), q[4]], around) > .5
    z = height[yy, xx].ravel()[inner]
    if len(z) < 3:
        return None
    d = around[inner]-q[:2]
    a = np.abs(-d[:, 0]*np.sin(q[4])+d[:, 1]*np.cos(q[4]))
    c = np.abs(d[:, 0]*np.cos(q[4])+d[:, 1]*np.sin(q[4]))
    fits = []
    for x in (a, c, None):
        A = np.column_stack((np.ones(len(z)), x)) if x is not None else np.ones((len(z), 1))
        w = np.linalg.lstsq(A, z, rcond=None)[0]
        fits.append((np.sqrt(np.mean((A@w-z)**2)), w))
    return dict(q=q, score=score, area=area, z=z, along=fits[0], across=fits[1], flat=fits[2],
                gap=float(np.median((first-height)[yy, xx].ravel()[inner])))


def obstacles():
    """Everything an outbuilding may not touch, split by what a wall may meet."""
    homes = load('homes')
    walls = [sh.Polygon(b['points']).buffer(0) for b in town['buildings']+survey['buildings']]
    walls += [sh.Polygon(q).buffer(0) for q in load('modelled')]
    keep = [sh.Polygon(q).buffer(.15) for q in streets['road']+streets['walk']]
    keep += [sh.LineString(r['points']).buffer(r['width']/2+.35) for r in town['roads']]
    keep += [sh.Polygon(q).buffer(.1) for q in town['lots']+town['bays']]
    keep += [sh.Point(t[0], t[1]).buffer(.45) for t in survey['trees']+town['trees']]
    for name in ('woodland', 'scrub', 'verges', 'park_hedges'):
        keep += [sh.Point(t[0], t[1]).buffer(.4) for t in load(name)]
    keep += [sh.Point(g['x'], g['z']).buffer(.25) for g in load('gardens')]
    # The lidar shows these blocks, so a front path that is only a guess gives way.
    keep += split_drives.strips(blocks=False)
    keep += [sh.LineString(o['points']).buffer(o['width']/2+.15) for o in load('door_paths') if 'width' in o]
    for car in load('kerb_cars'):
        p, u = np.array(car['p']), np.array(car['u'])
        keep.append(sh.LineString([p-u*2, p+u*2]).buffer(1.2))
    for b in load('frontages')['boundaries']:
        keep.append(sh.LineString([b['a'], b['b']]).buffer(.35))
    for car in load('drive_cars'):
        h = homes[str(car['home'])]
        a, b = np.array(h['a']), np.array(h['b'])
        n = np.array([a[1]-b[1], b[0]-a[0]])/np.linalg.norm(b-a)
        keep.append(sh.Polygon([a, b, b+n*13, a+n*13]))
    # A clear strip before every house front. Blocks are trimmed back to it.
    strips = []
    for h in homes.values():
        a, b = np.array(h['a']), np.array(h['b'])
        n = np.array([a[1]-b[1], b[0]-a[0]])/np.linalg.norm(b-a)
        strips.append(sh.Polygon([a, b, b+n*2.2, a+n*2.2]).buffer(0))
    return walls, keep, strips, homes


def square(ring):
    """Centre, long axis, length and width of a rectangle."""
    ring = np.array(ring)[:4]
    a, b = ring[1]-ring[0], ring[2]-ring[1]
    if np.linalg.norm(a) < np.linalg.norm(b):
        a, b = b, a
    return ring.mean(axis=0), a/np.linalg.norm(a), float(np.linalg.norm(a)), float(np.linalg.norm(b))


def beside(c, u, l, away):
    """Median height along both sides of a block, that far from its middle line."""
    n = np.array([-u[1], u[0]])
    s = np.linspace(-l*.35, l*.35, 9)[:, None]
    out = []
    for k in (away, -away):
        x, y = (pixel(c+u*s+n*k)+[469000, -207100]).T
        col, row = ~cells*(x, -y)
        out.append(float(np.median(height[row.astype(int), col.astype(int)])))
    return out


def choose(found, extra):
    from terraces import apart
    walls, keep, strips, homes = obstacles()
    solid, clear = sh.STRtree(walls), sh.STRtree(keep)
    limits = sh.STRtree(walls+strips)
    ways = sh.STRtree([sh.LineString(r['points']) for r in town['roads'] if r['width'] >= 3])
    keys = list(homes)
    fronts = sh.STRtree([sh.LineString([h['a'], h['b']]) for h in homes.values()])
    paved = sh.STRtree(walls+[k for k in keep]+[sh.Polygon(q).buffer(0) for q in streets['drives']])
    edge = sh.Polygon(town['boundary']).buffer(-3)
    site = sh.Polygon(stock.SITE)
    count, placed, out, hedges = Counter(), [], [], []
    # Garages that street views show and the search cannot part from a house.
    for row in SEEN:
        c, u = np.array(row['p']), np.array(row['u'])
        a, b = u*row['l']/2, np.array([-u[1], u[0]])*row['w']/2
        placed.append(sh.Polygon([c-a-b, c+a-b, c+a+b, c-a+b]))
        out.append({**row, 'home': int(keys[int(fronts.query_nearest(placed[-1], all_matches=False)[0])])})
        count['seen'] += 1
    # Prefer the largest block that fits well, so a level slice never
    # replaces the whole pitched roof it came from.
    queue = sorted(found, key=lambda b: -b['area']*(b['score']-.5))+extra
    for b in queue:
        shape = min(b['along'][0], b['across'][0], b['flat'][0])
        if 'pitch' not in b and (b['score'] < .7 or shape > .22 or b['q'][3] < 2):
            count['uneven or ragged'] += 1
            continue
        ring = local(rect(b['q']))
        poly = sh.Polygon(ring)
        if any(poly.intersection(p).area > .25*poly.area for p in placed):
            count['same block again'] += 1
            continue
        c = np.array(poly.centroid.coords[0])
        if not edge.contains(poly) or np.hypot(*c) < 150 or site.intersects(poly):
            count['outside the area'] += 1
            continue
        if fronts.query_nearest(poly, return_distance=True, all_matches=False)[1][0] > 38:
            count['away from houses'] += 1
            continue
        if (b['q'][3] < 2.4 and 4.3 < b['q'][2] < 7 and ways.query_nearest(poly, return_distance=True, all_matches=False)[1][0] < 16
                and solid.query_nearest(poly, return_distance=True, all_matches=False)[1][0] > .7):
            count['shaped like a van'] += 1
            continue
        if clear.query(poly, predicate='intersects').size:
            count['on a road, tree or car'] += 1
            continue
        poly = apart(poly, [limits.geometries[j] for j in limits.query(poly)]+[p for p in placed if p.intersects(poly)])
        if poly is None:
            count['inside a building'] += 1
            continue
        home = keys[int(fronts.query_nearest(poly, all_matches=False)[0])]
        c, u, l, w = square(poly.exterior.coords)
        if w < 1.8 or l*w < 5 or l > 6*w:
            count['too thin'] += 1
            continue
        # Ridge along the long side, along the short side, or a flat roof.
        level = float(np.median(b['z']))
        roof, eave, ridge = 'flat', level, level
        for kind, (error, coef), half in (('long', b['along'], w/2), ('short', b['across'], l/2)):
            if len(coef) == 2 and -1.1 < coef[1] < -.12 and error < .72*b['flat'][0] and error <= shape+.01:
                roof, ridge, eave = kind, coef[0], coef[0]+coef[1]*half
        if 'pitch' in b:
            roof, eave, ridge = b['pitch']
        # A long, thin, flat block that is taller than a shed and clear of the
        # houses is not a building of its own. Street views show clipped hedges
        # there, or the ridge of a pitched garage. The ground beside it tells
        # them apart, and the pitched search then places the garage.
        gap = solid.query_nearest(poly, return_distance=True, all_matches=False)[1][0]
        if roof == 'flat' and l > 3*w and w < 3 and ridge > 2.65 and gap > 1.2:
            slope = beside(c, u, l, 2)
            if .55*ridge < min(slope) and max(slope) < .85*ridge and max(beside(c, u, l, 4)) < .55*ridge:
                # Tried again at its full width if the pitched search has none.
                count['the ridge of a pitched roof'] += 1
                q = [*b['q'][:3], 5.0, *b['q'][4:]]
                queue.append({**b, 'q': q, 'pitch': ('long', float(np.mean(slope))-.25, ridge)})
                continue
            if max(beside(c, u, l, 3)) < .35*ridge:
                count['a tall clipped hedge'] += 1
                hedges.append(dict(p=c.round(2).tolist(), u=u.round(4).tolist(), l=round(l, 2), height=round(ridge, 2)))
                placed.append(poly)
                continue
        eave = float(np.clip(eave, 1.75, 3.4))
        ridge = float(np.clip(ridge, eave, eave+2))
        entry = dict(p=c.round(2).tolist(), u=u.round(4).tolist(), l=round(l, 2), w=round(w, 2),
                     eave=round(eave, 2), ridge=round(ridge, 2), roof=roof, use='shed', doors=0, side=0,
                     home=int(home), apron=0)
        # A garage must fit a car and have an open way to a road.
        n = np.array([-u[1], u[0]])
        best = None
        for side, (d, reach, span) in enumerate(((u, l/2, w), (-u, l/2, w), (n, w/2, l), (-n, w/2, l))):
            if span < 2.55 or 2*reach < 4.1 or level < 1.95:
                continue
            start = c+d*(reach+.2)
            j, far = ways.query_nearest(sh.Point(start), return_distance=True, all_matches=False)
            end = np.array(sh.get_coordinates(sh.shortest_line(sh.Point(start), ways.geometries[j[0]]))[1])
            if far[0] > 32 or (end-start)@d < .35*far[0]:
                continue
            lane = sh.LineString([start, start+d*2.6, end]).buffer(1)
            if any(lane.intersection(walls[k]).area > .15 for k in solid.query(lane)):
                continue
            if best is None or far[0] < best[0]:
                best = (float(far[0]), side, span, start, d)
        if best:
            entry.update(use='garage', side=best[1], doors=max(1, round(best[2]/2.9)))
            # Paving before the doors, as far as nothing else is in the way.
            far, side, span, start, d = best
            across = np.array([-d[1], d[0]])*(span/2-.2)
            for depth in (5.5, 4.5, 3.5, 2.5, 1.5):
                pad = sh.Polygon([start-across, start+across, start+across+d*depth, start-across+d*depth])
                if not paved.query(pad, predicate='intersects').size and not any(pad.intersects(p) for p in placed):
                    entry['apron'] = depth
                    break
        elif l*w > 15:
            entry['use'] = 'store'
        placed.append(poly)
        out.append(entry)
        count[entry['use']] += 1
    out.sort(key=lambda e: e['p'])
    return out, count, sorted(hedges, key=lambda h: h['p'])


if __name__ == '__main__':
    out, count, hedges = choose(blocks(), pitched())
    print(dict(count))
    Path('outbuildings.json').write_text(json.dumps(out, separators=(',', ':'))+'\n')
    # hedges.py plants these.
    Path('tall_hedges.json').write_text(json.dumps(hedges, separators=(',', ':'))+'\n')
