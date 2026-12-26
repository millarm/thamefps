"""Compare Seymour Court with OS mapping, EA elevations and the 2018 street photograph."""
import json

import numpy as np
import rasterio
import shapefile
import shapely as sh
from scipy.ndimage import median_filter
from national_grid import registration
from check_windows import read


town=json.load(open('town.json'))
survey=json.load(open('survey.json'))
lon,lat=town['origin']
tx=registration()
east,north=tx.transform(lon,lat)
layer='build/os.zip/OS OpenMap Local (ESRI Shape File) SP/data/SP_Building.shp'
with shapefile.Reader(layer) as source:
    item,=[f for f in source.iterShapeRecords(bbox=(east+430,north-580,east+580,north-430))
           if f.record['ID']=='5B2E891D-5A13-42D6-9AE5-F573D57FCF8F']
a,b=tx.transform(*np.array(item.shape.points).T,direction='INVERSE')
reference=sh.Polygon(np.column_stack(((a-lon)*69060,(lat-b)*111260)))
plans=[sh.Polygon(p) for p in json.load(open('build/seymour.json'))]
assert len(plans)==9

court=sh.union_all(plans)
assert sh.Polygon(town['boundary']).contains(court)
old=[sh.Polygon(b['points']).buffer(0) for b in town['buildings']+survey['buildings']]
separation=min(sh.distance(old,court))
print('Nearest existing building',round(separation,3))
assert separation>.2
assert not sh.contains_xy(court,*np.array(survey['trees'])[:,:2].T).any()
print('Modelled, OS and intersecting area in m²',*(round(x.area,2) for x in (court,reference,court.intersection(reference))))
assert reference.difference(court.buffer(1.5)).area<8
origin=np.asarray(reference.exterior.coords)[0]
u=reference.exterior.coords[1]-origin
u/=np.linalg.norm(u)
n=u[::-1]*[-1,1]
def at(x,d):
    return origin+x*u+d*n

streets=json.load(open('streets.json'))
for layer in ['walk','road']:
    faces=np.array(streets[layer])
    close=faces[np.linalg.norm(faces[:,0]-origin,axis=1)<85]
    surface=sh.union_all(sh.polygons(close))
    print(layer,'minimum clearance',round(court.distance(surface),3))
    assert court.distance(surface)>.32
    if layer=='walk':
        assert surface.intersection(sh.LineString([at(1,-2.46),at(32,-2.46)])).length>30.8
    else:
        assert surface.intersection(sh.LineString([at(34.15,-2),at(35.44,19.5)])).length>18
# At intersecting roofs compare the highest structural plane with each EA cell.
with rasterio.open('build/surface.tif') as dsm:
    i,j=dsm.index(east+430,north-460)
    win=rasterio.windows.Window(j,i,165,155)
    z=dsm.read(1,window=win)
    rr,cc=np.indices(z.shape)
    a,b=tx.transform(dsm.transform.c+cc+j+.5,dsm.transform.f-rr-i-.5,direction='INVERSE')
xy=np.stack(((a-lon)*69060,(lat-b)*111260),axis=-1)
grid=np.array(survey['elevation']).reshape(-1,311)/100
roofs=json.load(open('build/seymour-roofs.json'))
assert len(roofs)==len(plans)
mask=sh.contains_xy(court.buffer(-.65),*xy.transpose(2,0,1))
points=xy[mask]
predicted=np.full(len(points),-np.inf)
for triangles in roofs:
    for tri in np.array(triangles):
        basis=tri[:,[0,2]]
        s,t=np.linalg.solve((basis[1:]-basis[0]).T,(points-basis[0]).T)
        inside=(s>=0)&(t>=0)&(s+t<=1)
        y=(1-s-t)*tri[0,1]+s*tri[1,1]+t*tri[2,1]
        predicted[inside]=np.maximum(predicted[inside],y[inside])
assert np.isfinite(predicted).all()
errors=abs(predicted+grid[110,155]-z[mask])
for k,p in enumerate(plans):
    e=errors[sh.contains_xy(p,*points.T)]
    print(k,len(e),'median and p90 roof error',np.percentile(e,[50,90]).round(2))
print('All court roof samples',len(errors),np.percentile(errors,[50,90]).round(2))
assert len(errors)>565 and np.median(errors)<.24 and np.percentile(errors,90)<.85

# Compare actual silhouettes in a 1160 x 507 view with four gable peaks
# measured on Beechcroft's SC-MiscExt-June18-013 at the same image width.
# The separate metal weather vane rises above the central gable.
r,g,b=read('build/seymour-photo.png')
assert r.shape==(507,1160)
sky=(b>r+15)&(b>g+5)&(b>143)
top=np.argmax(~median_filter(sky,size=(3,5)),axis=0)
deltas=[]
for x,y in [(168,139),(255,116),(565,101),(901,47)]:
    lo=x-35
    apex=lo+np.argmin(top[lo:x+35])
    deltas.append(np.hypot(apex-x,top[apex]-y))
    print('Street apex, reference and rendered',x,y,apex,top[apex])
assert max(deltas)<26
print('Street gable median and worst error in pixels',np.round([np.median(deltas),max(deltas)],2))

# A pane behind the outer gable triangle can still pass a ray test.
# Check for glass and frame colours where the brick used to hide them.
for name,centres in [('gate',[(200,152),(393,205),(540,242)]),
                     ('court',[(275,168),(394,180),(536,185),(734,186)])]:
    frame=read(f'build/seymour-{name}.png')
    for x,y in centres:
        crop=frame[:,y-10:y+10,x-10:x+10]
        assert np.mean(crop[2]>crop[0]-10)>.75,(name,x,y)
print('Verified seven exposed upper windows on Park Street and in the court')
