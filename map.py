import xml.etree.ElementTree as E, collections, math
r=E.parse("thame.osm")
nodes={n.get("id"):(float(n.get("lon")),float(n.get("lat"))) for n in r.findall("node")}
ways=[(a.get("id"),{t.get("k"):t.get("v") for t in a.findall("tag")},[nodes[n.get("ref")] for n in a.findall("nd")]) for a in r.findall("way")]
hall=next(p for i,t,p in ways if t.get("amenity")=="townhall")
lon,lat=[sum(a)/len(a) for a in zip(*hall[:-1])]
def xy(pt):return (round((pt[0]-lon)*69060,2),round((lat-pt[1])*111260,2))

import json
lines={int(i):list(map(xy,p)) for i,t,p in ways}
boundary=[]
for key in [-136119914,-136119915,-136119917,-136119916,-98908407,-1547018706,-1547018707,-98945980,-40405009,40405007,-40405010,-8118450,8118451]:
    pts=lines[abs(key)][::1 if key>0 else -1]
    if boundary: assert math.dist(boundary[-1],pts[0])<130
    boundary.extend(pts)
# Provisional southern edge following the built-up fringe back to Rycote Lane.
boundary.extend([(390,920),(170,850),(-40,655),(-649,505),(-896,453),(-1415,377),(-1378,190),(-1387,118)])
def inside(point):
    x,y=point
    return sum((b>y)!=(d>y) and x<a+(c-a)*(y-b)/(d-b) for (a,b),(c,d) in zip(boundary,boundary[1:]+boundary[:1]))%2==1
buildings=[]
roads=[]
trees=[]
lots=[]
bays=[]
for key,t,raw in ways:
    pts=lines[int(key)]
    if not any(map(inside,pts)):continue
    if t.get('building') and len(pts)>=4 and pts[0]==pts[-1]:
        try: h=float(t.get('height','').rstrip(' m'))
        except ValueError:
            try: h=3.1*float(t['building:levels'])
            except (KeyError,ValueError): h={'industrial':8,'garage':2.6,'garages':2.6,'shed':2.4,'church':11,'civic':9}.get(t['building'],6.1)
        buildings.append(dict(id=int(key),name=t.get('name',''),points=pts[:-1],height=h))
    if t.get('amenity')=='parking' and pts[0]==pts[-1] and len(pts)>3 and max(math.hypot(*p) for p in pts)<300:
        lots.append(pts[:-1])
    if t.get('amenity')=='parking_space' and len(pts)==5 and math.hypot(*pts[0])<80:
        bays.append(pts[:-1])
    kind=t.get('highway')
    if kind and kind not in ['construction','proposed','platform']:
        width={'primary':8,'secondary':7,'tertiary':6.8,'residential':5.4,'unclassified':5.4,'service':3.5,'living_street':4}.get(kind,1.8)
        roads.append(dict(name=t.get('name',''),points=pts,width=width))
for n in r.findall('node'):
    if n.find("tag[@v='tree']") is not None:
        p=xy(nodes[n.get('id')])
        if inside(p): trees.append(p)
assert inside((0,0)) and not inside((0,-1000)) and len(buildings)>1000
print(len(buildings),'footprints',len(roads),'ways',len(trees),'trees')
with open('town.json','w') as f:
    json.dump(dict(origin=[lon,lat],boundary=boundary,buildings=buildings,roads=roads,trees=trees,lots=lots,bays=bays,attribution='© OpenStreetMap contributors, ODbL 1.0 https://www.openstreetmap.org/copyright'),f,separators=(',',':'))
