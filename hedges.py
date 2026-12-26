"""Find long roadside hedges in the open lidar surface.

frontages.py only looks in front of houses it can fit. Many roads also run
beside a tall hedge that belongs to a side garden, a works or a field. Here
each side of every street is sampled once a metre. A hedge is a continuous
raised strip near the back of the pavement, with lower ground behind it and
nothing in the model there yet. Species and trimming are estimates.
"""
import json
from pathlib import Path

import numpy as np
import shapely as sh

from outbuildings import first, height, load, pixel, streets, survey, town
import split_drives
import stock

OFFSETS = np.arange(0, 9.51, .5)
LOW, HIGH = .95, 3.0

# The Business Park combat course needs open sightlines (Courses.swift).
COURSE = [(686.8, 924.8), (692.2, 902.2), (698.93, 876.96), (704.5, 851.8), (709.97, 826.46),
          (697.42, 823.39), (675.4, 818.02), (651.0, 812.05), (627.7, 806.38), (604.0, 800.55)]

# Street views show a timber fence here, not a hedge.
FENCES = [((-3.2, 488.9), 14)]
# This one is a brick wall in the views. garden_walls.py draws it.
WALLS = [((-614.7, -146.4), 5)]
# Street views show parked vans on the open concrete of Station Yard here.
PARKED = [((683.7, 710.4), 5), ((15.2, -400), 8.5)]

# Hedges seen from the road that the one-metre grid does not show clearly:
# road, start, end, a point in the garden, metres behind the pavement, height.
# The views were only looked at. Positions and heights are estimates.
SEEN = [
    ('Hunt Road', (1329, 472), (1314, 455), (1335, 455), .6, 2.6),
    ('Victoria Mead', (540, 480), (554, 464), (535, 462), .9, 1.9),
    ('Sycamore Drive', (-765, 80), (-754, 104), (-745, 85), .6, 2.6),
    ('Chestnut Avenue', (-660, 68), (-682, 47), (-665, 48), .6, 2.6),
    ('Croft Close', (648, 470), (662, 477), (650, 483), .6, 2.4),
    ('Moreton Lane', (-190, 369), (-184, 344), (-178, 358), 1.1, 2.9),
    ('Onslow Drive', (946, -52), (932, -58), (938, -46), .6, 2.8),
    ('Langdale Road', (928, -56), (915, -36), (930, -40), .6, 2.8),
    ('Oxford Road', (-637, -89), (-643.5, -86), (-635, -65), .5, 1.4),
    ('Oxford Road', (-650.5, -83), (-659, -80), (-645, -62), .5, 1.4),
    ('Hampden Avenue', (73.5, 574.5), (66.5, 572.5), (70, 580), .5, 1.4),
    ('Hampden Avenue', (77.5, 575.7), (88, 578.7), (82, 583), .5, 1.4),
    ('Hampden Avenue', (176.5, 601.3), (181.5, 602.6), (177, 608), .5, 1.4),
    ('Cheshire Road', (1398, 504), (1389, 494), (1385, 512), .6, 1.6),
]
# Tall clipped hedges that the outbuilding search sets aside. The views show only
# a fence at these two, so nothing is planted there.
GONE = [(1136.35, 154.39), (233.57, -302.39)]


def rise(p):
    q = pixel(p)
    c = np.clip(q[:, 0].astype(int), 0, first.shape[1]-1)
    r = np.clip(q[:, 1].astype(int), 0, first.shape[0]-1)
    return first[r, c]


def known(planting=True):
    """Everything drawn already, which a new hedge may not touch. Garden shrubs
    may stand in one that was seen."""
    solid = [sh.Polygon(b['points']).buffer(.5) for b in town['buildings']+survey['buildings']]
    solid += [sh.Polygon(q).buffer(.5) for q in load('modelled')]
    solid += [sh.Polygon(q).buffer(.05) for q in streets['road']+streets['walk']+streets['drives']]
    solid += [sh.LineString(r['points']).buffer(r['width']/2+.45) for r in town['roads']]
    solid.append(sh.LineString(COURSE).buffer(18))
    solid += [sh.Polygon(q).buffer(.3) for q in town['lots']+town['bays']]
    solid += [sh.Point(t[0], t[1]).buffer(.7) for t in survey['trees']+town['trees']]
    for name in ('verges', 'park_hedges', 'scrub', 'woodland'):
        solid += [sh.Point(t[0], t[1]).buffer(t[3]*.6+.3) for t in load(name)]
    solid += [sh.Point(g['x'], g['z']).buffer(.35) for g in load('gardens')] if planting else []
    solid += [sh.LineString([b['a'], b['b']]).buffer(.8) for b in load('frontages')['boundaries']]
    solid += split_drives.pads(.5)
    for e in load('outbuildings'):
        p, u = np.array(e['p']), np.array(e['u'])
        n = np.array([-u[1], u[0]])
        a, b = u*(e['l']/2+.5), n*(e['w']/2+.5)
        solid.append(sh.Polygon([p-a-b, p+a-b, p+a+b, p-a+b]))
        # Leave the way to the garage doors open.
        if e['doors']:
            d, r, s = [(u, e['l'], e['w']), (-u, e['l'], e['w']), (n, e['w'], e['l']), (-n, e['w'], e['l'])][e['side']]
            t = np.array([-d[1], d[0]])*s/2
            q = p+d*r/2
            solid.append(sh.Polygon([q-t, q+t, q+t+d*14, q-t+d*14]))
    for key, h in load('homes').items():
        # Front doors keep a clear way to the street.
        a, b = np.array(h['a']), np.array(h['b'])
        length = np.linalg.norm(b-a)
        u = (b-a)/length
        n = np.array([-u[1], u[0]])
        reach = max([0]+[r for r in h['runs']])+3
        if planting and any(h['runs']):
            solid.append(sh.Polygon([a, b, b+n*reach, a+n*reach]))
        if not planting:
            # A hedge that was seen runs up to the drive or path itself.
            limits = [0, *h['splits'], length]
            for j, (lo, hi) in enumerate(zip(limits, limits[1:])):
                if h['runs'][j]:
                    side = 1 if (int(key)+j) % 2 == 0 else -1
                    door = a+u*((lo+hi)/2+(h['doors'][j] if 'doors' in h else h.get('door', side*min((hi-lo)*.263, 2.4))))
                    solid.append(sh.LineString([door, door+n*(h['runs'][j]+3)]).buffer(1.6 if h['drives'][j] else .7, cap_style='flat'))
    return sh.STRtree(solid)


def find():
    tree = known()
    walks = sh.STRtree([sh.Polygon(q) for q in streets['walk']])
    edge = sh.Polygon(town['boundary']).buffer(-2)
    site = sh.Polygon(stock.SITE).buffer(5)
    out, lines = [], []
    for road in sorted(town['roads'], key=lambda r: -sh.LineString(r['points']).length):
        if road['width'] < 4 or not road['name']:
            continue
        line = sh.LineString(road['points'])
        s = np.arange(.5, line.length, 1.0)
        if len(s) < 8:
            continue
        p = sh.get_coordinates(sh.line_interpolate_point(line, s))
        ahead = sh.get_coordinates(sh.line_interpolate_point(line, np.minimum(s+.5, line.length)))
        back = sh.get_coordinates(sh.line_interpolate_point(line, np.maximum(s-.5, 0)))
        u = (ahead-back)/np.linalg.norm(ahead-back, axis=1)[:, None]
        for side in (1, -1):
            n = np.column_stack((-u[:, 1], u[:, 0]))*side
            # Back of the pavement on this side, where there is one.
            kerb = np.full(len(s), road['width']/2+.3)
            for i in range(len(s)):
                ray = sh.LineString([p[i], p[i]+n[i]*(road['width']/2+5)])
                hits = [ray.intersection(walks.geometries[j]) for j in walks.query(ray, predicate='intersects')]
                if hits:
                    kerb[i] = max(kerb[i], max(sh.Point(p[i]).hausdorff_distance(g) for g in hits))
            start = kerb-1.5
            z = np.column_stack([rise(p+n*(start+d)[:, None]) for d in OFFSETS])
            peak = z[:, :9].argmax(axis=1)
            top = z[np.arange(len(s)), peak]
            after = np.array([z[i, min(k+3, len(OFFSETS)-1):min(k+10, len(OFFSETS))].min() for i, k in enumerate(peak)])
            good = (top > LOW) & (top < HIGH+.6) & (after < .5*top)
            at = kerb+np.maximum(OFFSETS[peak]-1.5, .55)
            # Steady the one-metre steps of the grid along the street.
            wide = np.pad(at, 3, mode='edge')
            at = np.median(np.lib.stride_tricks.sliding_window_view(wide, 7), axis=1)
            wide = np.pad(at, 3, mode='edge')
            at = np.maximum(np.lib.stride_tricks.sliding_window_view(wide, 7).mean(axis=1), kerb+.5)
            q = p+n*at[:, None]
            for i in range(len(s)):
                spot = sh.Point(q[i])
                if good[i] and (np.hypot(*q[i]) < 150 or not edge.contains(spot) or site.contains(spot)
                                or tree.query(spot.buffer(.45), predicate='intersects').size):
                    good[i] = False
            # Split into runs with steady height and position.
            i = 0
            while i < len(s):
                if not good[i]:
                    i += 1
                    continue
                j = i
                while j+1 < len(s) and good[j+1] and abs(top[j+1]-top[j]) < .9 and abs(at[j+1]-at[j]) < 1.1:
                    j += 1
                if j-i >= 5:
                    trace = sh.LineString(q[i:j+1]).simplify(.45)
                    h = float(np.clip(np.median(top[i:j+1]), 1, HIGH))
                    if not any(trace.distance(o) < 1.2 for o in lines):
                        pts = sh.get_coordinates(trace)
                        keep = [(a, b) for a, b in zip(pts, pts[1:]) if np.linalg.norm(b-a) > .8
                                and not tree.query(sh.LineString([a, b]).buffer(.35), predicate='intersects').size]
                        if keep:
                            lines.append(trace)
                        for a, b in keep:
                            if any(np.hypot(*((a+b)/2-c)) < r for c, r in PARKED+WALLS):
                                continue
                            entry = dict(a=a.round(2).tolist(), b=b.round(2).tolist(), height=round(h, 2), road=road['name'])
                            if any(np.hypot(*((a+b)/2-c)) < r for c, r in FENCES):
                                entry['fence'] = True
                            out.append(entry)
                i = j+1
    return out


def seen(out):
    from garden_walls import beside
    tree = known(False)
    there = [sh.LineString([h['a'], h['b']]) for h in out]
    for road, start, end, inside, gap, height in SEEN:
        q = beside(road, start, end, inside, gap)
        good = [not tree.query(sh.Point(c).buffer(.4), predicate='intersects').size
                and all(sh.Point(c).distance(o) > 1.2 for o in there) for c in q]
        i, kept = 0, 0
        while i < len(q):
            j = i
            while j+1 < len(q) and good[i] and good[j+1]:
                j += 1
            if good[i] and j-i >= 2:
                pts = sh.get_coordinates(sh.LineString(q[i:j+1]).simplify(.2))
                out += [dict(a=a.round(2).tolist(), b=b.round(2).tolist(), height=height, road=road) for a, b in zip(pts, pts[1:])]
                kept += j-i
            i = j+1
        print(f'{road:16} hedge {len(q):3} m seen, {kept:3} m placed')
    return out


def tall(out):
    tree = known(False)
    there = [sh.LineString([h['a'], h['b']]) for h in out]
    kept = 0
    for h in load('tall_hedges'):
        c, u = np.array(h['p']), np.array(h['u'])
        if any(np.hypot(*(c-g)) < 1 for g in GONE):
            continue
        a, b = c-u*(h['l']/2-.4), c+u*(h['l']/2-.4)
        line = sh.LineString([a, b])
        # One that meets a wall, a road or a hedge already there is shortened.
        s = np.arange(0, line.length+.01, .5)
        q = [line.interpolate(x) for x in s]
        good = [not tree.query(p.buffer(.4), predicate='intersects').size and all(p.distance(o) > 1.2 for o in there) for p in q]
        i, best = 0, (0, 0)
        while i < len(q):
            j = i
            while j+1 < len(q) and good[i] and good[j+1]:
                j += 1
            if good[i] and j-i > best[1]-best[0]:
                best = i, j
            i = j+1
        if s[best[1]]-s[best[0]] < 2.5:
            continue
        a, b = (np.array(q[k].coords[0]) for k in best)
        out.append(dict(a=a.round(2).tolist(), b=b.round(2).tolist(), height=min(h['height'], 4.3), road='gardens'))
        kept += 1
    print('tall clipped hedges planted', kept)
    return out


if __name__ == '__main__':
    out = tall(seen(find()))
    length = sum(np.hypot(*np.subtract(h['a'], h['b'])) for h in out)
    print(len(out), 'roadside hedge sections', round(length), 'm')
    from collections import Counter
    c = Counter()
    for h in out:
        c[h['road']] += np.hypot(*np.subtract(h['a'], h['b']))
    print([(k, round(v)) for k, v in c.most_common(25)])
    print(np.percentile([h['height'] for h in out], [10, 50, 90]))
    Path('hedges.json').write_text(json.dumps([{k: v for k, v in h.items() if k != 'road'} for h in out], separators=(',', ':'))+'\n')
