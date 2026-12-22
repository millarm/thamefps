"""Find ordinary houses that the Ordnance Survey outlines merge or omit.

OS OpenMap Local draws whole rows, with the gaps between them, as one shape,
and survey.py drops any shape that touches a road or a mapped building. The
EA one-metre surface still shows each roof. This step cuts the raised surface
into straight rectangular sections, keeps those with an address point and a
well-fitting pitched or flat roof, and replaces a merged outline when its
sections explain the surface better. Addresses are counted, never retained.
"""
import json
import re
import glob
import numpy as np
import shapely as sh
from scipy.ndimage import label
from scipy.optimize import minimize

FIRST = 9300000000


def reserved_ids():
    """Buildings with their own code or refinement keep their outline."""
    found = set()
    for name in glob.glob('*.swift')+glob.glob('*.py'):
        if name != 'terraces.py':
            found |= {int(k) for k in re.findall(r'\b9[012]\d{8}\b', open(name).read())}
    return found


def rect(q):
    x, y, l, w, t = q
    u = np.array([np.cos(t), np.sin(t)])
    n = np.array([-u[1], u[0]])
    c = np.array([x, y])
    return np.array([c-u*l/2-n*w/2, c+u*l/2-n*w/2, c+u*l/2+n*w/2, c-u*l/2+n*w/2])


def coverage(q, xy):
    """Soft share of each one-metre cell inside a rectangle."""
    x, y, l, w, t = q
    dx, dy = xy[:, 0]-x, xy[:, 1]-y
    a = np.abs(dx*np.cos(t)+dy*np.sin(t))
    b = np.abs(-dx*np.sin(t)+dy*np.cos(t))
    return np.clip(l/2-a+.5, 0, 1)*np.clip(w/2-b+.5, 0, 1)


def fit(cells, around, mask):
    """Best rectangle for a set of raised cells, and its overlap score."""
    box = sh.MultiPoint(cells).minimum_rotated_rectangle
    if box.geom_type != 'Polygon':
        return None
    p = np.array(box.exterior.coords)[:4]
    a, b = p[1]-p[0], p[2]-p[1]
    if np.linalg.norm(a) < np.linalg.norm(b):
        a, b = b, a
    start = [*p.mean(axis=0), np.linalg.norm(a)+.6, np.linalg.norm(b)+.6, np.arctan2(a[1], a[0])]

    def cost(q):
        if q[2] < 2 or q[3] < 2:
            return 1
        c = coverage(q, around)
        return 1-(c*mask).sum()/max(1, (c+mask-c*mask).sum())
    best = None
    for turn in (0, .12, -.12):
        for shrink in (0, 1.2):
            s = np.array(start)+[0, 0, -shrink, -shrink, turn]
            simplex = np.vstack([s, s+np.diag([.7, .7, 1, 1, .1])])
            r = minimize(cost, s, method='Nelder-Mead', options=dict(initial_simplex=simplex, maxiter=260, xatol=.01, fatol=1e-4))
            if best is None or r.fun < best.fun:
                best = r
    q = best.x.copy()
    if q[2] < q[3]:
        q = np.array([q[0], q[1], q[3], q[2], q[4]+np.pi/2])
    return q, 1-best.fun


def divide(cells, depth=0):
    """Rectangles for one connected patch, cutting bends and offsets."""
    if len(cells) < 18:
        return []
    lo, hi = cells.min(axis=0)-3, cells.max(axis=0)+3
    gx, gy = np.meshgrid(np.arange(lo[0], hi[0]+.5), np.arange(lo[1], hi[1]+.5))
    around = np.column_stack((gx.ravel(), gy.ravel()))
    have = {tuple(c) for c in np.round(cells*2).astype(int)}
    mask = np.array([tuple(c) in have for c in np.round(around*2).astype(int)], float)
    whole = fit(cells, around, mask)
    if whole is None:
        return []
    q, score = whole
    if score > .84 or depth > 4 or len(cells) < 50:
        return [(q, score)]
    # Try cuts across both axes, keeping the pair with the best joint fill.
    best = (score+.035, None)
    for axis in (q[4], q[4]+np.pi/2):
        s = np.einsum('ij,j->i', cells-q[:2], [np.cos(axis), np.sin(axis)])
        for cut in np.arange(s.min()+4, s.max()-3.9, 1.0):
            sides = [cells[s < cut], cells[s >= cut]]
            if min(map(len, sides)) < 18:
                continue
            fill = 0
            for part in sides:
                area = sh.MultiPoint(part).buffer(.5, cap_style='square').minimum_rotated_rectangle.area
                fill += len(part)*min(1, len(part)/area)
            fill /= len(cells)
            if fill > best[0]:
                best = (fill, sides)
    if best[1] is None:
        return [(q, score)]
    parts = [r for side in best[1] for r in divide(side, depth+1)]
    if not parts:
        return [(q, score)]
    joint = sum(s*q[2]*q[3] for q, s in parts)/sum(q[2]*q[3] for q, _ in parts)
    return parts if joint > score+.03 else [(q, score)]


def sections(extra, town, height, first, pixel, local, points, boundary, refined):
    import roofs
    skip = reserved_ids()
    skip |= refined
    mapped = [sh.Polygon(b['points']).buffer(0) for b in town['buildings']]
    outlines = [sh.Polygon(b['points']).buffer(0) for b in extra]
    fixed = mapped+[o for o, b in zip(outlines, extra) if b['id'] in skip]
    # Outlines the game's own code adds, from --export-outlines.
    fixed += [sh.Polygon(p).buffer(0) for p in json.load(open('modelled.json'))]
    address = sh.STRtree(sh.points(points))
    # Local coordinates of every cell. The survey grid is turned by about a
    # degree, so rectangles are fitted in cells and converted afterwards.
    rows, cols = height.shape
    solid = (height > 2.25) & (height < 14) & (first-height < 2.5)

    def cells_of(poly):
        return sh.transform(poly, lambda xy: np.column_stack(pixel(*xy.T)))

    def to_local(corners):
        x, y = local(corners[:, 0]+469000, 207100-corners[:, 1])
        return np.column_stack((x, y))
    blocked = np.zeros(height.shape, bool)
    for p in fixed:
        if p.geom_type != 'Polygon' or p.is_empty:
            continue
        o = cells_of(p).buffer(.9)
        l, t, r, b = map(int, o.bounds)
        if l < 0 or t < 0 or r >= cols or b >= rows:
            continue
        yy, xx = np.mgrid[t:b+1, l:r+1]
        blocked[t:b+1, l:r+1] |= sh.contains_xy(o, xx+.5, yy+.5)
    inside = np.zeros(height.shape, bool)
    o = cells_of(boundary)
    yy, xx = np.mgrid[0:rows, 0:cols]
    inside = sh.contains_xy(o, xx+.5, yy+.5)
    free = solid & ~blocked & inside
    found = []
    # Two-storey roofs first, then bungalows in what is left.
    taken = np.zeros(height.shape, bool)
    for low, high in ((4.35, 14), (2.25, 6.2)):
        level = free & (height > low) & (height < high) & ~taken
        # Join only cells sharing an edge, so corners stay separate.
        tag, count = label(level)
        index = np.argsort(tag.ravel(), kind='stable')
        edges = np.searchsorted(tag.ravel()[index], np.arange(1, count+2))
        for k in range(count):
            ids = index[edges[k]:edges[k+1]]
            if not 24 <= len(ids) <= 2600:
                continue
            cells = np.column_stack((ids % cols+.5, ids//cols+.5)).astype(float)
            box = to_local(cells)
            if not len(address.query(sh.MultiPoint(box).envelope.buffer(2))):
                continue
            for q, score in divide(cells):
                corners = to_local(rect(q))
                poly = sh.Polygon(corners)
                if q[3] < 4 or q[3] > 13.5 or q[2] > 75 or not 26 < poly.area < 740 or score < .72:
                    continue
                doors = address.query(poly.buffer(1.3), predicate='contains')
                if not len(doors):
                    continue
                error, model = roof_error(roofs, poly, q, height)
                if error is None:
                    continue
                found.append(dict(corners=corners, poly=poly, score=score, error=error, doors=len(doors), q=q, kind=model))
                m = rect((q[0], q[1], q[2]+2, q[3]+2, q[4]))
                l, t = np.floor(m.min(axis=0)).astype(int)
                r, b = np.ceil(m.max(axis=0)).astype(int)
                yy2, xx2 = np.mgrid[max(0, t):b+1, max(0, l):r+1]
                taken[max(0, t):b+1, max(0, l):r+1] |= sh.contains_xy(sh.Polygon(m), xx2+.5, yy2+.5)
    return found, fixed, skip, solid, cells_of, to_local


def roof_error(roofs, poly, q, height):
    """Median and typical error of the usual roof fit on reserved cells."""
    inset = sh.Polygon(rect(q)).buffer(-.74)
    if inset.is_empty:
        return None, None
    l, t, r, b = map(int, inset.bounds)
    if l < 0 or t < 0 or r >= height.shape[1] or b >= height.shape[0]:
        return None, None
    yy, xx = np.mgrid[t:b+1, l:r+1]
    keep = sh.contains_xy(inset, xx+.5, yy+.5)
    xx, yy = xx[keep], yy[keep]
    z = height[yy, xx]
    train = (xx+2*yy) % 5 != 0
    if train.sum() < 10 or (~train).sum() < 3:
        return None, None
    # Work in cells; the fit does not depend on the choice of origin.
    xy = np.column_stack((xx+.5, yy+.5))
    p = sh.Polygon(rect(q))
    kind, parts, base, rise = roofs.fit(p, dict(id=0, height=2.2), (xy, z, train))
    if kind == 'estimated':
        return None, None
    e = np.abs(base+rise*roofs.shape(xy[~train], parts)-z[~train])
    return float(np.mean(np.minimum(e, 3))), (kind, base, rise, parts)


def apart(poly, others):
    """Shorten a rectangle slightly until it clears its neighbours."""
    ring = np.array(poly.exterior.coords)[:4]
    for _ in range(14):
        now = sh.Polygon(ring)
        clash = [o for o in others if now.intersection(o).area > .02]
        if not clash:
            return now
        mids = (ring+np.roll(ring, -1, axis=0))/2
        # Move in whichever wall lies deepest inside the neighbour.
        depth = [now.intersection(clash[0]).centroid.distance(sh.Point(m)) for m in mids]
        i = int(np.argmin(depth))
        j = (i+1) % 4
        inward = now.centroid.coords[0]-mids[i]
        normal = np.array([ring[j][1]-ring[i][1], ring[i][0]-ring[j][0]])
        normal /= np.linalg.norm(normal)
        normal *= np.sign(normal@inward)
        ring[[i, j]] += normal*.12
    return None


def rebuild(extra, heights, town, height, first, pixel, local, roof, points, boundary, refined):
    import roofs
    found, fixed, skip, solid, cells_of, to_local = sections(extra, town, height, first, pixel, local, points, boundary, refined)
    roads = [(sh.LineString(r['points']), r['width']) for r in town['roads']]
    # Leave room to walk beside a path. Fronts may stand on a pavement.
    # The Corbetts Way street photograph was taken from beside a new house.
    photographer = sh.Point(-66.29, 515.67).buffer(.6)
    ways = sh.STRtree([l.buffer(w/2 if w >= 3.5 else max(.8, w/2)+.45) for l, w in roads]+[photographer])
    centre = sh.Point(0, 0)

    def surface_error(area, shapes, models):
        """Mean height error on reserved cells, with bare ground elsewhere."""
        l, t, r, b = map(int, area.bounds)
        yy, xx = np.mgrid[t:b+1, l:r+1]
        keep = sh.contains_xy(area, xx+.5, yy+.5) & ((xx+2*yy) % 5 == 0)
        xy = np.column_stack((xx[keep]+.5, yy[keep]+.5))
        z = np.where(solid[t:b+1, l:r+1], height[t:b+1, l:r+1], 0)[keep]
        guess = np.zeros(len(z))
        for s, m in zip(shapes, models):
            within = sh.contains_xy(cells_of(s), *xy.T)
            if within.any():
                guess[within] = np.maximum(guess[within], m[1]+m[2]*roofs.shape(xy[within], m[3]))
        return float(np.minimum(np.abs(guess-z), 3).mean())

    def whole_model(poly):
        """The roof the game would fit to an unchanged outline."""
        o = cells_of(poly)
        inset = o.buffer(-.74)
        l, t, r, b = map(int, inset.bounds)
        yy, xx = np.mgrid[t:b+1, l:r+1]
        keep = sh.contains_xy(inset, xx+.5, yy+.5)
        xx, yy = xx[keep], yy[keep]
        data = (np.column_stack((xx+.5, yy+.5)), height[yy, xx], (xx+2*yy) % 5 != 0)
        kind, parts, base, rise = roofs.fit(o, dict(id=0, height=3), data)
        return kind, base, rise, parts
    good = [f for f in found if f['error'] < .95 and f['poly'].distance(centre) > 218]
    used, count = set(), dict(passages=0, divided=0, kept=0, added=0, links=0, clash=0)
    # A mapped house can sit a few metres off the survey. What sticks out on one
    # side is not another house, unless both have an address and a full width.
    beside = sh.STRtree(fixed)
    address = sh.STRtree(sh.points(points))

    def remainder(f):
        for j in beside.query(f['poly'].buffer(1.4), predicate='intersects'):
            if f['q'][3] < 5.4 or not len(address.query(fixed[j], predicate='contains')):
                return True
        return False
    kept = [f for f in good if not remainder(f)]
    print('Remainders of mapped houses left out', len(good)-len(kept))
    good = kept

    def passages(f):
        """Open a row where a mapped footpath runs through it."""
        ring = np.array(f['corners'])
        a, along = ring[0], ring[1]-ring[0]
        length = np.linalg.norm(along)
        along /= length
        stops = []
        for line, w in roads:
            if w >= 3.5 or not line.intersects(f['poly']):
                continue
            inside = line.intersection(f['poly'])
            across = np.hypot(*np.subtract(inside.bounds[2:], inside.bounds[:2]))
            if across < .6*f['q'][3]:
                continue
            spots = [(np.array(c)-a)@along for part in sh.get_parts(inside) for c in part.coords]
            if max(spots)-min(spots) < 4:
                stops.append((min(spots)-max(.8, w/2)-.5, max(spots)+max(.8, w/2)+.5))
        if not stops:
            return [f]
        stops.sort()
        parts, start = [], 0.
        for lo, hi in [*stops, (length, length)]:
            if lo-start > 4.4:
                corners = np.array([ring[0]+along*start, ring[0]+along*lo, ring[3]+along*lo, ring[3]+along*start])
                poly = sh.Polygon(corners)
                parts.append(dict(f, corners=corners, poly=poly, doors=len(address.query(poly.buffer(.8), predicate='contains'))))
            start = max(start, hi)
        count['passages'] += len(parts) > 1
        return parts
    good = [part for f in good for part in passages(f)]
    tree = sh.STRtree([f['poly'] for f in good])
    out, replaced, gains = [], {}, []
    outlines = {b['id']: sh.Polygon(b['points']).buffer(0) for b in extra}
    for b in extra:
        o = outlines[b['id']]
        if b['id'] in skip or o.geom_type != 'Polygon':
            continue
        mine = [int(i) for i in tree.query(o) if good[i]['poly'].intersection(o).area > .45*good[i]['poly'].area]
        if not mine:
            continue
        shapes = [good[i]['poly'] for i in mine]
        area = cells_of(sh.union_all([o, *shapes]))
        before = surface_error(area, [o], [whole_model(o)])
        after = surface_error(area, shapes, [good[i]['kind'] for i in mine])
        # Keep every address: a section set that loses some is incomplete.
        doors = len({tuple(p) for p in points[sh.contains_xy(o.buffer(.6), *points.T)]})
        covered = sum(good[i]['doors'] for i in mine)
        if covered < doors*.8 or after > before*(.85 if len(mine) > 1 else .7) or before-after < .08:
            used.update(mine)
            count['kept'] += 1
            continue
        replaced[b['id']] = mine
        used.update(mine)
        gains.append((o.area, before, after))
        count['divided'] += 1
    solids = [p for p in fixed if not p.is_empty]+[outlines[b['id']] for b in extra
                                                  if b['id'] not in replaced and b['id'] not in skip]
    solid_tree = sh.STRtree(solids)
    placed = []

    def place(i):
        poly = good[i]['poly']
        near = [solids[j] for j in solid_tree.query(poly)]+[p for p in placed if p.intersects(poly)]
        near += [ways.geometries[j] for j in ways.query(poly)]
        poly = apart(poly, near)
        if poly is None or poly.area < 25:
            count['clash'] += 1
            return None
        placed.append(poly)
        return poly

    def block(key, i, poly):
        corners = np.round(np.array(poly.exterior.coords)[:4], 2)
        h = roof(sh.Polygon(corners)) or [round(good[i]['kind'][1], 2), round(good[i]['kind'][1]+good[i]['kind'][2], 2)]
        heights[key] = h
        return dict(id=key, name='', height=h[0], points=corners.tolist())

    def name(poly):
        # Stable when other sections come and go.
        c = poly.centroid
        return FIRST+(round(c.x*2)+3200)*5000+round(c.y*2)+2500
    by_id = {b['id']: k for k, b in enumerate(extra)}
    taken, links = set(), []
    for key, mine in replaced.items():
        first_one = True
        for i in sorted(mine, key=lambda i: -good[i]['poly'].area):
            if i in taken:
                continue
            taken.add(i)
            poly = place(i)
            if poly is None:
                continue
            if first_one:
                extra[by_id[key]] = block(key, i, poly)
                first_one = False
            else:
                out.append(block(name(poly), i, poly))
        # Nothing could be placed, so the original outline stays.
        if first_one:
            count['divided'] -= 1
            placed.append(outlines[key])
            continue
        # Low links and garages that stood between the taller roofs.
        rest = cells_of(outlines[key].difference(sh.union_all([p.buffer(.35) for p in placed if p.intersects(outlines[key])])))
        if rest.is_empty:
            continue
        l, t, r, b = map(int, rest.bounds)
        yy, xx = np.mgrid[t:b+1, l:r+1]
        low = sh.contains_xy(rest, xx+.5, yy+.5) & solid[t:b+1, l:r+1] & (height[t:b+1, l:r+1] < 4.3)
        tag, n = label(low)
        for k in range(1, n+1):
            sel = tag == k
            if sel.sum() < 9:
                continue
            cells = np.column_stack((xx[sel]+.5, yy[sel]+.5))
            got = fit(cells, np.column_stack((xx.ravel()+.5, yy.ravel()+.5)), sel.ravel().astype(float))
            if got is None or got[1] < .66 or min(got[0][2:4]) < 2.2 or got[0][2]*got[0][3] > 70:
                continue
            q = got[0]
            q[2:4] += .5
            links.append((to_local(rect(q)), float(np.median(height[yy[sel], xx[sel]]))))
    for i in sorted(set(range(len(good)))-used, key=lambda i: -good[i]['poly'].area):
        poly = place(i)
        if poly is not None:
            out.append(block(name(poly), i, poly))
            count['added'] += 1
    for corners, h in links:
        poly = sh.Polygon(corners)
        near = [solids[j] for j in solid_tree.query(poly)]+[p for p in placed if p.intersects(poly)]
        near += [ways.geometries[j] for j in ways.query(poly)]
        poly = apart(poly, near)
        if poly is None or poly.area < 6:
            continue
        placed.append(poly)
        corners = np.round(np.array(poly.exterior.coords)[:4], 2)
        key = name(poly)
        heights[key] = [round(h, 2), round(h, 2)]
        out.append(dict(id=key, name='', height=round(h, 2), points=corners.tolist()))
        count['links'] += 1
    out.sort(key=lambda b: b['id'])
    assert len({b['id'] for b in out}) == len(out)
    extra.extend(out)
    g = np.array(gains)
    print('Mean height error over divided outlines, reserved cells (m)', (g[:, 1:]*g[:, :1]).sum(axis=0)/g[:, 0].sum())
    print('Merged or missing houses', count, 'new outlines', len(out))
