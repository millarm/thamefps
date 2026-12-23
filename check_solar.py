"""Audit the 28 previously unplaced OSM nodes against the current Mac --test log.

Run with build/geo/bin/python -B check_solar.py path/to/native.log.
"""
import json
import re
import sys
import xml.etree.ElementTree as ET
from pathlib import Path

import numpy as np
import rasterio
import shapefile
import shapely as sh

from national_grid import registration

# Native misses reported by the 74b245f renderer, before survey infill.
BASELINE = {
    (-700.91, 210.23),
    (-649.74, 114.81),
    (632.09, 510.07),
    (626.98, 507.06),
    (619.43, 507.83),
    (-24.91, 543.35),
    (-58.6, 526.41),
    (-50.4, 529.84),
    (-115.68, 506.43),
    (-106.58, 508.8),
    (-81.69, 432.41),
    (-86.41, 432.34),
    (-90.77, 430.19),
    (-95.91, 428.05),
    (-147.97, 569.37),
    (-141.09, 570.15),
    (560.32, 294.98),
    (1218.37, 499.47),
    (1364.41, 362.66),
    (920.08, -81.73),
    (386.7, 132.22),
    (379.74, 127.41),
    (957.46, -154.37),
    (974.24, -150.3),
    (839.59, -346.42),
    (780.3, -53.69),
    (-40.38, -580.6),
    (75.27, -395.99),
}

# Arrays that later roof surveys leave without a slope. The hip end fitted near
# this one covers about 8 square metres, and eight modules need 14.
LATER = {(528.04, 258.12)}


def audit(log):
    town = json.loads(Path('town.json').read_text())
    outer = json.loads(Path('outer.json').read_text())
    lon, lat = town['origin']
    source = {}
    for node in ET.parse('thame.osm').iterfind('node'):
        tags = {t.get('k'): t.get('v') for t in node.findall('tag')}
        if tags.get('generator:source') == 'solar' and tags.get('location') == 'roof':
            p = (round((float(node.get('lon'))-lon)*69060,2),
                 round((lat-float(node.get('lat')))*111260,2))
            if p in BASELINE | LATER:
                source[p] = (node.get('id'),int(tags['generator:solar:modules']))
    assert source.keys() == BASELINE | LATER and len(BASELINE) == 28
    unplaced = {(float(x),float(y)): reason for x,y,reason in re.findall(
        r'Unresolved solar SIMD2<Double>\(([-.\d]+), ([-.\d]+)\) (.+)',log)}
    placed,total,modules,mapped = map(int,re.search(
        r'Placed (\d+) of (\d+) mapped solar arrays with (\d+) of (\d+) modules',log).groups())
    assert total == len(outer['solar']) == placed+len(unplaced)
    assert unplaced.keys() <= BASELINE | LATER and (560.32,294.98) in unplaced
    assert mapped + sum(source[p][1] for p in unplaced) == sum(r[3] for r in outer['solar'])
    sites = {s['building']['id']: sh.Polygon(s['building']['points']) for s in outer['sites']}
    recovered = {}
    for key,x,y,count,requested in re.findall(
            r'Recovered solar (\d+) SIMD2<Double>\(([-.\d]+), ([-.\d]+)\) (\d+) (\d+)',log):
        p = float(x),float(y)
        assert p not in recovered and p not in unplaced
        assert sites[int(key)].distance(sh.Point(p)) < 3.5
        assert 0 < int(count) <= int(requested) == source[p][1]
        recovered[p] = int(count)
    assert len(recovered) >= 19
    tx = registration()
    outlines = []
    layer = 'build/os.zip/OS OpenMap Local (ESRI Shape File) SP/data/SP_Building.shp'
    with shapefile.Reader(layer) as src:
        for record in src.iterShapeRecords(bbox=(469000,204700,472300,207100)):
            parts = np.split(np.array(record.shape.points),list(record.shape.parts)[1:])
            outlines.append(sh.Polygon(parts[0],parts[1:]).buffer(0))
    tree = sh.STRtree(outlines)
    with rasterio.open('build/ground.tif') as ground, rasterio.open('build/surface.tif') as top:
        print('OSM node,modules,east,south,OS distance (m),median EA rise (m),result')
        for p,(node,n) in source.items():
            x,y = tx.transform(lon+p[0]/69060,lat-p[1]/111260)
            pt = sh.Point(x,y)
            outline = outlines[tree.nearest(pt)]
            j,i = top.index(x,y)
            window = ((j-2,j+3),(i-2,i+3))
            rise = top.read(1,window=window)-ground.read(1,window=window)
            result = unplaced.get(p,'placed on existing roof')
            if p in recovered:
                result = f'{recovered[p]} on reconstructed roof'
            print(node,n,*p,round(pt.distance(outline),2),round(float(np.median(rise)),2),result,sep=',')
    print(placed,'arrays with',modules,'modules,',len(recovered),'on recovered roofs')


if __name__ == '__main__':
    audit(Path(sys.argv[1]).read_text())
