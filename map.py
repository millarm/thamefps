import xml.etree.ElementTree as E, collections, math
r=E.parse("thame.osm")
nodes={n.get("id"):(float(n.get("lon")),float(n.get("lat"))) for n in r.findall("node")}
ways=[(a.get("id"),{t.get("k"):t.get("v") for t in a.findall("tag")},[nodes[n.get("ref")] for n in a.findall("nd")]) for a in r.findall("way")]
hall=next(p for i,t,p in ways if t.get("amenity")=="townhall")
lon,lat=[sum(a)/len(a) for a in zip(*hall[:-1])]
def xy(pt):return (round((pt[0]-lon)*69060,2),round((lat-pt[1])*111260,2))

import json
lines={int(i):list(map(xy,p)) for i,t,p in ways}
# Traverse the town-facing roundabout arcs and retain the centreline at junctions.
# Negative IDs mean reverse traversal. Only the southwest needs non-road links.
boundary=[]
perimeter=set()
def join(points, *, gap=0):
    if boundary:
        separation=math.dist(boundary[-1],points[0])
        if separation>gap: raise ValueError(f"Unconnected perimeter at {points[0]} ({separation:.2f} m)")
    for p in points:
        if not boundary or boundary[-1]!=p: boundary.append(p)

def chain(*keys):
    for key in keys:
        perimeter.add(abs(key))
        join(lines[abs(key)][::1 if key>0 else -1])

chain(-136119914,-136119915,-136119917,-136119916,-98908407,
      -98908705,-1414147076,-1414147075,-1414147072,-98911282,
      -1547018706,-1547018707,-98945980,
      -98945978,-1547018718,-1276117535,-1276117533,-98946497,
      -40405009,40405007,-40405010,-8118450,
      -1084333844,-1276117529,-1547018712,-1547018713,-1084333842,8118451)
closureStart=len(boundary)-1
# Thame Park Road to Jane Morbey Road, then the edge of the green space.
join(lines[12529333][:6])
join(lines[39982658][:13])
join(lines[809926101][3:0:-1],gap=45)
join(lines[40412766][::-1],gap=23)
join(lines[40409841][11::-1])
# Windmill Road end of the track to Phoenix Trail, then west to the pitches.
join(lines[40467390][67:],gap=16)
chain(-40467391,-30511116)
join(lines[331926956][55:51:-1],gap=9)
join(lines[1168116025][:2],gap=20)
join(lines[560537097],gap=19)
closureEnd=len(boundary)-1
chain(-98947126,-1412712067,-1412712070,-3960438,-98947216)
assert boundary.pop()==boundary[0]
def inside(point):
    x,y=point
    return sum((b>y)!=(d>y) and x<a+(c-a)*(y-b)/(d-b) for (a,b),(c,d) in zip(boundary,boundary[1:]+boundary[:1]))%2==1
# Fit the walking strip outside the measured building returns. Keys are
# way IDs and source vertex indices, values replace that vertex with one
# or more local points. Both ways at the shared bend move together.
footways={
40412764:{1:[(294.4,643.29),(301.03,630.69),(305.53,622.71)]},
40471638:{2:[(-491.43,15.38),(-496.76,17.63),(-502.9,23.1)]},
40745249:{1:[(535.91,-436.51),(531.27,-437.94)]},
40745250:{2:[(641.12,-329.16),(637.13,-329.03)],3:[(635.81,-330.71)],7:[(635.53,-362.64)]},
40745252:{1:[(603.39,-354.85),(600.24,-358.95)],2:[(600.17,-373.08)]},
98029311:{0:[(1114.53,126.64),(1105.11,99.13),(1102.89,90.88)],1:[(1102.29,87.14),(1084.01,28.28),(1080.91,17.78)]},
98030900:{0:[(885.95,-158.54),(893.99,-150.19)],4:[(924.94,-126.22),(946.87,-113.71),(953.28,-110.98)]},
98145562:{1:[(148.49,-672.43),(149.24,-652.94),(149.56,-643.17)]},
98157797:{3:[(445.92,210.8),(437.46,221.34)],4:[(428.96,232.94),(423.8,240.33),(415.6,252.01)]},
106381599:{0:[(-255.08,-378.12),(-251.37,-377.94)]},
106381600:{1:[(-255.08,-378.12)]},
1062618086:{0:[(1149.6,745.33),(1140.53,760.36),(1136.93,767.02)]},
1120133309:{0:[(490.72,-336.8),(503.2,-335.8),(515.04,-336.13)]},
    22909226:{0:[(149.07,-758.52),(147.6,-754),(147.8,-740)]},
    128619593:{3:[(1208.48,902.78),(1215.25,895.25),(1222.5,889)]},
}
buildings=[]
roads=[]
trees=[]
lots=[]
bays=[]
bayIDs=[]
charging=[]
greens=[]
rough=[]
streams=[]
for key,t,raw in ways:
    pts=lines[int(key)]
    if int(key) not in perimeter and not any(map(inside,pts)):continue
    if t.get('building') and len(pts)>=4 and pts[0]==pts[-1]:
        try: h=float(t.get('height','').rstrip(' m'))
        except ValueError:
            try: h=3.1*float(t['building:levels'])
            except (KeyError,ValueError): h={'industrial':8,'garage':2.6,'garages':2.6,'shed':2.4,'church':11,'civic':9}.get(t['building'],6.1)
        buildings.append(dict(id=int(key),name=t.get('name',''),points=pts[:-1],height=h))
    if t.get('amenity')=='parking' and pts[0]==pts[-1] and len(pts)>3 and max(math.hypot(*p) for p in pts)<300:
        lots.append(pts[:-1])
    if t.get('amenity')=='parking_space' and len(pts)==5 and pts[0]==pts[-1] and all(map(inside,pts)):
        bays.append(pts[:-1])
        bayIDs.append(int(key))
        if t.get('parking_space')=='charging': charging.append(int(key))
    if (t.get('leisure') in ('park','pitch','nature_reserve','playground') or t.get('landuse') in ('grass','cemetery','recreation_ground','meadow')) and len(pts)>3 and pts[0]==pts[-1]:
        if t.get('leisure')=='nature_reserve' or t.get('landuse')=='meadow':
            rough.append(len(greens))
            print('Meadow or reserve',key,t.get('name',''),len(greens))
        greens.append(pts[:-1])
    if t.get('waterway') in ('stream','river'):
        streams.append(pts)
    kind=t.get('highway')
    if kind and kind not in ['construction','proposed','platform']:
        width={'trunk':8,'primary':8,'secondary':7,'tertiary':6.8,'residential':5.4,'unclassified':5.4,'service':3.5,'living_street':4}.get(kind,1.8)
        trail=kind=='cycleway' and t.get('surface')=='asphalt' and (t.get('name')=='Phoenix Trail' or key=='40467391')
        # Follow the clear strip between the Marston Road roof returns.
        # Preserve both junctions of the mapped path.
        if key=='99843701':
            assert pts==[(812.69, -231.67),(794.18, -208.68)]
            pts=[pts[0],(808.92, -225.06),(798.89, -212.59),pts[1]]
        # Keep the original connections, but route outside the surveyed
        # eaves south of Parliament Road and by the Phoenix Court steps.
        if key=='40413708':
            assert pts[:2]==[(260.13,-176.82),(295.18,-175.58)]
            pts=[pts[0],(273.62,-174.18),(288.34,-173.56)]+pts[1:]
        if key=='40405024':
            assert pts==[(991.78,783.52),(1005.32,790.84),(1008.02,805.19)]
            pts[1]=(1003.7,794.0)
        # Mapped before the Stock Road houses, which now stand across it. The
        # line to their west clears the surveyed trees. The real diversion has not been seen.
        if key=='159821808':
            assert pts[1:4]==[(1160.64,789.88),(1191.09,796.57),(1190.39,834.51)]
            pts[2:3]=[(1180.5,794.25),(1181.8,799.5),(1181.7,809.0),(1186.3,820.2),(1190.47,830.0)]
        changes=footways.get(int(key))
        if changes:
            assert kind=='footway' and max(changes)<len(pts)
            pts=[p for j,q in enumerate(pts) for p in changes.get(j,[q])]
        roads.append(dict(name='Phoenix Trail' if trail else t.get('name',''),points=pts,width=2.8 if trail else width))
        if changes:roads[-1]['fittedFootway']=int(key)
        # Keep the market paving, trail stairs and multilayer crossings
        # on their dedicated surfaces. Ordinary paths share a joined mesh.
        if (kind=='footway' and t.get('surface') in (None,'asphalt','paved')
                and not any(k in t for k in ('bridge','area','tunnel','layer','footway'))
                and key!='40405024' and min(map(lambda p:math.hypot(*p),pts))>180
                and (-663.68,501.38) not in pts):
            roads[-1]['pavedPath']=int(key)
        if t.get('surface')=='grass': roads[-1]['grass']=True
for n in r.findall('node'):
    if n.find("tag[@v='tree']") is not None:
        p=xy(nodes[n.get('id')])
        if inside(p): trees.append(p)
# The development postdates the OSM road extract.
crescent=json.load(open("crescent.json"))
roads.extend(crescent["roads"])
roads.extend(crescent["paths"])
assert inside((0,0)) and not inside((0,-1000)) and len(buildings)>1000
print(len(buildings),'footprints',len(roads),'ways',len(trees),'trees')
with open('town.json','w') as f:
    json.dump(dict(origin=[lon,lat],boundary=boundary,industrial=[int(i) for i,t,_ in ways if t.get("building")=="industrial" and any(map(inside,lines[int(i)]))],greens=greens,rough=rough,churchyard=lines[40521399][:-1],streams=streams,closure=[closureStart,closureEnd],buildings=buildings,roads=roads,trees=trees,lots=lots,bays=bays,bayIDs=bayIDs,charging=charging,attribution='© OpenStreetMap contributors, ODbL 1.0 https://www.openstreetmap.org/copyright | '+crescent['attribution']),f,separators=(',',':'))
