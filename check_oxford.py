"""Reproject the Oxford House site from OS coordinates and check actual roof triangles."""
import json

import numpy as np
import rasterio
import shapefile
import shapely as sh
from national_grid import registration
from check_windows import height, read

town=json.load(open('town.json'))
survey=json.load(open('survey.json'))
lon,lat=town['origin']
tx=registration()
east,north=tx.transform(lon,lat)
layer='build/os.zip/OS OpenMap Local (ESRI Shape File) SP/data/SP_Building.shp'
with shapefile.Reader(layer) as source:
    item,=[f for f in source.iterShapeRecords(bbox=(east-620,north+120,east-370,north+450))
           if f.record['ID']=='4B2537A2-0B8F-44EC-BADE-29EF6BDC6029']
a,b=tx.transform(*np.array(item.shape.points).T,direction='INVERSE')
outline=np.column_stack(((a-lon)*69060,(lat-b)*111260))
origin=outline[1]
u=outline[0]-origin
assert 33.9<np.linalg.norm(u)<34.1
u/=np.linalg.norm(u)
n=u[::-1]*[1,-1]
def at(x,d):
    return origin+x*u+d*n

reference=sh.Polygon(outline)
plan=np.array(json.load(open('build/oxford.json')))
new=sh.Polygon(plan)
assert len(plan)==26 and new.is_valid and sh.Polygon(town['boundary']).contains(new)
assert np.linalg.norm(plan[0]-at(-18.65,10.65))<.001
assert np.linalg.norm(plan[11]-at(27.77,-.03))<.001
old=[sh.Polygon(b['points']).buffer(0) for b in town['buildings']+survey['buildings']]
old.extend(sh.Polygon(p) for p in json.load(open('build/college.json')))
assert min(sh.distance(old,new))>.3
assert not sh.contains_xy(new,*np.array(survey['trees'])[:,:2].T).any()
print('Modelled, OS and intersecting area in m²',*(round(x.area,2) for x in (new,reference,new.intersection(reference))))
streets=json.load(open('streets.json'))
for layer in ['walk','road']:
    faces=np.array(streets[layer])
    close=faces[np.linalg.norm(faces[:,0]-at(8,15),axis=1)<85]
    separation=sh.distance(new,sh.polygons(close)).min()
    print(layer,'minimum wall clearance',round(separation,2))
    assert separation>.45
    if layer=='walk':
        path=sh.LineString([at(x,-8.42-.017*x) for x in [-20,36]])
        assert sh.union_all(sh.polygons(close)).covers(path)
        stop,=[s for s in json.load(open('stops.json')) if s['code']=='340001657OUT']
        clearance=path.distance(sh.Point(stop['p']))
        print('Route to bus stop post centre',round(clearance,3))
        assert clearance>.5

with rasterio.open('build/ground.tif') as dtm,rasterio.open('build/surface.tif') as dsm:
    i,j=dtm.index(east-580,north+270)
    win=rasterio.windows.Window(j,i,160,140)
    z=dsm.read(1,window=win)
    rr,cc=np.indices(z.shape)
    a,b=tx.transform(dtm.transform.c+cc+j+.5,dtm.transform.f-rr-i-.5,direction='INVERSE')
xy=np.stack(((a-lon)*69060,(lat-b)*111260),axis=-1)
grid=np.array(survey['elevation']).reshape(-1,311)/100
triangles=np.array(json.load(open('build/oxford-roofs.json')))
mask=sh.contains_xy(new.buffer(-.65),xy[:,:,0],xy[:,:,1])
points=xy[mask]
predicted=np.full(len(points),np.nan)
projected=[]
for tri in triangles:
    basis=tri[:,[0,2]]
    matrix=(basis[1:]-basis[0]).T
    if abs(np.linalg.det(matrix))<1e-6:
        continue  # vertical cheeks beside stair towers
    projected.append(sh.Polygon(basis))
    s,t=np.linalg.solve(matrix,(points-basis[0]).T)
    inside=(s>=0)&(t>=0)&(s+t<=1)
    predicted[inside]=((1-s-t)*tri[0,1]+s*tri[1,1]+t*tri[2,1])[inside]
assert new.symmetric_difference(sh.union_all(projected)).area<.001
assert abs(new.area-sum(p.area for p in projected))<.001
assert np.isfinite(predicted).all()
errors=abs(predicted+grid[110,155]-z[mask])
print('Roof samples',len(errors),'median and p90 error',np.percentile(errors,[50,90]).round(3))
assert len(errors)>780 and np.median(errors)<.38 and np.percentile(errors,90)<.98

# Camera fitted against the agent's aerial photograph, scaled to 1100 x 733.
# Compare the two upper corners of each stair and the main dormer eaves.
eye=at(.657,-93.804)
forward=at(3.335,0)-eye
forward/=np.linalg.norm(forward)
right=forward[::-1]*[-1,1]
pitch=-.42853
focal=400/np.tan(np.deg2rad(33.6872)/2)
base=height(plan.mean(axis=0),grid)
def pixel(p,h):
    side=(p-eye)@right
    distance=(p-eye)@forward
    dy=base+h-height(eye,grid)-49.703
    scale=focal/(distance*np.cos(pitch)+dy*np.sin(pitch))
    return np.array([600+side*scale,400+(distance*np.sin(pitch)-dy*np.cos(pitch))*scale])
keys=[2,3,6,7,10,11]
ref=np.array([[389,334],[453,334],[515,416],[658,416],[766,365],[831,365]])
render=np.array([pixel(plan[k],6.72 if k in [6,7] else 9.14) for k in keys])
delta=np.linalg.norm(render*[1100/1200,733/800]-ref,axis=1)
print('Aerial eaves deviations in reference pixels',delta.round(1))
assert max(delta)<18
view=read('build/oxford-photo.png')
assert view.shape==(3,800,1200)
for k in [2,10]:
    p=(plan[k]+plan[k+1])/2
    x,y=np.rint(pixel(p,4.91)).astype(int)
    # Slate-blue glazing and orange brick can have the same luminance.
    # A blank bronze backing at long distance has more red than blue.
    pane=view[:,y-6:y+6,x-12:x+12].mean(axis=(1,2))
    brick=view[:,y-6:y+6,x+22:x+27].mean(axis=(1,2))
    print('Tower',k,'glass and brick RGB',pane.round(),brick.round())
    assert brick[0]-brick[2]>35 and pane[2]>pane[0]
for name in ['court','street','door']:
    shot=read(f'build/oxford-{name}.png')
    r,g,b=shot[:,140:660,240:960]
    wall=(r>g+18)&(r>b+28)
    print(name,'brick pixels in central crop',wall.sum())
    assert wall.mean()>.05
