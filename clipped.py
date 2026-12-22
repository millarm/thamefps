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

FIRST = 9610000000


def rebuild(extra, heights, shapes, town, roof, points):
    occupied = [sh.Polygon(b['points']).buffer(0) for b in town['buildings']+extra]
    occupied += [sh.Polygon(p).buffer(0) for p in json.load(open('modelled.json'))]
    ways = [sh.LineString(r['points']).buffer(r['width']/2+.1 if r['width'] >= 3.5 else max(.8, r['width']/2)+.45)
            for r in town['roads']]
    solid = sh.STRtree(occupied)
    cuts = sh.STRtree(occupied+ways)
    address = sh.STRtree(sh.points(points))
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
    print('Outlines cut clear of roads and neighbours', len(added))
