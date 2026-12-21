"""Refine four generalised Lea Park outlines with EA one-metre roof sections.

Coordinates are local metres along the longest clockwise OS edge and out
from it. Consecutive rows that share a station meet at a party wall.
The final sign chooses the frontage facing the nearby street or footway.
"""
import numpy as np
import shapely as sh

# Along start/end, back/front offsets, estimated bays, frontage sign.
# Coincident Open UPRN points count as a single bay. Do not retain addresses.
rows = {
    476: [(0.3, 16.3, -6.1, 1.9, 3, -1), (16.3, 33.25, -9.6, -1.8, 4, -1)],
    479: [(0.55, 13.95, -3.1, 3.8, 3, 1), (13.95, 22.95, -4.8, 2.0, 2, 1),
          (24.85, 40.2, -10.1, -2.15, 4, -1), (40.2, 49.45, -8.45, -0.3, 2, -1),
          (51.82, 69.5, -12.8, -2.55, 4, -1)],
    481: [(0.35, 9.95, -12.8, -2.65, 2, 1), (9.95, 19.95, -8.0, 2.25, 2, 1),
          (22.2, 37.2, -8.45, -0.8, 3, 1), (37.2, 51.05, -7.6, 0.0, 4, 1)],
    487: [(2.1, 19.3, -9.4, -1.75, 4, 1), (19.3, 36.35, -7.6, 0.0, 4, 1)],
}


def sections():
    for parent, pieces in rows.items():
        for i, piece in enumerate(pieces):
            key = 9000000000+parent if not i else 9100000000+10*parent+i
            yield parent, key, piece


def rebuild(extra, heights, roof):
    basis = {}
    for parent, key, (start, end, back, front, _, _) in sections():
        if parent not in basis:
            old = extra[parent]
            assert old['id'] == key
            points = np.array(old['points'])
            sides = np.roll(points, -1, axis=0)-points
            i = np.linalg.norm(sides, axis=1).argmax()
            u = sides[i]/np.linalg.norm(sides[i])
            basis[parent] = points[i], u, u[::-1]*[-1, 1]
        a, u, n = basis[parent]
        corners = np.round([a+x*u+z*n for x, z in
                            [(start, front), (end, front), (end, back), (start, back)]], 5)
        h = roof(sh.Polygon(corners))
        assert h and h[0] > 4 and 6 < h[1] < 9, (key, h)
        heights[key] = h
        block = dict(id=key, name='', height=h[0], points=corners.tolist())
        if key == 9000000000+parent:
            extra[parent] = block
        else:
            extra.append(block)


def frontages(buildings, roads, plans):
    """Fit the rows to their chosen street or pedestrian access side."""
    blocks = {b['id']: b for b in buildings}
    walls = sh.STRtree([sh.Polygon(b['points']).buffer(0) for b in buildings])
    lines = [sh.LineString(r['points']) for r in roads]
    network = sh.STRtree(lines)
    for _, key, (_, _, _, _, count, side) in sections():
        corners = np.array(blocks[key]['points'])
        a, b = corners[:2] if side > 0 else corners[2:]
        span = np.linalg.norm(b-a)
        u = (b-a)/span
        n = u[::-1]*[-1, 1]
        pitch = span/count
        runs = []
        for j in range(count):
            sign = 1 if (key+j)%2 == 0 else -1
            door = a+u*pitch*(j+.5+sign*.263)
            ray = sh.LineString([door, door+n*19])
            options = []
            for i in network.query(ray, predicate='intersects'):
                end = lines[i].intersection(ray).distance(sh.Point(door))-roads[i]['width']/2
                if 1.8 < end < 16:
                    strip = sh.LineString([door+n*.015, door+n*end]).buffer(.52, cap_style='flat')
                    if not len(walls.query(strip, predicate='intersects')):
                        options.append(end)
            runs.append(round(min(options), 2) if options else 0)
        plans[key] = dict(a=a.tolist(), b=b.tolist(), splits=np.round(np.arange(1,count)*pitch,3).tolist(),
                          runs=runs, drives=[False]*count, style='lea', marston=True)
