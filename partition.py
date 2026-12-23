"""Split outlines that cover separate two-storey and low parts.

OS OpenMap Local merges houses, garages and extensions into one shape. Here an
outline is cut parallel to its own walls wherever separate roofs describe the
EA surface clearly better than one. One cell in five takes no part in choosing
the cuts, and a split is kept only if it also improves those cells.
"""
import numpy as np
import shapely as sh

LIMIT = 2.0


def axes(poly):
    """Corner and unit axes along the walls, longest direction first."""
    ring = np.array(poly.exterior.coords)
    step = np.diff(ring, axis=0)
    size = np.hypot(*step.T)
    angle = np.arctan2(step[:, 1], step[:, 0])
    turn = np.angle((size*np.exp(4j*angle)).sum())/4
    u = np.array([np.cos(turn), np.sin(turn)])
    v = np.array([-u[1], u[0]])
    if np.ptp(np.einsum('ij,j->i', ring, u)) < np.ptp(np.einsum('ij,j->i', ring, v)):
        u, v = v, -u
    return u, v


def leaf(x, y, z, box):
    """Robust cost of the best simple roof over some cells."""
    best = np.minimum(abs(z-np.median(z)), LIMIT).sum(), 'flat'
    if len(z) < 12:
        return best
    for name, c, a, b in (('gable', y, box[2], box[3]), ('cross', x, box[0], box[1])):
        t = 1-abs(c-(a+b)/2)/((b-a)/2)
        w = np.ones(len(z))
        for _ in range(4):
            mt, mz = (w*t).sum()/w.sum(), (w*z).sum()/w.sum()
            rise = np.clip((w*(t-mt)*(z-mz)).sum()/((w*(t-mt)**2).sum()+1e-6), 0, (b-a)*.55)
            r = abs(z-mz-rise*(t-mt))
            w = .3/np.maximum(r, .3)
        cost = np.minimum(r, LIMIT).sum()+.6
        if cost < best[0]:
            best = cost, name
    return best


def split(x, y, z, box, price, depth=0):
    """Best recursive cuts. Each extra part has to earn its price."""
    cost, kind = leaf(x, y, z, box)
    best = cost, [(box, kind)]
    if depth > 5 or cost < price:
        return best
    options = []
    for axis, c in ((0, x), (2, y)):
        for cut in np.arange(box[axis]+3, box[axis+1]-2.99, .5):
            side = c < cut
            if side.sum() < 8 or (~side).sum() < 8:
                continue
            one, two = list(box), list(box)
            one[axis+1] = two[axis] = cut
            total = leaf(x[side], y[side], z[side], one)[0]+leaf(x[~side], y[~side], z[~side], two)[0]
            options.append((total, axis, cut))
    # Look one level further for the few most promising cuts.
    for _, axis, cut in sorted(options)[:3 if depth < 2 else 1]:
        side = (x if axis == 0 else y) < cut
        one, two = list(box), list(box)
        one[axis+1] = two[axis] = cut
        a = split(x[side], y[side], z[side], one, price, depth+1)
        b = split(x[~side], y[~side], z[~side], two, price, depth+1)
        if a[0]+b[0]+price < best[0]:
            best = a[0]+b[0]+price, a[1]+b[1]
    return best


def parts(poly, xy, z, train, price=16):
    """Boxes in the outline's own axes with a median height for each."""
    u, v = axes(poly)
    frame = np.array([u, v])
    local = np.einsum('ij,kj->ik', xy, frame)
    ring = np.einsum('ij,kj->ik', np.array(poly.exterior.coords), frame)
    box = [ring[:, 0].min(), ring[:, 0].max(), ring[:, 1].min(), ring[:, 1].max()]
    z = np.clip(z, 0, 14).astype(float)
    out = []
    for b, kind in split(local[train, 0], local[train, 1], z[train], box, price)[1]:
        shape = sh.Polygon(np.einsum('ij,jk->ik', np.array([(b[0], b[2]), (b[1], b[2]), (b[1], b[3]), (b[0], b[3])]), frame))
        inside = (local[:, 0] >= b[0]) & (local[:, 0] < b[1]) & (local[:, 1] >= b[2]) & (local[:, 1] < b[3])
        out.append((shape, kind, float(np.median(z[inside & train])), inside))
    return out


FIRST = 9630000000


def owns(key):
    return FIRST <= int(key) < FIRST+100000


def tidy(shape):
    """Drop slivers and leave a thin gap to the next part."""
    shape = shape.buffer(-1.05, join_style='mitre').buffer(1.02, join_style='mitre')
    pieces = [p for p in sh.get_parts(shape) if p.geom_type == 'Polygon' and p.area > 12 and not p.interiors]
    return max(pieces, key=lambda p: p.area).simplify(.1) if pieces else None


def rebuild(extra, heights, roof, sample):
    """Divide the blocks listed in merged.json, found by their centres."""
    import json
    centres = sh.points(json.load(open('merged.json')))
    made = blocks = 0
    for b in list(extra):
        poly = sh.Polygon(b['points'])
        if not sh.dwithin(poly.representative_point(), centres, .3).any():
            continue
        data = sample(poly)
        if data is None:
            continue
        out = []
        for shape, _, median, _ in parts(poly, *data):
            cut = tidy(shape.intersection(poly)) if median > 2.1 else None
            if cut is not None:
                out.append((cut, roof(cut) or [round(min(median, 9.), 2), round(min(median, 9.)+.4, 2)], median))
        if len(out) < 2:
            continue
        blocks += 1
        tall = max(q[2] for q in out) > 4.6
        extra.remove(b)
        heights.pop(b['id'])
        # Materials follow the id modulo 3 to 6. A step of 6,000 shares them.
        for i, (cut, h, median) in enumerate(out):
            made += 1
            ring = np.array(cut.exterior.coords)[:-1]
            if cut.exterior.is_ccw:
                ring = ring[::-1]
            entry = dict(id=FIRST+blocks+6000*i, name='', height=h[0], points=ring.round(2).tolist())
            if tall and median < 4:
                entry['low'] = True
            heights[entry['id']] = h
            extra.append(entry)
    print('Merged outlines divided', blocks, 'into', made, 'parts')
