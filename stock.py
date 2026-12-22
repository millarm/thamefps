"""The estate around Stock Road, built after the 2022 height survey.

The EA surface still shows the factory that stood here. OS OpenMap Local has
the new outlines, so plans and address counts are mapped. Every height, roof
and the way merged rows are divided is an estimate. The estate was viewed from
the street for its general character: three-storey hipped pairs with garages
beside the green, three-storey flats, and two-storey houses around the edge.
"""
import numpy as np
import shapely as sh

FIRST = 9600000000
# Holds the centre of every outline on the estate.
SITE = sh.Polygon([(1193, 770), (1203, 730), (1204, 690), (1212, 660), (1222, 640), (1262, 642), (1300, 652), (1335, 657),
                   (1432, 690), (1400, 770), (1383, 862), (1322, 860), (1250, 830), (1184, 808), (1184, 776)])
LOW, HOUSE, TALL, FLATS, CARE = (2.35, 3.95), (5.05, 8.15), (8.2, 10.9), (8.75, 11.9), (5.6, 9.1)


def owns(key):
    return FIRST <= int(key) < FIRST+1000


def member(poly):
    return SITE.contains(poly.centroid)


def outdated(shape, pixel, buildings):
    """Cells of a survey grid that predate the estate."""
    area = sh.union_all([sh.Polygon(b['points']) for b in buildings if owns(b['id'])]).convex_hull.buffer(2)
    ring = np.column_stack(pixel(*np.array(area.exterior.coords).T))
    area = sh.Polygon(ring)
    l, t, r, b = map(int, area.bounds)
    yy, xx = np.mgrid[t:b+1, l:r+1]
    inside = sh.contains_xy(area, xx+.5, yy+.5)
    mask = np.zeros(shape, bool)
    mask[yy[inside], xx[inside]] = True
    return mask


def outdated_cells(shape, grid):
    """The same mask for a script that opens the grids itself."""
    import json
    from national_grid import registration
    to_grid = registration(legacy=True)
    lon, lat = json.load(open('town.json'))['origin']

    def pixel(x, y):
        return ~grid*to_grid.transform(lon+x/69060, lat-y/111260)
    return outdated(shape, pixel, json.load(open('survey.json'))['buildings'])


def frame(poly):
    """Corner, long axis, short axis, length and width of a plain outline."""
    ring = np.array(poly.minimum_rotated_rectangle.exterior.coords)[:4]
    a, b = ring[1]-ring[0], ring[2]-ring[1]
    if np.linalg.norm(a) < np.linalg.norm(b):
        ring = np.roll(ring, -1, axis=0)
        a, b = ring[1]-ring[0], ring[2]-ring[1]
    return ring[0], a/np.linalg.norm(a), b/np.linalg.norm(b), np.linalg.norm(a), np.linalg.norm(b)


def divide(poly, homes):
    """Parts of an outline, each with an estimated eaves and ridge height."""
    o, u, n, length, width = frame(poly)

    def box(x0, x1, y0, y1):
        return sh.Polygon([o+u*x+n*y for x, y in ((x0, y0), (x1, y0), (x1, y1), (x0, y1))])
    if homes == 0:
        yield poly, LOW
    elif poly.area > 1500:
        yield poly, CARE
    elif homes > 7 and width > 13:
        yield poly, FLATS
    elif homes > 10:
        # One outline covers a row of separate pairs beside the green.
        pairs = round(homes/2)
        pitch = length/pairs
        for i in range(pairs):
            yield box(i*pitch+(.8 if i else 0), (i+1)*pitch-(.8 if i < pairs-1 else 0), 0, width), TALL
    elif homes == 4 and poly.area > 500:
        # Four houses with low garages between them, along a slight curve.
        front = np.array([[1221.6, 729.7], [1215.2, 763.6]])
        along = front[1]-front[0]
        size = np.linalg.norm(along)
        along /= size
        inward = along[::-1]*[-1, 1]
        inward *= np.sign(inward@(np.array(poly.centroid.coords[0])-front[0]))
        step = size/4
        for i in range(4):
            for x0, x1, y0, y1, kind in ((0, 5.8, .4, 9.4, HOUSE), (5.8, step, 3, 8.8, LOW)):
                yield sh.Polygon([front[0]+along*(i*step+x)+inward*y for x, y in ((x0, y0), (x1, y0), (x1, y1), (x0, y1))]), kind
    else:
        yield poly, HOUSE


def rebuild(extra, heights, shapes, town, points):
    old = [b for b in extra if member(sh.Polygon(b['points']))]
    for b in old:
        extra.remove(b)
        heights.pop(b['id'], None)
    ways = [sh.LineString(r['points']).buffer(r['width']/2) for r in town['roads'] if r['width'] >= 3.5]
    from terraces import apart
    address = sh.STRtree(sh.points(points))
    placed = []
    for shape in shapes:
        if not member(shape):
            continue
        count = len(address.query(shape, predicate='contains'))
        for part, (eave, peak) in divide(shape, count):
            near = [w for w in ways if w.intersects(part)]
            if near and len(part.exterior.coords) == 5:
                part = apart(part, near)
            if part is None or part.area < 12:
                continue
            key = FIRST+1+len(placed)
            ring = np.round(part.exterior.coords[:-1], 2)
            keep = np.linalg.norm(ring-np.roll(ring, 1, axis=0), axis=1) > .25
            placed.append(dict(id=key, name='', height=eave, points=ring[keep].tolist()))
            heights[key] = [eave, peak]
    extra.extend(placed)
    print('Stock Road estate', len(old), 'outlines with factory heights replaced by', len(placed))


def roof(key, poly, height):
    """A plausible roof. Nothing on this estate has a measured one."""
    import roofs
    import wings
    eave, peak = height
    rise = peak-eave
    split = wings.rectangles(poly) if len(poly.exterior.coords) > 5 else None
    if split:
        axes, boxes, local = split
        parts = [wings.planes(b, False) for b in boxes]
        half = max(min(b[2]-b[0], b[3]-b[1]) for b in boxes)/2
        made = wings.mesh(local, axes, parts, eave, rise/half)
        if made:
            return made
    want = 'hip' if eave in (TALL[0], FLATS[0]) or eave == HOUSE[0] and key % 4 == 1 else 'gable'
    kind, parts, run = next(c for c in roofs.candidates(poly) if c[0] == want)
    return roofs.mesh(poly, (kind, parts, eave, rise))
