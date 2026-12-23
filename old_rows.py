"""Rows of separate houses that one generalised OS outline covers.

The EA surface shows separate roofs inside each outline. Their extents were
read from cross-sections of the surface, to the nearest metre or so, and their
heights are measured in the same way as other buildings.
"""
import numpy as np
import shapely as sh

FIRST = 9620000000
# Two ends of each street line, then every part in metres along it and in from
# it. The point behind the wall fixes the inward direction.
ROWS = {
    # A row on the pavement by the car park, two cottages set back behind a
    # garden wall, a rear wing, a back range and a low rear extension.
    0: ((153.89, 173.97), (136.68, 201.78), (163, 190),
        [(.1, 21.3, 0, 6.9), (21.36, 28.3, 2.2, 7.6), (28.36, 33, 2.2, 7.4),
         (1, 8.4, 6.96, 25.8), (8.46, 18.3, 17.6, 23.9), (22.8, 28.6, 7.66, 16.6)]),
    # Wellington Street: a long low cottage row, a taller house, a stone
    # cottage and its rear extension, a pair and a house at the east end.
    10: ((625.8, 222.9), (662.21, 233.67), (646, 224),
         [(-10, 15.5, 0, 5.8), (15.56, 19.6, 0, 6.6), (19.66, 26.3, 0, 4.9), (19.66, 26.3, 4.96, 8.6),
          (26.36, 35, .7, 8.4), (35.06, 40.6, .7, 8.2)]),
    # Montrose Way: four staggered houses or pairs with low garages between.
    20: ((661.6, 37.09), (634.58, 81.35), (665, 39),
         [(1.6, 10.8, -1.3, 5.6), (10.86, 15.6, 4.6, 10.4), (15.66, 26.4, 2.8, 11.2),
          (26.46, 31, 2.8, 7.9), (31.06, 42.2, -3.4, 4.9), (42.26, 46.8, 1, 10.6), (46.86, 53.6, -.6, 7.8)]),
}
# Garages, wings and back ranges may have any kind of roof.
FREE = {4, 5, 6, 14, 22, 24, 26}


# Too small for the usual height test. Eaves and ridge read from a section.
READ = {14: (4.4, 5.4)}


def owns(key):
    return FIRST <= int(key) < FIRST+100


def garage(key):
    return int(key)-FIRST in (22, 24, 26)


def cottage(key):
    """The rows that predate the modern estates."""
    return FIRST <= int(key) < FIRST+20


def frame(row):
    a, b, inside, _ = ROWS[row]
    a, b = np.array(a), np.array(b)
    u = (b-a)/np.hypot(*(b-a))
    v = np.array([-u[1], u[0]])
    return a, u, v if v@(np.array(inside)-a) > 0 else -v


def point(row, along, back):
    a, u, v = frame(row)
    return a+u*along+v*back


def suits(key, kind, slope):
    """Rows have pitched roofs with a ridge along the street."""
    part = int(key)-FIRST
    if part in FREE:
        return True
    if kind == 'flat':
        return False
    return kind != 'gable' or abs(np.array(slope)@frame((part-1)//10*10)[2]) > .7*np.hypot(*slope)


def divide(extra, heights, roof):
    """Replace each outline with its parts."""
    for row, (_, _, _, parts) in ROWS.items():
        shapes = [np.array([point(row, *q) for q in ((a, c), (b, c), (b, d), (a, d))]) for a, b, c, d in parts]
        first = sh.Polygon(shapes[0]).buffer(-.8)
        old = [b for b in extra if sh.Polygon(b['points']).intersection(first).area > .7*first.area]
        if len(old) != 1:
            raise SystemExit(f'Expected one outline over old row {row}, found {len(old)}')
        extra.remove(old[0])
        heights.pop(old[0]['id'])
        others = [sh.Polygon(b['points']) for b in extra]
        for i, ring in enumerate(shapes):
            if sh.LinearRing(ring).is_ccw:
                ring = ring[::-1]
            poly = sh.Polygon(ring)
            if any(poly.intersection(p).area > .05 for p in others):
                raise SystemExit(f'Old row {row} part {i} overlaps a neighbour')
            key = FIRST+1+row+i
            h = list(READ.get(1+row+i, ())) or roof(poly)
            if not h:
                raise SystemExit(f'No roof over old row {row} part {i}')
            heights[key] = h
            extra.append(dict(id=key, name='', height=h[0], points=ring.round(2).tolist()))
        print('Old row', row, [heights[FIRST+1+row+i] for i in range(len(parts))])


def walls():
    """The Nelson Street garden wall, open at both cottage doors."""
    start, out = 21.4, []
    for door in (26.55, 30.7, None):
        end = 33 if door is None else door-.6
        out.append(dict(a=point(0, start, .2).round(2).tolist(), b=point(0, end, .2).round(2).tolist(),
                        height=1.3, hedge=False, home=FIRST+1))
        start = None if door is None else door+.6
    return out
