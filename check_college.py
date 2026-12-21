"""Reproject the Union site from OS coordinates and check actual roof triangles."""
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
    item,=[f for f in source.iterShapeRecords(bbox=(east-620,north+170,east-370,north+450))
           if f.record['ID']=='075E933E-8487-4CB1-8A6D-71440021F63D']
a,b=tx.transform(*np.array(item.shape.points).T,direction='INVERSE')
outline=np.column_stack(((a-lon)*69060,(lat-b)*111260))
origin=outline[1]
u=outline[0]-origin
assert 88<np.linalg.norm(u)<89
u/=np.linalg.norm(u)
n=u[::-1]*[1,-1]
def at(x,d):
    return origin+x*u+d*n

reference=sh.Polygon(outline)
plans=[sh.Polygon(p) for p in json.load(open('build/college.json'))]
assert len(plans)==16 and len(plans[0].exterior.coords)==9
assert np.linalg.norm(plans[0].centroid.coords[0]-at(61.775,30.15))<.001
new=sh.union_all(plans)
assert sh.Polygon(town['boundary']).contains(new)
assert abs(new.area-sum(p.area for p in plans))<.001
old=[sh.Polygon(b['points']).buffer(0) for b in town['buildings']+survey['buildings']]
assert min(sh.distance(old,new))>.3
assert not sh.contains_xy(new,*np.array(survey['trees'])[:,:2].T).any()
print('Modelled, OS and intersecting area in m²',*(round(x.area,2) for x in (new,reference,new.intersection(reference))))
streets=json.load(open('streets.json'))
for layer in ['walk','road']:
    faces=np.array(streets[layer])
    close=faces[np.linalg.norm(faces[:,0]-at(48,30),axis=1)<100]
    separation=sh.distance(new,sh.polygons(close)).min()
    print(layer,'minimum wall clearance',round(separation,2))
    assert separation>.3

with rasterio.open('build/ground.tif') as dtm,rasterio.open('build/surface.tif') as dsm:
    i,j=dtm.index(east-585,north+398)
    win=rasterio.windows.Window(j,i,190,195)
    z=dsm.read(1,window=win)
    rr,cc=np.indices(z.shape)
    a,b=tx.transform(dtm.transform.c+cc+j+.5,dtm.transform.f-rr-i-.5,direction='INVERSE')
xy=np.stack(((a-lon)*69060,(lat-b)*111260),axis=-1)
grid=np.array(survey['elevation']).reshape(-1,311)/100
errors=[]
roofs=json.load(open('build/college-roofs.json'))
assert len(roofs)==len(plans)
for k,(plan,triangles) in enumerate(zip(plans,roofs)):
    mask=sh.contains_xy(plan.buffer(-.7),xy[:,:,0],xy[:,:,1])
    points=xy[mask]
    predicted=np.full(len(points),np.nan)
    for tri in np.array(triangles):
        basis=tri[:,[0,2]]
        s,t=np.linalg.solve((basis[1:]-basis[0]).T,(points-basis[0]).T)
        inside=(s>=0)&(t>=0)&(s+t<=1)
        predicted[inside]=((1-s-t)*tri[0,1]+s*tri[1,1]+t*tri[2,1])[inside]
    assert len(predicted) and np.isfinite(predicted).all()
    error=abs(predicted+grid[110,155]-z[mask])
    print(k,len(error),'median and p90 roof error',np.percentile(error,[50,90]).round(2))
    errors.extend(error)
print('All roof samples',len(errors),np.percentile(errors,[50,90]).round(2))
assert len(errors)>880 and np.median(errors)<.25 and np.percentile(errors,90)<.75

# Compare the three openings on the approach and close up. At each
# predicted centre the door should be lighter than both glazed sashes.
base=height(at((86.6+91.42)/2,30.15),grid)
for name,station,rise,pitch,fov in [('photo',121,1.62,.044,43),('door',100,1.68,.092,57)]:
    frame=read(f'build/union-{name}.png')
    assert frame.shape==(3,800,1200)
    eye=height(at(station,30.15),grid)+rise
    focal=400/np.tan(np.deg2rad(fov)/2)
    dx=station-91.55
    def pixel(lateral,y):
        dy=base+y-eye
        scale=focal/(dx*np.cos(pitch)+dy*np.sin(pitch))
        return round(600+lateral*scale),round(400+(dx*np.sin(pitch)-dy*np.cos(pitch))*scale)
    brightness=[]
    for d in [-2.65,0,2.65]:
        x0,y0=pixel(d-.36,2.23)
        x1,y1=pixel(d+.36,.88)
        brightness.append(np.median(frame[:,y0:y1,x0:x1]))
    print(name,'window, door, window median levels',np.round(brightness))
    assert brightness[1]>max(brightness[::2])+25

# Compare relative dimensions with Halling's 690 x 460 reference view.
# The original camera pose is uncertain. Use the spacing of the window
# centres as the common scale and the threshold as the vertical origin.
view=read('build/union-photo.png')
red,green,blue=view[:,396:426].mean(axis=1)
centres=[]
for x in [509,691]:
    strip=np.arange(x-32,x+33)
    neutral=strip[(red[strip]-green[strip])<22]
    assert len(neutral)>20
    centres.append((neutral.min()+neutral.max())/2)
gap=centres[1]-centres[0]
# Avoid the finial and letterbox when finding the slate and threshold.
profile=view[:,:,591:596].mean(axis=(0,2))
top=250+np.flatnonzero(profile[250:300]<125)[0]
bottom=440+np.flatnonzero(profile[440:475]<114)[0]
ratios=np.array([gap/1200,(bottom-top)/gap])
observed=np.array([(405-303)/690,(248-139)/(405-303)])
print('Sash spacing/frame and roof height/spacing, render and reference',ratios.round(3),observed.round(3))
assert np.all(abs(ratios/observed-1)<.1)
