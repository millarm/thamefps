"""Rebuild continuous motor roads, pavements and markings from thame.osm.

Uses the same rounded local metres and way selection as town.json. Run after
map.py, survey.py and paving.py. The inputs do not survey lane widths or kerb positions.
"""
import json
from collections import defaultdict
import xml.etree.ElementTree as ET
import numpy as np
import shapely as sh
import mapbox_earcut as ear
from shapely.ops import substring
from shapely.geometry.polygon import orient

town=json.load(open('town.json'))
paving=json.load(open('paving.json'))
lon,lat=town['origin']
root=ET.parse('thame.osm')
def tags(n):
    return {t.get('k'):t.get('v') for t in n.findall('tag')}
def pos(n):
    return round((float(n.get('lon'))-lon)*69060,2),round((lat-float(n.get('lat')))*111260,2)
nodes={n.get('id'):pos(n) for n in root.findall('node')}
highways={tuple(nodes[n.get('ref')] for n in w.findall('nd')):w
      for w in root.findall('way') if w.find("tag[@k='highway']") is not None}
ways={pts:tags(w) for pts,w in highways.items()}
islands={pos(n):int(n.get('id')) for n in root.findall('node') if tags(n).get('highway')=='crossing' and tags(n).get('crossing:island')=='yes'}
minis={pos(n):int(n.get('id')) for n in root.findall('node') if tags(n).get('highway')=='mini_roundabout'}
domain=sh.box(-1549,-1099,1549,1139)
central=sh.union_all([sh.Polygon(t) for key in ('stone','bitumen','setts','road') for t in paving[key]]).buffer(.015)
refuges=[]
motor=[]; joins=defaultdict(list); walks=[]; surfaces=[]; circles=[]
for r in town['roads']:
    if r['width']<3.5:continue
    pts=tuple(map(tuple,r['points']))
    t={'highway':'service','sidewalk':'no'} if 'osRoad' in r else ways[pts]
    line=sh.LineString(pts)
    ring=t.get('junction')=='roundabout'
    one=t.get('oneway')=='yes'
    w=r['width']
    # These one-way residential streets have a full-width carriageway and a
    # pavement on each side.
    full=r['name'] in ('Churchill Crescent','Hampden Avenue','Broadwaters Avenue')
    if one and not ring and t.get('lanes')!='2' and not full:w=min(w,4.2)
    if ring:circles.append(line)
    motor.append((line,w,t))
    surfaces.append(line.buffer(w/2,quad_segs=4))
    for j,p in enumerate(pts):
        if p in islands and 0<j<len(pts)-1:
            refuges.append(dict(centre=p,axis=np.subtract(pts[j+1],pts[j-1]).round(4).tolist(),source=islands[p]))
        for k in (j-1,j+1):
            if 0<=k<len(pts) and pts[k]!=p:
                u=np.subtract(pts[k],p)
                joins[p].append((u/np.linalg.norm(u),w,ring,one))
    side=t.get('sidewalk','no' if w<=4.2 or t['highway']=='trunk' or ring else 'both')
    # In this east/south coordinate frame positive offsets are on the right.
    if side in ('left','right'):
        walks.append(line.buffer((1 if side=='right' else -1)*(w/2+1.6),single_sided=True,quad_segs=4))
    if side in ('both','yes'):walks.append(line.buffer(w/2+1.6,quad_segs=4))
minis={p:i for p,i in minis.items() if p in joins}
for p in minis:
    surfaces.append(sh.Point(p).buffer(5.2,quad_segs=12))
    if any(w>4 for _,w,_,_ in joins[p]):walks.append(sh.Point(p).buffer(6.75,quad_segs=12))
# OpenStreetMap marks some closes with a turning circle. Its size is an estimate.
turns=[pos(n) for n in root.findall('node') if tags(n).get('highway')=='turning_circle' and pos(n) in joins]
for p in turns:
    surfaces.append(sh.Point(p).buffer(6.2,quad_segs=12))
    walks.append(sh.Point(p).buffer(7.8,quad_segs=12))
print(len(turns),'turning circles')
# A short morphological close rounds inside corners where streets meet.
def rounded(polys,radius):
    union=sh.union_all(polys,grid_size=.003)
    return union.buffer(radius,quad_segs=4).buffer(-radius,quad_segs=4).simplify(.045).intersection(domain)
road=rounded(surfaces,1.35)
outer=rounded(walks,1.45)
# Provide a narrow rim around raised traffic islands even without a footway.
rim=sh.union_all(circles).buffer(3.75,quad_segs=4)
# The two complete circulating ways have grass centres. Remove approach
# end caps from their interiors before adding a continuous narrow kerb.
for island in sh.get_parts(sh.polygonize(circles)):
    outer=outer.difference(island)
outer=outer.union(rim)
# Pavement continues to the narrow shop and house frontages in figures 33
# and 86 of the design code. Close the verge between the two mini-roundabouts.
frontage=sh.LineString([(-176.89,-153.31),(-166.96,-147.25),(-157.18,-143.38),(-150.74,-139.11),(-139.99,-128.24)])
outer=outer.union(frontage.buffer(8.7,quad_segs=5))
# Span the remaining gaps from the road buffer to both mapped building lines.
bell=sh.Polygon([(-166.16,-157.75),(-145.15,-149.8),(-136.15,-147.4),
                 (-139.89,-119.2),(-149.89,-126.5),(-155.82,-129.82),
                 (-160.36,-132.51),(-169.62,-138.69)])
outer=outer.union(bell.buffer(.16,quad_segs=2))
# Design code figure 55 shows the Church Road footway meeting the
# churchyard wall. Stop at its mapped ends and tuck the seam under it.
wall=sh.LineString([town['churchyard'][-1],town['churchyard'][0]])
church_walk=wall.buffer(1.5,single_sided=True)
assert 19<wall.length<20 and church_walk.intersection(road).is_empty
outer=outer.union(church_walk)
# The Black Horse photograph shows the kerb close to both walls. The
# generic buffer leaves a gap to the building because the junction flares.
pub=next(b['points'] for b in town['buildings'] if b['id']==587863718)
corner,end=np.array(pub[0]),np.array(pub[-1])
u=(end-corner)/np.linalg.norm(end-corner)
n=np.array([-u[1],u[0]])
def horse(x,z):
    return corner+u*x+n*z
flare=sh.Polygon([horse(-4.3,1.67),horse(11.45,1.67),horse(13.45,5.35),horse(11.4,9),horse(-4.3,9)])
flare=flare.difference(central)
road=road.union(flare)
pubWalk=sh.Polygon([horse(-2.2,-.12),horse(11.47,-.12),horse(13.52,5.55),horse(11.3,7),horse(-2.2,4.6)])
lane=sh.LineString([corner,pub[1]])
# At its narrowest the two mapped walls are only 4.1 m apart.
# Trim the generic road buffer to the wall and a narrow walkable margin.
margin=sh.Polygon([horse(.14,0),horse(-1.33,0),horse(-.67,-12),
                   horse(-.59,-32),horse(-.74,-47.92),horse(.14,-47.92)])
road=road.difference(margin.union(sh.Polygon(pub)))
outer=outer.union(pubWalk).union(lane.buffer(-1.48,single_sided=True)).union(margin)
assert road.intersection(sh.Polygon(pub)).area<.001
# Close the grass seam at the Six Bells and adjoining OpenMap terrace.
# The shared corner and far end match the fitted plan in SixBells.swift.
bells=next(b['points'] for b in town['buildings'] if b['id']==1120521237)
along=np.subtract(bells[1],bells[2])
along=along/np.linalg.norm(along)
out=np.array([-along[1],along[0]])
far=bells[2]+along*38.96-out*0.43
edge=sh.LineString([bells[2],bells[1],far])
party=bells[1]+np.subtract(bells[0],bells[1])*7.75/37.37
terrace=sh.Polygon([bells[1],far,bells[2]+along*38.44-out*9.04,party])
road=road.difference(terrace)
outer=outer.union(edge.buffer(3.35,single_sided=True)).difference(terrace)
# Follow both street walls around the mouth of Church Road.
survey=json.load(open('survey.json'))
plots={b['id']:b['points'] for b in survey['buildings']}
brick=plots[9000000173]
alms=plots[9000000174]
for line in [brick[:3],alms[1:]+[plots[9000000259][2]]]:
    outer=outer.union(sh.LineString(line).buffer(3.55,single_sided=True))
# Back-project the eastern kerb in BLB photograph 116062 (check_corner.py).
# Its tip at Church Road is about 0.7 m further into the street than the
# uniform buffer. Return to the existing edge before the first parked car.
origin=np.array(brick[0])
east=np.subtract(brick[1],origin)
east/=np.linalg.norm(east)
north=east[::-1]*[1,-1]
def corner(x,d):
    return origin+x*east+d*north
arc=[corner(16.52-1.28*np.sin(t),-1.57-1.28*np.cos(t)) for t in np.linspace(0,np.pi/2,10)]
bulb=sh.Polygon([corner(19,-2.80),*arc,corner(15.17,4.7),corner(15.43,7.8),corner(19,7.8)])
assert bulb.intersection(road).area<6
road=road.difference(bulb)
# Michaelis Road narrows beside the downhill gable. The default road
# buffer and its inferred right-hand pavement run through the end house.
# Keep the mapped centre line and taper the edge back up to the lawn.
def michaelis(x,d):
    return np.array([-557.5544565,-288.663862])+np.array([.83532749*x+.54975266*d,-.54975266*x+.83532749*d])
gable=sh.Polygon([michaelis(x,d) for x,d in
                  [(-.29,-1.3),(-.29,9.36),(4.9,14.25),(6,14.25),(6,-4),(2,-4)]])
assert 12<road.intersection(gable).area<24
road=road.difference(gable)
outer=outer.difference(gable)
# The north return of Hazelton Close is only a single lane beside
# the lower gable. The inferred two-way width crosses the end wall.
def burgage(x,d):
    return np.array([-150.95983575,47.94909888])+np.array([-.3777762*x-.92589694*d,.92589694*x-.3777762*d])
end_wall=sh.Polygon([burgage(x,d) for x,d in
                    [(-4,12.25),(-.54,15.46),(9.46,15.46),(13.14,12.13),(13.14,9),(-4,9)]])
assert 13<road.intersection(end_wall).area<21
road=road.difference(end_wall)
outer=outer.difference(end_wall)
# Mercian Road. Taper the service lane past the east pair's gable.
def mercian(x,d):
    return np.array([-1011.21075746,-281.35220449])+np.array([-.86377479*x-.50387807*d,.50387807*x-.86377479*d])
frontage=sh.Polygon([mercian(x,d) for x,d in
                    [(7,-4.6),(9.46,-4.6),(10.82,-1.3),(10.88,6.55),(9.3,8.1),(7,8.1)]])
print('Mercian Road drive correction',road.intersection(frontage).area)
road=road.difference(frontage)
outer=outer.difference(frontage)
# Keep each mapped drive through a building open. Both portals are shared
# road and building vertices. Widths are estimates, narrower at the pair
# of opposing one-way drives to leave a supporting pier between them.
passages={}
park=json.load(open('crescent.json'))
crescent=park['blocks']
buildings=town['buildings']+survey['buildings']+crescent
plans={b['id']:sh.Polygon(b['points']).buffer(0) for b in buildings}
boundary=sh.Polygon(town['boundary']).buffer(0)
axes=sh.STRtree([line for line,_,_ in motor])
blockers=[]
for bid,plan in plans.items():
    if not plan.intersects(boundary) or not plan.intersects(road):continue
    cuts=[]; runs=[]
    for i in sorted(axes.query(plan,predicate='intersects')):
        line,_,t=motor[i]
        if line.intersection(plan).length<.01:continue
        assert t.get('tunnel') in ('yes','building_passage') or t.get('covered')=='yes',bid
        a,b=line.coords
        assert a in plan.exterior.coords and b in plan.exterior.coords
        way=int(highways[a,b].get('id'))
        half=1.28 if t.get('oneway')=='yes' else 1.45
        cuts.append(line.buffer(half,cap_style='square'))
        runs.append(dict(way=way,a=a,b=b,half=half))
    if cuts:
        plan=plan.difference(sh.union_all(cuts))
        assert len(plan.geoms)==len(cuts)+1 and all(not p.interiors for p in plan.geoms)
        passages[bid]=dict(runs=runs,solids=[list(p.exterior.coords[:-1]) for p in plan.geoms])
    blockers.append(plan)
assert len(passages)==5 and sum(len(p['runs']) for p in passages.values())==6
# Paved postbox approaches on Upper High Street and at Brook Lane.
# Connect the mapped wall segments to the existing walk, then apply
# the usual road, building and parking exclusions.
for bid, a, b, depth, node in [
    (1035876430,(108.89,134.91),(118.97,143.07),5.35,1394735919),
    (154070342,(-288.16,-213.40),(-278.63,-207.52),2.95,491471339),
]:
    wall=sh.LineString([a,b])
    assert plans[bid].boundary.covers(wall)
    extension=wall.buffer(-depth,single_sided=True)
    assert extension.contains(sh.Point(nodes[str(node)]))
    outer=outer.union(extension.difference(plans[bid]))
# Clip both layers together, avoiding raised strips inside thresholds.
occupied=sh.union_all(blockers)
road=road.difference(occupied)
outer=outer.difference(occupied)
walk=outer.difference(road).difference(central)
# Keep service entrances, parking and hand-built market paving open.
parking=sh.union_all([sh.Polygon(p).buffer(0) for p in town['lots']+town['bays']])
# The High Street lay-by's long edge runs about 40 cm short of the
# estimated road surface. Bridge that strip without a kerb across the entry.
layby=root.find("way[@id='1038782281']")
a,b=[nodes[n.get('ref')] for n in layby.findall('nd')[2:4]]
assert tags(layby).get('amenity')=='parking' and 31<np.linalg.norm(np.subtract(a,b))<32
apron=sh.LineString([a,b]).buffer(.85,single_sided=True)
if apron.intersection(road).is_empty:
    apron=sh.LineString([b,a]).buffer(.85,single_sided=True)
assert apron.intersection(road).area>9 and apron.intersection(parking).area<.001
walk=walk.difference(parking.union(apron))
# The automatic 1.6 m pavement would cross the end wall of the
# five townhouses. Keep the side lane and taper the footway at both ends.
def corbetts(x,d):
    return (-76.46306748-.3838216*x-.92340727*d,500.81720581+.92340727*x-.3838216*d)
corner_plot=sh.Polygon([corbetts(x,d) for x,d in
                        [(23,-5.22),(25.35,-1.62),(25.35,9.21),(23,14.18)]])
assert road.disjoint(corner_plot) and 7<walk.intersection(corner_plot).area<15
walk=walk.difference(corner_plot)
# Street views show a grass verge and a hedge or fence here, with no pavement:
# road, start and end beside it, a point on the verge side, and its depth.
VERGES=[('Kingsey Road',(866,210),(1040,152),(940,160),8.5),
        ('Kingsey Road',(744,252),(1240,85),(1000,200),3.5),
        ('Towersey Road',(1118,258),(1374,344),(1250,280),3.5),
        ("King's Road",(777,292),(841,364),(830,310),3.5),
        ('Garden City',(1003,816),(1078,865),(1030,860),3.5),
        ('Town Farm Close',(-780,-76),(-820,-54),(-805,-80),3.5),
        ('Maple Road',(-762,405),(-798,387),(-775,380),3.5),
        ('Chinnor Road',(975,754),(993,791),(970,785),3.5),
        ('Brookside',(108,-499),(80,-504),(95,-520),3.5)]
# Leave somewhere to stand at each bus stop.
stands=sh.union_all([sh.LineString([np.array(q['p'])+k*np.array(q['axis']) for k in (-3.5,3.5)]).buffer(1.9,cap_style='flat')
                     for q in json.load(open('stops.json'))])
for name,start,end,beside,depth in VERGES:
    line=min((l for (l,_,_),r in zip(motor,[r for r in town['roads'] if r['width']>=3.5]) if r['name']==name),
             key=lambda l:l.distance(sh.Point(start))+l.distance(sh.Point(end)))
    a,b=sorted((line.project(sh.Point(start)),line.project(sh.Point(end))))
    part=substring(line,a,b)
    strip=max((part.buffer(k*(3.4+depth),single_sided=True) for k in (1,-1)),key=lambda g:-g.distance(sh.Point(beside)))
    before=walk.area
    walk=walk.difference(strip.difference(stands))
    print(f'Verge on {name}: {b-a:.0f} m, pavement less {before-walk.area:.0f} m²')
# The cottages on Wellington Street abut the flags. Follow the bent
# frontage rather than leaving a grass strip at one end and paving inside.
def wellington(x,d):
    return (171.27824669+.69124225*x-.72262311*d,-38.35394879+.72262311*x+.69124225*d)
front=sh.LineString([wellington(x,d) for x,d in [(0,6.26),(22.8,6.85),(37.2,5.91)]])
assert front.distance(road)>1.02
flags=front.buffer(1.34,single_sided=True)
assert flags.disjoint(parking)
walk=walk.union(flags.difference(road)).difference(front.buffer(-1.1,single_sided=True))
# On the east side of North Street the warehouse wall and the small
# neighbour behind the corner set the inner edge of the pavement.
def grain(x,d):
    return (148.12813748+.99963968*x+.02684226*d,-88.17934146-.02684226*x+.99963968*d)
edge=sh.LineString([grain(x,d) for x,d in [(.74,-.45),(.74,4.52),(.13,6.26),(.13,23.84),(-.32,26.8)]])
assert edge.distance(road)>1.16
walk=walk.union(edge.buffer(1.19,single_sided=True).difference(road)).difference(edge.buffer(-1.25,single_sided=True))
apron=apron.difference(road)
def polys(g):
    if g.geom_type=='Polygon':
        if not g.is_empty and g.area>.00001:yield g
    elif hasattr(g,'geoms'):
        for part in g.geoms:yield from polys(part)
walk=sh.MultiPolygon([p for p in polys(walk) if p.area>.32])
assert road.is_valid and walk.is_valid and walk.intersection(road).area<.001
# Carry winding into Swift. Left of each edge is the raised side.
walls=[]; kerbs=[]
roadEdge=road.buffer(.012)
sh.prepare(roadEdge)
for part in polys(walk):
    p=orient(part)
    for ring in [p.exterior,*p.interiors]:
        points=np.array(ring.coords).round(5)
        walls.append(points.tolist())
        kerbs.append(sh.contains_xy(roadEdge,*((points[:-1]+points[1:])*.5).T).tolist())
# Subdivide before triangulation to bound both terrain splits and contact queries.
def chunks(g):
    if g.is_empty:return
    l,t,r,b=g.bounds
    if max(r-l,b-t)<65:
        yield from polys(g)
        return
    if r-l>b-t:
        x=(l+r)/2
        boxes=[(l-1,t-1,x,b+1),(x,t-1,r+1,b+1)]
    else:
        y=(t+b)/2
        boxes=[(l-1,t-1,r+1,y),(l-1,y,r+1,b+1)]
    for box in boxes:yield from chunks(g.intersection(sh.box(*box)))
def mesh(g,precision=5):
    triangles=[]
    for p in chunks(g):
        rings=[p.exterior,*p.interiors]
        xy=np.concatenate([np.array(r.coords[:-1]) for r in rings])
        end=np.cumsum([len(r.coords)-1 for r in rings],dtype=np.uint32)
        ids=ear.triangulate_float64(xy,end).reshape(-1,3)
        triangles.extend(xy[ids].round(precision).tolist())
    tri=np.array(triangles)
    a,b=(tri[:,1]-tri[:,0]),(tri[:,2]-tri[:,0])
    area=(a[:,0]*b[:,1]-a[:,1]*b[:,0])/2
    assert area.min()>-.001 and abs(area.sum()-g.area)<.1,(area.min(),area.sum(),g.area)
    return tri[area>1e-6].tolist()

# Infill from each row of garage thresholds to the nearest carriageway.
# Retain a separate material, sharing the asphalt height at the join.
from shapely.ops import nearest_points
mays=sh.MultiLineString([r['points'] for r in town['roads'] if 'osRoad' in r])
# The road-side envelope includes the recessed entrances between pairs.
south=sh.Polygon(park['southEnvelope'])
coach=sh.union_all([plans[i] for i in range(9200000110,9200000124) if i in plans])
forecourts=[south]
for front in (park['southEnvelope'][:7],list(plans[9200000103].exterior.coords)[:4],
              list(plans[9200000105].exterior.coords)[:3]):
    for a,b in zip(front,front[1:]):
        c,d=[nearest_points(mays,sh.Point(pt))[0].coords[0] for pt in (b,a)]
        forecourts.append(sh.Polygon([a,b,c,d]))
drives=sh.union_all(forecourts).difference(road).difference(coach)
drives=sh.MultiPolygon([p for p in polys(drives) if p.area>.001])
assert len(list(polys(drives)))==3 and drives.intersection(walk).area<.001
assert all(drives.intersection(plans[b['id']]).area<.001 for b in crescent)
print('Garage forecourt area',round(drives.area,2))
# Mays Field, pale bound gravel with a narrow darker margin. Keep the two
# forks flush and clip the approaches exactly where the asphalt takes over.
pavilion=sh.Polygon(park['pavilion']['points'])
a,b=np.array(park['pavilion']['points'][:2])
u=(b-a)/np.linalg.norm(b-a)
n=np.array([-u[1],u[0]])
terrace=sh.LineString([a+u*2.7+n*2.8,b-u*2.7+n*2.8]).buffer(3.65,quad_segs=10)
links=[sh.LineString(r['points']).buffer(r['width']/2,quad_segs=8) for r in park['paths']]
garden=sh.union_all([terrace]+links).buffer(1.65,quad_segs=8).buffer(-1.65,quad_segs=8).simplify(.008)
solid=sh.union_all([pavilion,drives,road,walk])
margin=garden.difference(garden.buffer(-.095,quad_segs=6)).difference(solid.buffer(.025))
gravel=garden.difference(solid).difference(margin)
assert gravel.geom_type=='Polygon' and gravel.is_valid
assert all(not garden.intersects(p) for p in plans.values())
parkMesh=dict(gravel=mesh(gravel,7),margin=mesh(margin,7))
print('Park paths and terrace',round(gravel.area+margin.area,2),'m²')

# Join ordinary footways before offsetting the edging. This keeps junctions
# open and the edging continuous around turns. Keep the centre and bespoke
# bridge approaches separate. Surface tags are sparse outside the centre.
links=[sh.LineString(r['points']) for r in town['roads'] if r.get('pavedPath')]
envelope=sh.union_all([p.buffer(.9,quad_segs=5) for p in links],grid_size=.001)
envelope=envelope.intersection(domain).simplify(.008)
# Round the inside of junctions, avoiding sharp turf spikes at shallow forks.
envelope=envelope.buffer(.44,quad_segs=4).buffer(-.44,quad_segs=4).simplify(.009)
# The higher road and pavement surfaces cover the ends. Stop edging short
# of these joins so no strip crosses a flush exit. Clip all three layers
# against solid buildings, including any intrusions at the play perimeter.
curb=envelope.buffer(-.078,quad_segs=4)
core=envelope.buffer(-.102,quad_segs=4)
touch=road.union(walk).buffer(.04)
border=envelope.difference(curb).difference(touch)
joint=curb.difference(core).difference(touch)
solids=sh.union_all([p for p in plans.values() if p.intersects(envelope)])
bed=envelope.difference(sh.union_all([border,joint,solids]))
# Separate chunk cuts share long edges. Retain two more decimal places
# here to keep the cumulative rounding overlap below a square centimetre per km.
paths=dict(bed=mesh(bed,7),edge=mesh(border.difference(solids),7),joint=mesh(joint.difference(solids),7))
print('Footways',len(links),'length',round(sum(p.length for p in links)),'m, triangles',sum(map(len,paths.values())))

# Centre lines retain their phase across every vertex. Leave junction mouths
# and one-way links unpainted. The market has independent zigzag markings.
gaps=[central.buffer(1)]+[sh.Point(a["centre"]).buffer(4.5) for a in refuges]
for p,arms in joins.items():
    if len(arms)<3:continue
    if p in minis:gaps.append(sh.Point(p).buffer(7.7))
    elif any(a[2] for a in arms):gaps.append(sh.Point(p).buffer(6.2))
    elif sum(a[1]>4 for a in arms)>=3:gaps.append(sh.Point(p).buffer(4.6))
mask=sh.union_all(gaps)
sh.prepare(mask)
paint=[]
for line,w,t in motor:
    if w<6 or t.get('lane_markings')=='no' or t.get('junction')=='roundabout' or t.get('oneway')=='yes':continue
    for start in np.arange(.55,line.length-1.6,6):
        part=substring(line,start,min(start+2,line.length))
        if not mask.intersects(part) and domain.contains(part):paint.append(list(part.coords))

# Incoming traffic keeps left. A local +90 degree turn is clockwise on the map.
bars=[]
for p,arms in joins.items():
    ring=any(a[2] for a in arms)
    if not ring:continue
    for u,w,circle,one in arms:
        if circle or one or w<4:continue
        side=np.array([-u[1],u[0]])
        c=np.array(p)+u*5.15
        for offset in (.0,.34):
            for d in np.arange(.13,w/2-.38,.62):
                a=c+u*offset+side*d; b=a+side*.36
                bars.append([a.tolist(),b.tolist()])
valid=road.buffer(-.095).difference(central)
sh.prepare(valid)
paint=[np.round(a,4).tolist() for a in paint if valid.contains(sh.LineString(a))]
bars=[np.round(a,4).tolist() for a in bars if valid.contains(sh.LineString(a))]
print('Ways',len(motor),'minis',len(minis),'roundabout ways',len(circles),'road m²',round(road.area),'walk m²',round(walk.area))
print('Centre dashes',len(paint),'entry bars',len(bars),'edge metres',round(walk.length))
data=dict(paths=paths,park=parkMesh,drives=mesh(drives),passages=passages,road=mesh(road)+mesh(apron),walk=mesh(walk),walls=walls,kerbs=kerbs,paint=paint,bars=bars,
          refuges=refuges,minis=list(minis),source=list(minis.values()),attribution=town['attribution'])
print('Road triangles',len(data['road']),'walk triangles',len(data['walk']),'wall points',sum(map(len,walls)))


def mini_signs(streets):
    # Score the actual clipped kerb edges. A sign on the opposite side of a
    # one-way exit would face traffic that cannot approach the junction.
    road=sh.STRtree(sh.polygons(streets['road']))
    walk=sh.STRtree(sh.polygons(streets['walk']))
    walls=sh.STRtree(list(plans.values()))
    trees=sh.STRtree(sh.points(town['trees']+[p[:2] for p in survey['trees']]))
    def distance(index,points):
        return sh.distance(points,index.geometries.take(index.nearest(points)))
    signs=[]
    for p,node in minis.items():
        for r in town['roads']:
            pts=tuple(map(tuple,r['points']))
            if r['width']<3.5 or p not in pts:continue
            j=pts.index(p)
            tags=ways[pts]
            for step in (1,-1):
                if not 0<=j+step<len(pts):continue
                if tags.get('oneway')==('yes' if step==1 else '-1'):continue
                arm=sh.LineString(pts[j::step])
                # Sample the kerb on the incoming driver's left. The local
                # tangent can change between the entry line and the post.
                stations,offsets=np.meshgrid(np.arange(7.85,13.01,.1),np.arange(.32,1.53,.1))
                s=stations.ravel()
                def along(x):
                    return sh.get_coordinates(sh.line_interpolate_point(arm,x))
                outward=along(s+1.6)-along(s-1.6)
                outward/=np.linalg.norm(outward,axis=1)[:,None]
                left=outward[:,::-1]*[-1,1]
                posts=along(s)+left*(offsets.ravel()+r['width']/2)[:,None]
                points=sh.points(posts)
                setback=distance(road,points)
                room=distance(walls,points)
                clear=distance(trees,points)
                foot=distance(walk,points)
                ok=(setback>.32)&(room>1.12)&(clear>1.15)&(s<arm.length)
                if r['width']>4 and tags.get('sidewalk') not in ('left','right','no'):ok &= foot<.001
                # Keep the post and entry blocks out of the dropped kerb
                # and the island at East Street / King's Road.
                station=6.35
                for refuge in refuges:
                    delta=np.subtract(refuge['centre'],p)
                    if np.linalg.norm(delta)>20:continue
                    axis=np.array(refuge['axis'])
                    axis/=np.linalg.norm(axis)
                    offset=posts-refuge['centre']
                    ok &= (abs(offset@axis)>2.35)|(abs(offset@(axis[::-1]*[-1,1]))>7)
                    if arm.distance(sh.Point(refuge['centre']))<.1:
                        station=min(station,arm.project(sh.Point(refuge['centre']))-3.37)
                assert station>4
                score=abs(s-7.85)+7*abs(setback-.47)+np.maximum(0,1.7-room)*3
                assert ok.any(),(node,r['name'])
                best=np.argmin(np.where(ok,score,np.inf))
                # Diagram 1003.3, a 700 x 500 mm block on a metre pitch.
                # Follow the bend as far as the approach line. In particular
                # the western service road turns before the paint begins.
                line=arm.interpolate(station)
                axis=np.subtract(arm.interpolate(station+.5).coords[0],arm.interpolate(station-.5).coords[0])
                axis/=np.linalg.norm(axis)
                side=axis[::-1]*[-1,1]
                start=np.array(line.coords[0])+(-.08 if r['width']<4 else .055)*side
                marks=[]
                for i in range(int(r['width']/2+.25)):
                    a=start+i*side
                    b=a+.7*side
                    strip=sh.Polygon([a-.25*axis,b-.25*axis,b+.25*axis,a+.25*axis])
                    if valid.contains(strip):marks.append(np.round([a,b],4).tolist())
                assert len(marks)>=2,(node,r['name'])
                signs.append(dict(node=node,post=posts[best].round(4).tolist(),
                                  facing=outward[best].round(6).tolist(),marks=marks))
    return signs


data['miniSigns']=mini_signs(data)
with open('streets.json','w') as f:json.dump(data,f,separators=(',',':'))
