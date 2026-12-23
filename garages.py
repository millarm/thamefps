"""Reconstruct the mapped garages from the same OSM extract as map.py.

yard_garages.json adds buildings that the map calls houses, or gives no use,
and that street views show to be garages. "faces" is the compass direction of
the doors, "at" picks one of several such walls, and "reach" is the length of paving in front, in metres. A row is
"inferred" where the view did not show every door. homes.py leaves these out.
"""
import json
from pathlib import Path
import xml.etree.ElementTree as ET

import numpy as np
import shapely as sh
from area_doors import COMPASS
from shapely.ops import triangulate

# Way, clockwise edge, estimated openings, left/right paving reach in metres.
# Maple Road capacity tags take priority. Rows at Ireton Court share a yard.
plans = [
    (154069185,1,1,11,11), (154069307,1,1,9,9),
    (154070250,0,3,2,2), (154070251,0,1,2,2),
    (154070252,0,2,2.1,2.1), (154070256,0,2,.8,.8),
    (154791541,3,2,13.8,13.8),
    (665449861,3,2,5,5), (665449867,0,2,3,5.3),
    (665449871,1,2,3.8,3.8), (665449874,0,2,10,11),
    (665449879,1,2,.55,.55), (665449884,1,2,1.3,1.3),
    (734238650,0,8,0,0), (734238651,2,10,0,0),
]


def facing(points,compass,at=None):
    """Clockwise edge that best faces a compass direction, near "at" if given."""
    angle = COMPASS.index(compass)*np.pi/4
    wanted = np.array([np.sin(angle),-np.cos(angle)])
    points = np.array(points)
    if sh.is_ccw(sh.LinearRing(points)):
        points = points[::-1]
    def suits(i):
        d = points[(i+1)%len(points)]-points[i]
        length = np.linalg.norm(d)
        if at and np.linalg.norm(points[i]+d/2-at) > 2.5:
            return 0
        return length*max(0,np.array([-d[1],d[0]])@wanted/length)**2
    return max(range(len(points)),key=suits)


def reconstruct():
    town = json.loads(Path('town.json').read_text())
    survey = json.loads(Path('survey.json').read_text())
    gardens = json.loads(Path('gardens.json').read_text())
    buildings = {b['id']:b for b in town['buildings']+survey['buildings']}
    boundary = sh.Polygon(town['boundary']).buffer(0)
    tags = {int(w.get('id')):{t.get('k'):t.get('v') for t in w.findall('tag')}
            for w in ET.parse('thame.osm').findall('way')}
    mapped = {k for k in buildings if tags.get(k,{}).get('building') in ('garage','garages')}
    assert mapped == {k for k,*_ in plans}
    obstacles = [sh.Polygon(b['points']).buffer(0) for b in buildings.values()]
    obstacles.extend(sh.Point(t[:2]).buffer(.43,quad_segs=4) for t in town['trees']+survey['trees'])
    obstacles.extend(sh.Point(g['x'],g['z']).buffer(g['radius'],quad_segs=4) for g in gardens)
    roads = json.loads(Path('streets.json').read_text())
    obstacles.extend(sh.polygons(roads['road']+roads['walk']))
    tree = sh.STRtree(obstacles)
    result = {}
    local = json.loads(Path('yard_garages.json').read_text())
    rows = list(plans)
    for key,row in local.items():
        key = int(key)
        assert key not in tags or key not in mapped
        rows.append((key,facing(buildings[key]['points'],row['faces'],row.get('at')),row['doors'],row['reach'],row['reach']))
    previous = sh.GeometryCollection()
    for key,index,count,left,right in rows:
        points = np.array(buildings[key]['points'])
        if sh.is_ccw(sh.LinearRing(points)):
            points = points[::-1]
        a,b = points[index],points[(index+1)%len(points)]
        u = (b-a)/np.linalg.norm(b-a)
        n = np.array([-u[1],u[0]])
        count = int(tags.get(key,{}).get('capacity',count))
        assert boundary.contains(sh.Polygon(points))
        assert 2.7 < np.linalg.norm(b-a)/count < 6
        assert sh.Polygon(points).disjoint(sh.Point((a+b)/2+n))
        result[key] = dict(a=a.tolist(),b=b.tolist(),bays=count,apron=[])
        if left:
            # Taper the approach towards the mapped end of Maple Road.
            shift = -2.2 if key==665449874 else 0
            pad = sh.Polygon([a+.17*u,b-.17*u,b+right*n+u*(shift-.17),a+left*n+u*(shift+.17)])
        elif key==734238651:
            opposite = result[734238650]
            pad = sh.Polygon([a,b,opposite['a'],opposite['b']])
        else:
            continue
        assert pad.is_valid and boundary.contains(pad)
        ids = sorted(tree.query(pad,predicate='intersects'))
        pad = pad.difference(sh.union_all(tree.geometries[ids])).simplify(.00001)
        pad = pad.difference(previous)
        previous = previous.union(pad)
        # Exterior paving sits below the existing kerb, path and road layers.
        pieces = [t for part in sh.get_parts(pad) for t in triangulate(part) if part.covers(t) and t.area>.00001]
        assert abs(sum(t.area for t in pieces)-pad.area)<.001, key
        for t in pieces:
            result[key]['apron'].append(np.round(t.exterior.coords[:3],5).tolist())
    return result


if __name__=='__main__':
    data = reconstruct()
    print(len(data),'buildings,',sum(p['bays'] for p in data.values()),'doors')
    for k,v in data.items():
        print(k, len(v['apron']), round(sum(sh.Polygon(t).area for t in v['apron']),2))
    Path('garages.json').write_text(json.dumps(data,separators=(',',':'))+'\n')
