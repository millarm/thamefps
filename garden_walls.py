"""Trace the garden walls that back onto the main roads.

Each stretch below was seen in street views, which gave its material and a
rough height. The views were only looked at. Nothing was measured from them.
The line comes from the first-return lidar. A wall is thinner than the
one-metre grid, so it shows as a faint ridge that is lower than the wall. The
finder follows the best ridge along the road, allowing it to move sideways a
little at each metre. It stops where the ridge fades or meets a building, a
hedge or a road. Heights are estimates.
"""
import json
from pathlib import Path

import numpy as np
import shapely as sh
from shapely.ops import linemerge

from hedges import load, rise, streets, survey, town

# Road, where the stretch starts and ends beside it, a point on the garden
# side, nearest and furthest distance from the road line, material, height.
STRETCHES = [
    ('Tythrop Way', (1316, 45), (1140, -207), (1150, 0), 5, 20, 'brick', 1.95),
    ('Tythrop Way', (1012, -294), (700, -424), (800, -200), 5, 20, 'brick', 1.9),
    ('Tythrop Way', (640, -447), (430, -560), (500, -400), 5, 20, 'brick', 1.8),
    ('Howland Road', (1290, 995), (1376, 882), (1250, 850), 8, 24, 'brick', 1.8),
    ('Howland Road', (1466, 545), (1463, 443), (1400, 490), 5, 20, 'brick', 1.8),
    ('Cromwell Avenue', (500, -259), (660, -115), (620, -210), 3.5, 14, 'brick', 1.8),
    ('Cromwell Avenue', (745, -92), (838, -140), (790, -60), 3.5, 14, 'brick', 1.9),
    ('Cromwell Avenue', (836, -135), (860, -215), (900, -160), 3.5, 14, 'brick', 1.9),
    ('Kingsey Road', (756, 248), (816, 228), (790, 260), 7, 16, 'fence', 1.8),
]
# Seen from the road too, but too thin for the grid to show, or hidden in it by
# the plants on top. These stand at the back of the pavement, or this far
# behind the road where there is none. The position is an estimate.
SEEN = [
    ('Kingsey Road', (1140, 118), (1236, 86), (1180, 90), .25, 'fence', 1.8),
    ('Towersey Drive', (1233, 320), (1227, 349), (1240, 335), .25, 'fence', 1.75),
    ('Cedar Crescent', (-752, 189), (-742, 171), (-735, 185), .25, 'fence', 1.7),
    ("Van Dieman's Road", (252, 572), (240, 592), (225, 565), 2.2, 'fence', 1.7),
    ('Wellington Street', (612, 222), (642, 233), (622, 250), .25, 'fence', 1.8),
    ('Southern Road', (9, 304), (42, 339), (40, 310), .1, 'stone', 1.0),
    ('Priest End', (-489, -193), (-378, -279), (-425, -215), .3, 'stone', 1.35),
    ('Garden City', (1008, 823), (1062, 855), (1025, 855), .5, 'steel', .72),
    ('Wellington Street', (228, 33), (237.4, 42.7), (250, 35), .1, 'stone', 1.2),
    ('Wellington Street', (240.2, 45.6), (246, 52), (255, 45), .1, 'stone', 1.2),
    ('Youens Drive', (509, 745.5), (521, 748.5), (520, 735), 1.8, 'rail', .5),
    ('Jane Morbey Road', (425, 833), (437, 834.5), (431, 825), .2, 'fence', 2.0),
    ('Ludsden Grove', (454.4, 96.7), (456.5, 92.9), (445, 85), .2, 'brick', .7),
    ('Ludsden Grove', (457.2, 91.6), (461.7, 83.6), (445, 85), .2, 'brick', .7),
    ('Ludsden Grove', (466, 73), (472, 61), (458, 62), .2, 'brick', .6),
    ('Yeates Close', (84, -410), (92, -408), (88, -422), .2, 'brick', 1.4),
    ('Yeates Close', (83, -410), (95, -408), (88, -400), .2, 'brick', 1.2),
    ('Pearce Way', (1258, 912), (1246, 899), (1262, 895), .2, 'brick', 2.2),
    ('Wellington Street', (598, 218), (614, 214), (607, 203), .2, 'brick', 2.1),
    ('Hazelrig Drive', (650, 184), (653, 173), (640, 178), .2, 'brick', 2.0),
    ('Rooks Lane', (48, 201), (38, 221), (36, 203), .2, 'brick', .6),
    ('Wentworth Road', (589, 185), (589, 176), (602, 181), .2, 'brick', .55),
    ('Moreton Lane', (-190, 369), (-184, 344), (-178, 358), .2, 'brick', 1.2),
    ('Croft Road', (786, 327), (772, 353), (795, 345), .2, 'brick', 1.9),
    ('Aylesbury Road', (17.4, -392.6), (13, -406.9), (25, -402), .2, 'brick', 1.9),
    ('Southern Road', (-44, 258), (-36, 265), (-38, 250), .2, 'stone', 1.0),
    ('Weavers Branch', (-852.3, -141.5), (-843, -150), (-855, -165), .3, 'rail', .5),
    ('', (-858.7, -145), (-866.5, -172), (-850, -165), .6, 'rail', .5),
    ('', (-843.2, -156), (-847, -172), (-855, -165), .6, 'rail', .5),
]
# Seen beside a road that the map leaves unnamed. The lidar shows the ridge,
# with ivy on its northern half, and the points follow it by eye.
LINES = [
    ('Pearce Way corner', [(1295.8, 951.6), (1300.6, 954.2), (1307.5, 960.6)], 'brick', 1.9),
    ('Cheshire Road', [(1250.7, 653.9), (1250.7, 659.8)], 'brick', 1.9),
    ('Kingsey Road corner', [(1291, 75.7), (1304, 75.5), (1314.5, 76.2), (1320.2, 76.5), (1322, 79.4), (1326, 81.3), (1330, 82.6), (1334, 84)], 'brick', 1.9),
    ('Nelson Street', [(142.3, 194.7), (141.3, 196.5)], 'brick', 1.6),
    ('Nelson Street', [(140.2, 198.4), (139.2, 200.2)], 'brick', 1.6),
    ('Nelson Street corner', [(60.6, 339), (57.6, 344.5)], 'brick', 1.7),
    ('Roman Way', [(-947.9, -64.4), (-948.6, -76.5)], 'brick', 1.9),
    ('Cheshire Road', [(1408.8, 516), (1402.9, 514.2), (1399, 511.7)], 'brick', 1.9),
    ('Oswy Close', [(-1082.6, -250.6), (-1084.2, -254), (-1085.7, -257.5), (-1086.8, -260), (-1088.6, -261.6)], 'brick', 2.0),
    ('Queens Close', [(78.3, -663.3), (78.3, -643.2)], 'fence', 1.8),
    ('Roundhead Drive', [(196.3, -683.7), (197.13, -671.8)], 'fence', 1.8),
    ('Cuttle Brook Gardens', [(-616.4, -150.5), (-613.15, -143.35)], 'brick', 1.7),
    ('Priest End', [(-350.4, -309.1), (-353.0, -301.8)], 'stone', 1.2),
    ('Horton Avenue', [(797.85, 569.4), (801.3, 571.2)], 'brick', .9),
    ('Horton Avenue', [(803.2, 572.2), (812.1, 576.9)], 'brick', .9),
    ('Roman Way corner', [(-1117.5, -203.6), (-1116.6, -195.8)], 'brick', 2.0),
    ('Glenham Road corner', [(1219.8, 10.5), (1224.6, 12.2)], 'brick', 1.8),
    ('Pearce Way corner', [(1289.2, 939.9), (1288.8, 945.7)], 'brick', 1.0),
    ('Coombe Hill Crescent', [(-372.8, 419), (-388.5, 429)], 'fence', 1.75),
    ('B4012 side wall', [(1419.4, 262.9), (1424.7, 276), (1429.9, 290), (1432.6, 297.5)], 'brick', 1.9),
    ('Kingsey Road', [(1114.5, 121), (1126, 117.2), (1138.2, 113.2)], 'fence', 1.8),
    ('Kingsey Road', [(1231.2, 93.8), (1218.2, 97.5), (1211.2, 100.4), (1203.7, 104.1), (1196, 108)], 'fence', 1.7),
    ('B4012 corner', [(1438.6, 372), (1449.6, 374.4), (1451.4, 384), (1451.4, 404), (1453.4, 420), (1454.6, 430), (1454.3, 444.2)], 'brick', 2.0),
]
# Seen as one unbroken wall. Where the ridge fades, the wall runs on between
# the measured parts at an estimated position.
WHOLE = ('Tythrop Way', 'Cromwell Avenue')
STEP = .25


def obstacles(hedges=True):
    """What a wall may not cross. Shrubs may stand beside one."""
    solid = [sh.Polygon(b['points']).buffer(.05) for b in town['buildings']+survey['buildings']]
    solid += [sh.Polygon(q).buffer(.05) for q in load('modelled')]
    solid += [sh.LineString([b['a'], b['b']]).buffer(.45) for b in (load('hedges') if hedges else [])+load('frontages')['boundaries']]
    solid += [sh.Point(t[0], t[1]).buffer(.35) for t in survey['trees']+town['trees']]
    for e in load('outbuildings'):
        p, u = np.array(e['p']), np.array(e['u'])
        n = np.array([-u[1], u[0]])
        a, b = u*(e['l']/2+.1), n*(e['w']/2+.1)
        solid.append(sh.Polygon([p-a-b, p+a-b, p+a+b, p-a+b]))
    # One that stands at the back of the pavement still leaves roads and drives open.
    open_ = [sh.LineString(r['points']).buffer(r['width']/2+.3) for r in town['roads'] if len(r['points']) > 1]
    open_ += [sh.Polygon(q).buffer(.15) for q in streets['road']+streets['drives']]
    return sh.STRtree(solid+(paving() if hedges else open_))


def paving():
    out = [sh.LineString(r['points']).buffer(r['width']/2+.3) for r in town['roads']]
    return out+[sh.Polygon(q).buffer(.15) for q in streets['road']+streets['walk']+streets['drives']]


PAVED = sh.STRtree(paving())
GROUND = sh.STRtree([sh.Polygon(q) for q in streets['road']+streets['walk']])


def trace(name, start, end, inside, near, far):
    """Positions of the ridge once a metre, and how clearly it stands out."""
    line = linemerge([sh.LineString(r['points']) for r in town['roads'] if r['name'] == name and len(r['points']) > 1])
    parts = getattr(line, 'geoms', [line])
    line = min(parts, key=lambda l: l.distance(sh.Point(start))+l.distance(sh.Point(end)))
    s0, s1 = line.project(sh.Point(start)), line.project(sh.Point(end))
    s = np.arange(s0, s1, 1.0 if s1 > s0 else -1.0)
    p = sh.get_coordinates(sh.line_interpolate_point(line, s))
    ahead = sh.get_coordinates(sh.line_interpolate_point(line, np.clip(s+4, 0, line.length)))
    back = sh.get_coordinates(sh.line_interpolate_point(line, np.clip(s-4, 0, line.length)))
    u = (ahead-back)/np.linalg.norm(ahead-back, axis=1)[:, None]
    n = np.column_stack((-u[:, 1], u[:, 0]))
    n *= np.sign(((np.array(inside)-p)*n).sum(axis=1))[:, None]
    d = np.arange(near, far+.01, STEP)
    z = np.column_stack([np.clip(rise(p+n*k), 0, 2.4) for k in np.arange(near-2, far+2.01, STEP)])
    w = round(2/STEP)
    middle = z[:, w:-w]
    ridge = middle-np.maximum(z[:, :-2*w], z[:, 2*w:])
    # A wall runs on, so average along the road before looking for the path.
    box = np.ones(5)/5
    ridge = np.apply_along_axis(lambda c: np.convolve(np.pad(c, 2, mode='edge'), box, 'valid'), 0, ridge)
    ridge = np.clip(ridge, -.2, 1.0)
    # The line runs behind the pavement, whatever stood on it that day.
    spots = p[:, None]+n[:, None]*d[None, :, None]
    ridge[np.isin(np.arange(ridge.size), PAVED.query(sh.points(spots.reshape(-1, 2)), predicate='intersects')[0]).reshape(ridge.shape)] = -.6
    cost = np.zeros_like(ridge)
    prior = np.zeros(ridge.shape, int)
    cost[0] = ridge[0]
    moves = np.arange(-2, 3)
    for i in range(1, len(s)):
        options = np.stack([np.pad(cost[i-1], 2, constant_values=-1e9)[2+m:len(d)+2+m]-.12*abs(m) for m in moves])
        prior[i] = options.argmax(axis=0)
        cost[i] = options.max(axis=0)+ridge[i]
    k = int(cost[-1].argmax())
    path = [k]
    for i in range(len(s)-1, 0, -1):
        k = k+moves[prior[i][k]]
        path.append(k)
    path = np.array(path[::-1])
    clear = ridge[np.arange(len(s)), path]
    at = d[path]
    smooth = np.convolve(np.pad(at, 4, mode='edge'), np.ones(9)/9, 'valid')
    return p, n, smooth, clear


def beside(name, start, end, inside, gap):
    """A line behind the pavement or verge, a metre between points."""
    line = linemerge([sh.LineString(r['points']) for r in town['roads'] if r['name'] == name and len(r['points']) > 1])
    line = min(getattr(line, 'geoms', [line]), key=lambda l: l.distance(sh.Point(start))+l.distance(sh.Point(end)))
    s0, s1 = sorted((line.project(sh.Point(start)), line.project(sh.Point(end))))
    s = np.arange(s0, s1, 1.0)
    p = sh.get_coordinates(sh.line_interpolate_point(line, s))
    ahead = sh.get_coordinates(sh.line_interpolate_point(line, np.clip(s+4, 0, line.length)))
    back = sh.get_coordinates(sh.line_interpolate_point(line, np.clip(s-4, 0, line.length)))
    u = (ahead-back)/np.linalg.norm(ahead-back, axis=1)[:, None]
    n = np.column_stack((-u[:, 1], u[:, 0]))
    n *= np.sign(((np.array(inside)-p)*n).sum(axis=1))[:, None]
    # The furthest paved point within reach is the back of the pavement.
    d = np.arange(0, 8, .05)
    spots = sh.points((p[:, None]+n[:, None]*d[None, :, None]).reshape(-1, 2))
    paved = np.zeros(len(spots), bool)
    paved[GROUND.query(spots, predicate='intersects')[0]] = True
    paved = paved.reshape(len(s), -1)
    edge = np.array([d[np.cumprod(row).astype(bool)].max() if row[0] else np.nan for row in paved])
    # A footpath has no kerb, so its mapped width gives the edge.
    half = next(r['width'] for r in town['roads'] if r['name'] == name and len(r['points']) > 1 and line.distance(sh.LineString(r['points'])) < .01)/2
    edge = np.where(np.isnan(edge), half if np.isnan(edge).all() else np.nanmedian(edge), edge)
    edge = np.median(np.lib.stride_tricks.sliding_window_view(np.pad(edge, 5, mode='edge'), 11), axis=1)
    edge = np.convolve(np.pad(edge, 4, mode='edge'), np.ones(9)/9, 'valid')
    return p+n*(edge+gap+.1)[:, None]


def find():
    tree = obstacles()
    out = []
    bare = obstacles(False)
    for name, start, end, inside, gap, kind, height in SEEN:
        q = beside(name, start, end, inside, gap)
        good = [not bare.query(sh.Point(c).buffer(.12), predicate='intersects').size for c in q]
        i, kept = 0, 0
        while i < len(q):
            j = i
            while j+1 < len(q) and good[i] and good[j+1]:
                j += 1
            if good[i] and j-i >= 3:
                pts = sh.get_coordinates(sh.LineString(q[i:j+1]).simplify(.12))
                out += [dict(a=a.round(2).tolist(), b=b.round(2).tolist(), height=height, kind=kind) for a, b in zip(pts, pts[1:])]
                kept += j-i
            i = j+1
        print(f'{name:16} {kind:6} {len(q):4} m seen, {kept:4} m placed')
    for name, points, kind, height in LINES:
        kept = 0
        for a, b in zip(points, points[1:]):
            line = sh.LineString([a, b])
            assert not bare.query(line.buffer(.12), predicate='intersects').size, f'{name} {a} is not clear'
            out.append(dict(a=list(a), b=list(b), height=height, kind=kind))
            kept += line.length
        print(f'{name:16} {kind:6} {kept:4.0f} m placed')
    for name, start, end, inside, near, far, kind, height in STRETCHES:
        p, n, off, clear = trace(name, start, end, inside, near, far)
        q = p+n*off[:, None]
        # Seen as one wall, so short fades are bridged and long ones are not.
        wide = np.convolve(np.pad(clear, 7, mode='edge'), np.ones(15)/15, 'valid')
        good = wide > .16
        for i in range(len(q)):
            if good[i] and tree.query(sh.Point(q[i]).buffer(.3), predicate='intersects').size:
                good[i] = False
        measured = int(good.sum())
        if name in WHOLE and good.any():
            known = np.flatnonzero(good)
            at = np.arange(len(q))
            span = (at > known[0]) & (at < known[-1]) & ~good
            q[span] = (p+n*np.interp(at, known, off[known])[:, None])[span]
            for i in np.flatnonzero(span):
                good[i] = not tree.query(sh.Point(q[i]).buffer(.3), predicate='intersects').size
        i, kept = 0, 0
        while i < len(q):
            j = i
            while j+1 < len(q) and good[i] and good[j+1]:
                j += 1
            if good[i] and j-i >= 6:
                pts = sh.get_coordinates(sh.LineString(q[i:j+1]).simplify(.3))
                for a, b in zip(pts, pts[1:]):
                    out.append(dict(a=a.round(2).tolist(), b=b.round(2).tolist(), height=height, kind=kind))
                kept += j-i
            i = j+1
        print(f'{name:16} {kind:6} {len(q):4} m seen, {measured:4} m traced, {kept:4} m drawn, ridge {np.median(clear):.2f}')
    return out


if __name__ == '__main__':
    out = find()
    print(len(out), 'sections', round(sum(np.hypot(*np.subtract(w['a'], w['b'])) for w in out)), 'm')
    Path('garden_walls.json').write_text('[\n'+',\n'.join(json.dumps(w) for w in out)+'\n]\n')
