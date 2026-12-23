"""Fit the joined hipped roofs of the office on St Andrews Court.

The outline has a main block with a short wing at each end. The roof is the
higher of three hipped blocks. The eaves, pitch and ridge positions are fitted
to the Environment Agency surface.
"""
import itertools
import mapbox_earcut as ear
import numpy as np
import shapely as sh
from scipy.optimize import least_squares

ID = 1273590942


def frame(points):
    """Metres along the street gable, and in from it."""
    pts = np.array(points)
    a, b = pts[0], pts[1]
    u = (b-a)/np.hypot(*(b-a))
    return a, np.array([u, [u[1], -u[0]]])


def blocks(local):
    x, d = local.T
    wide, deep = x[1], (d[2]+d[3])/2
    inner = (x[5]+x[6])/2
    return [(inner, wide, 0, deep), (0, wide, 0, (d[6]+d[7])/2), (min(x[3], x[4]), wide, (d[4]+d[5])/2, deep)]


def planes(box, side, end):
    l, r, a, b = box
    return np.array([[side, 0, -side*l], [-side, 0, side*r], [0, end, -end*a], [0, -end, end*b]])


def rise(xy, sets):
    q = np.column_stack((xy, np.ones(len(xy))))
    return np.maximum.reduce([np.einsum('ij,kj->ik', q, s).min(axis=1) for s in sets]).clip(0)


def roof(points, data):
    origin, axes = frame(points)
    local = (np.array(points)-origin)@axes.T
    boxes = blocks(local)
    xy, z, train = data
    xy = (xy-origin)@axes.T

    def build(p):
        return [planes(b, p[1], p[2]) for b in boxes]
    fit = least_squares(lambda p: p[0]+rise(xy[train], build(p))-z[train], [6.4, .5, .5], loss='soft_l1', f_scale=.3)
    base, sets = fit.x[0], build(fit.x)
    held = abs(base+rise(xy[~train], sets)-z[~train])
    print('St Andrews Court eaves %.2f pitch %.2f %.2f, median error on held-back points %.2f m' % (*fit.x, np.median(held)))
    contour = sh.Polygon(local)
    vertices, faces, edges = {}, [], []
    # Cut the outline wherever a different slope is the highest.
    span = sh.box(*(np.array(contour.bounds)+[-1, -1, 1, 1]))
    flat = [(i, k) for i in range(len(sets)) for k in range(4)]
    for i, k in flat:
        mine = sets[i][k]
        others = [j for j in range(len(sets)) if j != i]
        for lower in itertools.product(range(4), repeat=len(others)):
            # Blocks share some slopes. The first block keeps those.
            if any(j < i and np.allclose(sets[j][m], mine) for j, m in zip(others, lower)):
                continue
            limits = [sets[i][m]-mine for m in range(4) if m != k]
            for j, m in zip(others, lower):
                limits += [sets[j][o]-sets[j][m] for o in range(4) if o != m]+[mine-sets[j][m]]
            cell = np.array(span.exterior.coords)[:-1]
            for g in limits:
                cell = half(cell, g)
                if len(cell) < 3:
                    break
            if len(cell) < 3 or sh.Polygon(cell).area < 1e-4:
                continue
            for part in sh.get_parts(contour.intersection(sh.Polygon(cell))):
                if part.geom_type != 'Polygon' or part.area < 1e-4:
                    continue
                ring = np.array(sh.geometry.polygon.orient(part).exterior.coords)[:-1]
                ids = []
                for p in ring:
                    high = max(0, float(np.r_[p, 1]@mine))
                    key = tuple(round(float(n), 5) for n in (*(origin+p@axes), high))
                    ids.append(vertices.setdefault(key, len(vertices)))
                tris = ear.triangulate_float64(ring.copy(), np.array([len(ring)], np.uint32))
                faces += [ids[t] for t in tris]
                for e, j in enumerate(ids):
                    if ids[e-1] != j and contour.boundary.distance(sh.Point((ring[e-1]+ring[e])/2)) < 1e-6:
                        edges += [ids[e-1], j]
    return dict(kind='court', base=round(float(base), 3), vertices=list(vertices), faces=faces, edges=edges)


def half(cell, g):
    out = []
    for p, q in zip(np.roll(cell, 1, axis=0), cell):
        s, t = np.r_[p, 1]@g, np.r_[q, 1]@g
        if (s > 1e-9 and t < -1e-9) or (s < -1e-9 and t > 1e-9):
            out.append(p+(q-p)*s/(s-t))
        if t >= -1e-9:
            out.append(q)
    return np.array(out)
