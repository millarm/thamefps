"""Audit the street lighting rows, native contacts and close-up LED renders."""
from pathlib import Path
import argparse
import re
import xml.etree.ElementTree as ET

import numpy as np
import shapely as sh
from scipy.spatial import cKDTree
from check_windows import read, load
from lamps import lighting


def check_heads(rows):
    for i in [0,1,3,10,26,34,48,59,65,75,92,109]:
        h = rows[i]['height']
        lens = {6:.22, 8:.82, 10:1.28}[h]+.334
        # Work in the road-facing frame of the column, with the eye
        # 2.2 m along the kerb and 2.1 m into the road.
        eye = np.array([-2.2,1.67,2.1])
        forward = np.array([0,h-.09,lens])-eye
        forward /= np.linalg.norm(forward)
        right = np.cross(forward,[0,1,0])
        right /= np.linalg.norm(right)
        up = np.cross(right,forward)
        image = read(f'build/column-{i}-head.png')
        def patch(x,y,z):
            d = [x,h+y,lens+z]-eye
            scale = 384/np.tan(np.deg2rad(5.5))/(forward@d)
            col = round(512+scale*(d@right))
            row = round(384-scale*(d@up))
            return np.median(image[:,row-2:row+3,col-2:col+3])
        # Each pane must be brighter than the divider and cast housing.
        samples = np.linspace(-.08,.14,17)
        panes = min(np.median([patch(x,-.119,z) for z in samples]) for x in [-.058,.058])
        bar = np.median([patch(0,-.114,z) for z in samples])
        body = patch(0,-.096,-.22)
        print(i, 'height',h,'dimmer pane, divider and shell',panes,bar,body)
        assert panes>bar+7 and panes>body+34


def check(log):
    rows = load('lamps')
    assert lighting() == rows
    town = load('town')
    border = sh.Polygon(town['boundary']).buffer(0)
    lon,lat = town['origin']
    source = ET.parse('thame.osm')
    points = {int(n.get('id')):np.array([(float(n.get('lon'))-lon)*69060,
                                          (lat-float(n.get('lat')))*111260])
              for n in source.iter('node')}
    mapped = {int(n.get('id')) for n in source.iter('node')
              if n.find("tag[@k='highway'][@v='street_lamp']") is not None
              and border.contains(sh.Point(points[int(n.get('id'))]))}
    assert mapped == {r['source'] for r in rows if r['mapped']}
    roads = {int(e.get('id')):sh.LineString([points[int(n.get("ref"))] for n in e.findall("nd")])
             for e in source.iter('way') if e.find("tag[@k='lit'][@v='yes']") is not None
             and e.find("tag[@k='highway']") is not None}
    mesh = load('streets')
    asphalt = sh.STRtree(sh.polygons(np.array(mesh['road'])))
    pavement = sh.STRtree(sh.polygons(np.array(mesh['walk'])))
    pts = np.array([r['p'] for r in rows])
    assert sh.contains_xy(border,*pts.T).all()
    assert not asphalt.query(sh.points(pts),predicate='intersects').size
    minimum = cKDTree(pts).query(pts,k=2)[0][:,1].min()
    assert minimum > 18
    on_walk = pavement.query(sh.points(pts),predicate='intersects')[0]
    for i,r in enumerate(rows):
        if r['mapped']:
            assert np.linalg.norm(points[r['source']]-r['p'])<.008
            continue
        line = roads[r['source']]
        foot = sh.Point(r['p'])
        aim = sh.Point(np.add(r['p'],r['toward']))
        assert line.distance(aim) < line.distance(foot)-.95
        if r['height']<10: assert i in on_walk
    native = re.findall(r'Column (\d+) SIMD2<Double>\(([-.\d]+), ([-.\d]+)\) height ([.\d]+) approach true',log)
    assert len(native)==len(rows)
    for (key,x,y,h),r in zip(native,rows):
        assert (int(key),float(x),float(y),float(h))==(r['source'],*r['p'],r['height'])
    print(len(rows),'columns,',len(on_walk),'on pavement, minimum spacing',round(minimum,2),'m')
    check_heads(rows)


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("log",type=Path)
    check(parser.parse_args().log.read_text())
