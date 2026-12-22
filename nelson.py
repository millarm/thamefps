"""The old cottages on the east side of Nelson Street, by the car park.

One generalised OS outline covers the whole group and its yard. The EA surface
shows six parts: a row on the pavement, two cottages set back behind a garden
wall, a rear wing, a back range and a low rear extension. Their extents were
read from cross-sections of the surface, to the nearest metre or so, and their
heights are measured in the same way as other buildings.
"""
import numpy as np
import shapely as sh

FIRST = 9620000000
# The street line, from the north end.
A, B = np.array([153.89, 173.97]), np.array([136.68, 201.78])
U = (B-A)/np.hypot(*(B-A))
V = np.array([-U[1], U[0]])*(-1 if np.array([-U[1], U[0]])@(np.array([163., 190.])-A) < 0 else 1)
# Metres along the street and in from it.
PARTS = [(.1, 21.3, 0, 6.9), (21.36, 28.3, 2.2, 7.6), (28.36, 33, 2.2, 7.4),
         (1, 8.4, 6.96, 25.8), (8.46, 18.3, 17.6, 23.9), (22.8, 28.6, 7.66, 16.6)]


def owns(key):
    return FIRST <= int(key) < FIRST+100


def point(along, back):
    return A+U*along+V*back


def divide(extra, heights, roof):
    """Replace the single outline with its parts."""
    whole = sh.Polygon([point(*q) for q in ((2, 1), (20, 1), (20, 6), (2, 6))])
    old = [b for b in extra if sh.Polygon(b['points']).intersection(whole).area > .8*whole.area]
    if len(old) != 1:
        raise SystemExit('Expected one outline over the Nelson Street cottages')
    extra.remove(old[0])
    heights.pop(old[0]['id'])
    for i, (a, b, c, d) in enumerate(PARTS):
        ring = np.array([point(a, c), point(b, c), point(b, d), point(a, d)])
        if sh.LinearRing(ring).is_ccw:
            ring = ring[::-1]
        key = FIRST+1+i
        h = roof(sh.Polygon(ring))
        if not h:
            raise SystemExit(f'No roof over Nelson Street part {i}')
        heights[key] = h
        extra.append(dict(id=key, name='', height=h[0], points=ring.round(2).tolist()))
    print('Nelson Street cottages', [heights[FIRST+1+i] for i in range(len(PARTS))])


def walls():
    """The garden wall in front of the set-back pair, open at both doors."""
    start, out = 21.4, []
    for door in (26.55, 30.7, None):
        end = 33 if door is None else door-.6
        out.append(dict(a=point(start, .2).round(2).tolist(), b=point(end, .2).round(2).tolist(),
                        height=1.3, hedge=False, home=FIRST+1))
        start = None if door is None else door+.6
    return out
