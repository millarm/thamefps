"""Rebuild central street surfaces from the same OSM extract as map.py."""
import json
import xml.etree.ElementTree as ET
import numpy as np
import mapbox_earcut as ear
from shapely.geometry import LineString, Polygon, Point
from shapely.ops import unary_union
from shapely.geometry.polygon import orient

with open('town.json') as f:
    town=json.load(f)
lon,lat=town['origin']
root=ET.parse('thame.osm')
nodes={n.get('id'):(round((float(n.get('lon'))-lon)*69060,2),
                    round((lat-float(n.get('lat')))*111260,2)) for n in root.findall('node')}
ways={}
for way in root.findall('way'):
    tags={t.get('k'):t.get('v') for t in way.findall('tag')}
    if tags.get('area')!='yes' or tags.get('highway') not in ('pedestrian','footway'):continue
    pts=[nodes[n.get('ref')] for n in way.findall('nd')]
    if min(x*x+y*y for x,y in pts)>140**2:continue
    poly=Polygon(pts)
    assert poly.is_valid and pts[0]==pts[-1]
    ways[int(way.get('id'))]=(pts,tags.get('surface'))
assert len(ways)==10
# Use actual road-facing edges. Stop if a new survey reorders a source way.
def edge(key,start,end):
    pts=ways[key][0]
    a,b=pts.index(start),pts.index(end)
    if b==0:b=len(pts)-1
    assert a<b
    return pts[a:b+1]
north=edge(1038782268,(-24.85,-12.53),(-70.47,-63.06))[::-1]
island=edge(1038908311,(2.32,15.72),(-20.48,-11.24))[::-1]
east=edge(1038908313,(78.7,95.36),(7.81,21.07))[::-1]
front=north+[(-23.28,-13.7)]+island+[(4.74,18.07)]+east
# No mapped opposite pavement polygon. Offset the linked carriageway centreline.
axis=LineString([(-77.73,-62.97),(-71.16,-55.52),(-45.68,-27.99),(-29.56,-10.56),
                 (-26.63,-7.39),(-20.27,-0.52),(-9.07,11.59),(0.76,22.21),
                 (14.09,36.62),(28.04,51.61),(39.12,63.52),(50.5,75.3),(63.03,87.91),(72,95.02)])
back=list(axis.offset_curve(3.4,join_style='mitre').coords)
terrace=Polygon(back+list(axis.offset_curve(11.5,join_style='mitre').coords)[::-1])
# Finish the strip at No. 12's mapped corner. The last offset segment
# otherwise runs across the display and leaves the carriage gate on gravel.
mend=next(b['points'] for b in town['buildings'] if b['id']==950078057)
a,b=np.array(mend[0]),np.array(mend[-1])
u=(b-a)/np.linalg.norm(b-a)
n=np.array([-u[1],u[0]])
assert tuple(a)==(68.8,105.81) and tuple(b)==(60.37,100.7)
apron12=Polygon([a-n*.17,b-n*.17,b+n*2.0,back[-1],a+n*6.86])
terrace=terrace.union(apron12)
assert all(terrace.contains(Point(p+n*.64)) for p in (a+u*.2,(a+b)*.5,b-u*.2))
road=Polygon(front+back[::-1])
assert terrace.is_valid and road.is_valid
bitumen=unary_union([Polygon(p) for p,s in ways.values() if s=='asphalt'])
stone=unary_union([Polygon(p) for p,s in ways.values() if s!='asphalt']+[terrace]).difference(bitumen)
walk=stone.union(bitumen)
# Estimated flagstone apron in views of the jeweller and estate agent.
# Preserve the surveyed walk boundary, including the parking access.
origin=np.array([23.53,-5.88])
u=np.array([8.68,6.85])/np.hypot(8.68,6.85)
axes=np.stack([u,[-u[1],u[0]]])
# The photographed kerb separates the raised apron from a band of setts.
# Model only the stretch covered by the photographs. Its three remaining
# edges blend back up to the mapped pedestrian area in the game.
lip=[[-18,3],[-3.4,3],[-3.4,4],[-3.21,5.02],[-2.65,5.88],
     [-1.76,6.53],[-0.6,6.88],[0.65,6.98],[1.5,6.98],[2.7,6.82],
     [3.83,6.41],[4.67,5.75],[5.14,4.92],[5.3,4],[5.3,3],[17,3]]
# Corner cutting on the curved section only. Preserve both square
# returns and keep the tangents parallel to their short straight edges.
bend=np.array(lip[1:-1])
for _ in range(2):
    a,b=bend[:-1],bend[1:]
    bend=np.stack([0.75*a+0.25*b,0.25*a+0.75*b],axis=1).reshape(-1,2)
lip=lip[:2]+bend.tolist()+lip[-2:]
edgePoints=np.array(lip)@axes+origin
apron=Polygon(np.array(lip+[[17,-0.08],[-18,-0.08]])@axes+origin)
# Buttermarket curves into the one-way pedestrian lane. The far end
# lies outside the original rectangular strip of photographed setts.
lane=root.find('way[@id="1038908314"]')
tags={t.get("k"):t.get("v") for t in lane.findall("tag")}
assert tags["oneway"]=="yes" and tags["surface"]=="cobblestone"
centreline=LineString([nodes[k.get("ref")] for k in lane.findall("nd")])
setts=Polygon(np.array(lip+[[17,14.4],[-4,14.4],[-8,12],[-18,12]])@axes+origin)
assert setts.contains(centreline)
assert walk.contains(setts)
bitumen=bitumen.difference(apron.union(setts))
stone=walk.difference(bitumen.union(setts))
assert stone.intersection(bitumen).area<1e-6
assert abs(stone.area+bitumen.area+setts.area-walk.area)<1e-6
for x,z in [(-14,4),(-5,5),(0,7.2),(7,3.2),(14,9)]:
    assert setts.contains(Point(np.array([x,z])@axes+origin))
for x,z in [(0,4.29),(-0.14,6.24),(6,2),(13,1)]:
    assert stone.contains(Point(np.array([x,z])@axes+origin))
assert road.intersection(walk).area<0.001
for pt in [(14.09,36.62),(0.76,22.21),(-26.63,-7.39),(-71.16,-55.52)]:
    assert road.contains(Point(pt))
def parts(shape):
    return [shape] if shape.geom_type=='Polygon' else list(shape.geoms)
def triangles(shape):
    result=[]
    for poly in parts(shape):
        rings=[poly.exterior]+list(poly.interiors)
        xy=np.concatenate([np.array(r.coords[:-1]) for r in rings])
        end=np.cumsum([len(r.coords)-1 for r in rings],dtype=np.uint32)
        ids=ear.triangulate_float64(xy,end).reshape(-1,3)
        result.extend(xy[ids].round(5).tolist())
    assert abs(sum(Polygon(t).area for t in result)-shape.area)<0.002
    return result
# The parking exit must remain open. No vertical faces at internal polygon joins.
kerbs=[north+[(-23.28,-13.7)],island+[(4.74,18.07)]+east,back[::-1]]
for line in kerbs:
    assert LineString(line).difference(walk.boundary.buffer(0.001)).length<0.001
walls=[]
for poly in parts(walk):
    p=orient(poly)
    walls.extend([list(r.coords) for r in [p.exterior,*p.interiors]])
data=dict(setts=triangles(setts),lip=edgePoints.tolist(),source=sorted(ways),stone=triangles(stone),bitumen=triangles(bitumen),road=triangles(road),
          kerbs=kerbs,walls=walls,attribution=town['attribution'])
print('Mapped areas',len(ways),'raised surface',round(walk.area,1),'road',round(road.area,1),'kerbs',round(sum(LineString(k).length for k in kerbs),1))
with open('paving.json','w') as f:
    json.dump(data,f,separators=(',',':'))
