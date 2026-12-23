"""Mapped buildings that the importer drops for touching a road or neighbour.

OS OpenMap Local is generalised, so an outline can cross a path or lap over the
next building by a metre or two. It also draws a pair of houses as one shape
where OpenStreetMap has only one of them. Here the overlap is cut away. A piece
is kept if it holds an address that no building has yet, is at least 3.8 m wide
and the EA surface shows a roof there. Addresses are not retained.
"""
import json
import numpy as np
import shapely as sh
from scipy.ndimage import binary_opening, label

import old_rows
from terraces import apart, fit, rect

FIRST = 9610000000


def rebuild(extra, heights, shapes, town, roof, points):
    occupied = [sh.Polygon(b['points']).buffer(0) for b in town['buildings']+extra]
    occupied += [sh.Polygon(p).buffer(0) for p in json.load(open('modelled.json'))]
    ways = [sh.LineString(r['points']).buffer(r['width']/2+.1 if r['width'] >= 3.5 else max(.8, r['width']/2)+.45)
            for r in town['roads']]
    solid = sh.STRtree(occupied)
    cuts = sh.STRtree(occupied+ways)
    # Addresses that no building holds yet.
    spots = sh.points(points)
    spots = spots[solid.query_nearest(spots, return_distance=True, all_matches=False)[1] > .8]
    address = sh.STRtree(spots)
    added = []
    for shape in shapes:
        cut = shape.difference(sh.union_all([cuts.geometries[j] for j in cuts.query(shape)]).buffer(.05))
        # Drop strips under 3.8 m wide, which only show how far two maps differ.
        cut = cut.buffer(-1.9, join_style='mitre').buffer(1.9, join_style='mitre').intersection(cut)
        for part in sh.get_parts(cut):
            if part.geom_type != 'Polygon' or part.interiors:
                continue
            part = part.simplify(.35)
            # The centre was matched to photographs building by building.
            if part.distance(sh.Point(0, 0)) < 150:
                continue
            if part.area < 34 or not part.is_valid or any(part.intersection(p).area > .05 for p in added):
                continue
            if not len(address.query(part, predicate='contains')):
                continue
            h = roof(part)
            if not h:
                continue
            key = FIRST+len(added)
            added.append(part)
            heights[key] = h
            extra.append(dict(id=key, name='', height=h[0], points=np.round(part.exterior.coords[:-1], 2).tolist()))
    old_rows.divide(extra, heights, roof)
    print('Outlines cut clear of roads and neighbours', len(added))


def raised(extra, heights, shapes, town, height, pixel, local, roof, points):
    """Fit the raised part of an outline that is mostly open ground.

    Some outlines take in yards or gardens, which hides the roof from the
    height test. A rectangle around the raised cells stands in for them.
    """
    occupied = [sh.Polygon(b['points']).buffer(0) for b in town['buildings']+extra]
    occupied += [sh.Polygon(p).buffer(0) for p in json.load(open('modelled.json'))]
    ways = [sh.LineString(r['points']).buffer(r['width']/2+.1 if r['width'] >= 3.5 else max(.8, r['width']/2)+.45)
            for r in town['roads']]
    solid, blocks = sh.STRtree(occupied), sh.STRtree(occupied+ways)
    spots = sh.points(points)
    spots = spots[solid.query_nearest(spots, return_distance=True, all_matches=False)[1] > .8]
    address = sh.STRtree(spots)
    edge = sh.Polygon(town['boundary']).buffer(0)
    added = []
    for shape in shapes:
        if not edge.contains(shape) or shape.distance(sh.Point(0, 0)) < 150 or not len(address.query(shape.buffer(1), predicate='contains')):
            continue
        cut = shape.difference(sh.union_all([blocks.geometries[j] for j in blocks.query(shape)]))
        x, y = pixel(*np.concatenate([np.array(p.exterior.coords) for p in sh.get_parts(cut) if p.geom_type == 'Polygon']).T)
        l, t, r, b = int(x.min())-4, int(y.min())-4, int(x.max())+5, int(y.max())+5
        yy, xx = np.mgrid[t:b, l:r]
        ex, ey = local((xx+.5).ravel()+469000, 207100-(yy+.5).ravel())
        up = (height[yy, xx] > 2.3) & sh.contains_xy(cut.buffer(.6), ex, ey).reshape(xx.shape)
        tag, n = label(binary_opening(up, np.ones((2, 2))))
        around = np.column_stack((xx.ravel()+.5, yy.ravel()+.5))
        for i in range(1, n+1):
            mask = tag == i
            if mask.sum() < 34:
                continue
            got = fit(np.column_stack((xx[mask]+.5, yy[mask]+.5)), around, mask.ravel().astype(float))
            if got is None or got[1] < .7:
                continue
            q = rect(got[0])
            poly = sh.Polygon(np.column_stack(local(q[:, 0]+469000, 207100-q[:, 1])))
            poly = apart(poly, [blocks.geometries[j] for j in blocks.query(poly)]+[p for p in added if p.intersects(poly)])
            if poly is None or poly.area < 34 or poly.buffer(-1.9).is_empty:
                continue
            if not len(address.query(poly.buffer(1), predicate='contains')):
                continue
            h = roof(poly)
            if not h:
                continue
            ring = np.array(poly.exterior.coords)[:4]
            if poly.exterior.is_ccw:
                ring = ring[::-1]
            key = FIRST+500+len(added)
            added.append(poly)
            heights[key] = h
            extra.append(dict(id=key, name='', height=h[0], points=np.round(ring, 2).tolist()))
    print('Raised parts of outlines', len(added))
