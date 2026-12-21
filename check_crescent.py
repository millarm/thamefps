"""Audit the new district and look for missing roads in the opposite direction."""
import json
from collections import Counter
import numpy as np
from pyproj.enums import TransformDirection
import shapefile
import shapely as sh
from national_grid import registration

town=json.load(open('town.json'))
source=json.load(open('crescent.json'))
streets=json.load(open('streets.json'))
boundary=sh.Polygon(town['boundary'])
area=boundary.buffer(-5)
lon,lat=town['origin']
tx=registration()
x,y=tx.transform(lon,lat)
sp='build/os.zip/OS OpenMap Local (ESRI Shape File) SP/data/SP_'
routes=[r for r in town['roads'] if r['name']=='Mays Field']
assert routes==source['roads'] and len(routes)==3
assert routes[0]['points'][-1]==routes[1]['points'][0]==routes[2]['points'][0]
elms=sh.MultiLineString([r['points'] for r in town['roads'] if r['name']=='Elms Road'])
assert elms.distance(sh.Point(routes[0]['points'][0]))<.01
motor=sh.STRtree([sh.LineString(r['points']) for r in town['roads'] if r['width']>=3.5])
totals=Counter()
errors=[]
matches=set()
with shapefile.Reader(sp+'Road.shp') as src:
    for f in src.iterShapeRecords(bbox=(x-1650,y-1200,x+1650,y+1200)):
        a,b=tx.transform(*np.array(f.shape.points).T,direction=TransformDirection.INVERSE)
        axis=sh.LineString(np.column_stack(((a-lon)*69060,(lat-b)*111260)))
        samples=sh.line_interpolate_point(axis,np.arange(1,axis.length,2))
        samples=samples[sh.contains(area,samples)]
        if not len(samples):continue
        d=sh.distance(samples,motor.geometries.take(motor.nearest(samples)))
        errors.extend(d)
        name=f.record['DISTNAME']
        if name and d.max()>5:totals[name]+=2*int((d>5).sum())
        if name=='Mays Field':
            route,=[r for r in routes if r['osRoad']==f.record['ID']]
            matches.add(route['osRoad'])
            assert sh.hausdorff_distance(axis,sh.LineString(route['points']),densify=.02)<4
assert len(matches)==3 and 'Mays Field' not in totals
print('OS to game, 2 m samples',len(errors),'median/p95/max',np.round(np.percentile(errors,[50,95,100]),2))
print('Named axes over 5 m from nearest game road, approximate metres',totals.most_common(6))

blocks=[sh.Polygon(b['points']) for b in source['blocks']]
outlines=sh.union_all(blocks)
assert boundary.covers(outlines) and len(outlines.geoms)==3
assert sum(len(p.interiors) for p in outlines.geoms)==6
assert abs(outlines.area-sum(p.area for p in blocks))<.001
assert abs(outlines.area-2244.87)<.02
road=sh.MultiLineString([r['points'] for r in routes])
assert boundary.covers(road.buffer(2.1)) and road.distance(outlines)>2.1
for d in [town,json.load(open('survey.json'))]:
    for b in d['buildings']:
        old=sh.Polygon(b['points']).buffer(0)
        assert not outlines.intersects(old) and road.distance(old)>2.1
for key in ['road','walk']:
    triangles=sh.polygons(np.asarray(streets[key]))
    nearby=triangles[sh.intersects(triangles,road.envelope.buffer(3))]
    surface=sh.union_all(nearby)
    assert surface.intersection(outlines).area<.001
    if key=='road':
        asphalt=surface
        assert asphalt.buffer(.002).covers(road.buffer(1.95))
    else:assert not surface.intersects(road)
print('Mays Field',round(road.length,2),'m, narrowest axis clearance',round(road.distance(outlines),2),
      'm, six open courts, built area',round(outlines.area,2),'m²')

pads=sh.union_all(sh.polygons(np.asarray(streets['drives'])))
assert pads.is_valid and len(pads.geoms)==3 and abs(pads.area-246.4)<.01
assert boundary.covers(pads) and pads.intersection(outlines).area<.001
assert pads.intersection(asphalt).area<.001
for pad in pads.geoms:
    assert pad.boundary.intersection(outlines.buffer(.001)).length>12
    assert pad.boundary.intersection(asphalt.buffer(.001)).length>12
print('Three paved garage approaches',round(pads.area,2),'m²')
