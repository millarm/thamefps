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
# Reconcile the separated buildings with the original mapped envelope.
envelope=sh.Polygon(source['southEnvelope'])
old=outlines.union(envelope)
recesses=envelope.difference(outlines)
assert abs(old.area-2244.87)<.02 and abs(recesses.area-134.636)<.002
assert abs(outlines.area+recesses.area-old.area)<.001
pairs=[b for b in source['blocks'] if 9200000110<=b['id']<=9200000112]
links=[b for b in source['blocks'] if 9200000120<=b['id']<=9200000123]
assert len(pairs)==3 and len(links)==4
for b in pairs:
    assert b['height']==5.94 and 13.8<sh.LineString(b['points'][:2]).length<14.2
    assert sh.Polygon(b['points']).difference(envelope).area<.001
    assert envelope.boundary.intersection(sh.LineString(b['points'][3:5])).length>13.8
assert all(b['height']==3.04 for b in links)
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
assert pads.is_valid and len(pads.geoms)==3 and abs(pads.area-recesses.area-246.4)<.01
assert recesses.difference(pads).area<.001
for start,b in zip([(160.76,402.14),(182.28,398.94),(204.74,393),(223.95,382.03)],links):
    end=np.mean(b['points'][:2],axis=0)
    axis=sh.LineString([start,end])
    walk=sh.LineString([start,axis.interpolate(-.65)])
    assert walk.distance(outlines)>.6 and axis.difference(pads.union(asphalt).buffer(.002)).length<.001
    assert sh.LineString(b['points'][:2]).difference(pads.buffer(.002)).length<.001
print('Three garage pairs, four walkable recessed entrances',round(recesses.area,2),'m²')
assert boundary.covers(pads) and pads.intersection(outlines).area<.001
assert pads.intersection(asphalt).area<.001
for pad in pads.geoms:
    assert pad.boundary.intersection(outlines.buffer(.001)).length>12
    assert pad.boundary.intersection(asphalt.buffer(.001)).length>12
print('Three paved garage approaches',round(pads.area,2),'m²')

# Compare the actual triangle union to the paths used by the game and map.
routes=[r for r in town['roads'] if 'parkWalk' in r]
assert routes==source['paths']
graph={r['parkWalk']:sh.LineString(r['points']) for r in routes}
assert len(graph)==5
for name in ['west','east']:
    assert road.distance(sh.Point(graph[name].coords[0]))<.001
    assert graph[name].coords[-1]==graph['lawn'].coords[0]
assert graph['north'].coords[0]==graph['terrace'].coords[0]==graph['lawn'].coords[-1]
room=sh.Polygon(source['pavilion']['points'])
assert boundary.covers(room) and not room.intersects(outlines)
tiles=np.concatenate([np.asarray(streets['park'][key]) for key in ('gravel','margin')])
pieces=sh.polygons(tiles)
park=sh.union_all(pieces)
assert abs(park.area-sh.area(pieces).sum())<.001
assert park.buffer(.001).geom_type=='Polygon' and boundary.covers(park)
assert park.intersection(sh.union_all([room,pads,asphalt,outlines])).area<.001
trees=sh.multipoints(np.array(json.load(open('survey.json'))['trees'])[:,:2])
assert park.distance(trees)>2 and room.distance(trees)>2
assert room.boundary.intersection(park.buffer(.002)).length>8
walkable=park.union(asphalt).buffer(.002)
axes=sh.union_all(list(graph.values()))
assert walkable.covers(axes.buffer(.95))
for b in town['buildings']+json.load(open('survey.json'))['buildings']:
    plan=sh.Polygon(b['points']).buffer(0)
    assert not plan.intersects(park) and not plan.intersects(room)
print('Continuous park routes',round(axes.length,2),'m, paved',round(park.area,2),
      'm², nearest surveyed tree centre',round(park.distance(trees),2),'m')
