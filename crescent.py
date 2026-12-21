"""Rebuild Mays Field from OS OpenMap Local SP before running map.py."""
import json
import numpy as np
import mapbox_earcut as ear
import shapefile
import shapely as sh
from shapely.geometry.polygon import orient
from pyproj.enums import TransformDirection
from national_grid import registration

town=json.load(open('town.json'))
lon,lat=town['origin']
tx=registration()
x,y=tx.transform(lon,lat)
def features(layer):
    path='build/os.zip/OS OpenMap Local (ESRI Shape File) SP/data/SP_'+layer+'.shp'
    with shapefile.Reader(path) as src:
        for f in src.iterShapeRecords(bbox=(x+80,y-430,x+270,y-300)):
            a,b=tx.transform(*np.array(f.shape.points).T,direction=TransformDirection.INVERSE)
            pts=np.column_stack(((a-lon)*69060,(lat-b)*111260)).round(2)
            yield f.record,np.split(pts,list(f.shape.parts)[1:])

axes={r['ID']:p.tolist() for r,[p] in features('Road') if r['DISTNAME']=='Mays Field'}
entry,east,west=[axes[k] for k in ('323AD292-B26A-4CF9-AAA9-FC7B41B498A8',
    '7AE52B80-F150-4A81-9000-A005DEBDD38D','566E0C8D-44DA-4BB7-9EC3-9F226448E823')]
assert len(axes)==3 and entry[-1]==east[0]==west[0]
elms=sh.union_all([sh.LineString(r['points']) for r in town['roads'] if r['name']=='Elms Road'])
from shapely.ops import nearest_points
join=nearest_points(elms,sh.Point(entry[0]))[0]
# Follow the OS nodes except where the generalised chords clip buildings.
routes=[[[round(join.x,2),round(join.y,2)]]+entry,
        [east[0],[190,397.8],*east[1:]], [*west[:2],[107.9,336.2],west[-1]]]
roads=[dict(name='Mays Field',width=4.2,points=p,osRoad=k) for p,k in zip(routes,
       [next(k for k in axes if axes[k]==a) for a in (entry,east,west)])]
network=sh.MultiLineString(routes)
assert sh.Polygon(town['boundary']).covers(network.buffer(2.1))
for r in roads:
    diff=sh.LineString(r['points']).hausdorff_distance(sh.LineString(axes[r['osRoad']]))
    print('Axis length, max offset',round(sh.LineString(r['points']).length,2),round(diff,2))
    assert diff<4

# Cut through the private courtyards so that the street garages and taller
# park ranges have separate solid outlines, leaving the open voids intact.
ids=['69393E3B-6923-4BAA-9E02-56C0E5BE9286','980ADDDD-9CC7-4944-BC69-47DA19E02E6A',
     '29051DEF-7554-4AB0-A8DB-269DE1BE88DF']
plans={r['ID']:sh.Polygon(a[0],a[1:]) for r,a in features('Building') if r['ID'] in ids}
cut=sh.Point(178.5,326.5).buffer(56.7,quad_segs=12)
blocks=[]
for key in ids:
    poly=plans[key]
    print(key,'clearance',round(poly.distance(network),2))
    assert poly.is_valid and poly.distance(network)>2.1
    parts=[]
    for shape,height in [(poly.intersection(cut),9.65),(poly.difference(cut),3.24)]:
        for piece in sh.get_parts(shape):
            assert not piece.interiors and piece.area>1
            pts=np.array(orient(piece,sign=-1).exterior.coords[:-1]).round(4)
            faces=ear.triangulate_float64(pts,np.array([len(pts)],dtype=np.uint32))
            assert abs(sum(sh.Polygon(pts[f]).area for f in faces.reshape(-1,3))-piece.area)<.01
            parts.append(sh.Polygon(pts))
            blocks.append(dict(id=9200000100+len(blocks),name='The Crescent',osBuilding=key,
                               height=height,points=pts.tolist(),faces=faces.tolist()))
    assert sh.union_all(parts).symmetric_difference(poly).area<.01
# The south OS outline includes the entrance courts. Keep the three inner
# edges and separate the pairs of coach houses seen in the roof photograph.
south=blocks.pop(1)
p=np.array(south['points'])
assert south['id']==9200000101 and len(p)==23
front=sh.LineString(p[:7])
def station(t):
    return np.array(front.interpolate(t).coords[0]).round(4)
def block(key,pts,h):
    pts=np.round(pts,4)
    shape=sh.Polygon(pts)
    assert shape.is_valid and not shape.exterior.is_ccw
    faces=ear.triangulate_float64(pts,np.array([len(pts)],dtype=np.uint32))
    assert abs(sum(sh.Polygon(pts[t]).area for t in faces.reshape(-1,3))-shape.area)<.001
    blocks.append(dict(id=key,name='The Crescent',osBuilding=ids[0],
                       height=h,points=pts.tolist(),faces=faces.tolist()))
    return pts

pairs=[]
for i,(l,r,j) in enumerate([(3.95,18.05,19),(26.87,40.93,15),(49.18,63.14,10)]):
    a,b=station(l),station(r)
    c,d=p[j-1],p[j]
    # The green-roofed links meet the sides near the rear wall.
    pairs.append(block(9200000110+i,[a,b,.1*b+.9*c,c,d,.1*a+.9*d],5.94))
westPair,middlePair,eastPair=pairs
links=[[p[22]*.53+p[0]*.47,westPair[5],westPair[4],*p[20:]],
       [westPair[2],middlePair[5],middlePair[4],p[16],p[17],westPair[3]],
       [middlePair[2],eastPair[5],eastPair[4],p[11],p[12],p[13],middlePair[3]],
       [eastPair[2],p[6]*.47+p[7]*.53,p[7],p[8],eastPair[3]]]
for i,plan in enumerate(links):
    block(9200000120+i,plan,3.04)
former=sh.Polygon(p)
current=sh.union_all([sh.Polygon(b['points']) for b in blocks[-7:]])
assert current.difference(former).area<.002
courts=former.difference(current)
print('Garage recesses and thresholds',round(courts.area,3),'m²')
assert all(current.covers(sh.LineString([p[j],p[j-1]])) for j in (19,15,10))

# Similarity fit to eight corners in the 960 x 540 park overview (see README).
# Use the end walls as controls, independent of the grass and path boundaries.
image=np.array([[142,37],[66,387],[290,121],[232,356],[477,60],[616,94],[282,418],[381,498]])
corners=[(0,7),(0,1),(0,8),(0,0),(2,2),(2,12),(1,5),(1,0)]
ground=np.array([plans[ids[i]].exterior.coords[j] for i,j in corners])
def complex_xy(points):
    return np.asarray(points)@np.array([1,1j])
matrix=np.column_stack([complex_xy(image),np.ones(len(image))])
scale,base=np.linalg.lstsq(matrix,complex_xy(ground),rcond=None)[0]
residual=np.abs(matrix@[scale,base]-complex_xy(ground))
print('Park registration, metres per pixel, RMS and worst control error',
      abs(scale),np.sqrt(np.mean(residual**2)),max(residual))
assert max(residual)<4.5
def register(points):
    coords=complex_xy(points)*scale+base
    return np.column_stack([coords.real,coords.imag])
# Mays Field road nodes anchor the two approaches. Interpolate gently
# curving path sections through the measured stations without corner cuts.
hub,split=register([[476,286],[658,259]])
def path(key,start,stations,end,width):
    points=np.vstack([start,register(stations),end])
    axis=np.vstack([2*points[0]-points[1],points,2*points[-1]-points[-2]])
    line=[]
    for a,b,c,d in zip(axis,axis[1:],axis[2:],axis[3:]):
        steps=int(np.ceil(np.linalg.norm(c-b)/1.8))
        for t in np.arange(steps)/steps:
            line.append(b+0.5*t*((c-a)+t*((2*a-5*b+4*c-d)+t*(3*(b-c)+d-a))))
    return dict(name='',parkWalk=key,points=np.round(line+[points[-1]],3).tolist(),width=width)
paths=[
    path('west',entry[-1],[[186,0],[270,81],[389,200],[446,254]],hub,2.1),
    path('east',east[2],[[191,418],[300,373],[403,320]],hub,2.1),
    path('lawn',hub,[[529,273],[570,266],[622,260]],split,2.1),
    path('north',split,[[694,264],[735,282],[765,309]],register([[797,344]])[0],2.1),
    path('terrace',split,[[683,246],[721,212]],register([[748,195]])[0],2.3)]
# Low flat roof by the paved turning head. Rectify the four corners to
# keep the glass frontage square despite the oblique aerial perspective.
left,right=register([[754,170],[807,232]])
u=(right-left)/np.linalg.norm(right-left)
depth=8.12*np.array([u[1],-u[0]])
pavilion=dict(id=9200000107,name='Crescent pavilion',height=3.36,faces=[0,2,1,0,3,2],
              points=np.round([left,right,right+depth,left+depth],3).tolist())
print('Park routes',[(r['parkWalk'],round(sh.LineString(r['points']).length,2)) for r in paths])
with open('crescent.json','w') as f:
    json.dump(dict(roads=roads,blocks=blocks,paths=paths,pavilion=pavilion,southEnvelope=p.tolist(),attribution='Contains OS data © Crown copyright and database right 2026'),f,indent=2)
