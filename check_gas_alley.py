"""Check Gas Alley and the East Street terrace against mapping, survey and council photography."""
import json

import numpy as np
import rasterio
import shapefile
import shapely as sh
from scipy.ndimage import binary_closing, label
from national_grid import registration
from check_windows import read


town=json.load(open('town.json'))
survey=json.load(open('survey.json'))
lon,lat=town['origin']
tx=registration()
east,north=tx.transform(lon,lat)
layer='build/os.zip/OS OpenMap Local (ESRI Shape File) SP/data/SP_Building.shp'
with shapefile.Reader(layer) as source:
    item,=[f for f in source.iterShapeRecords(bbox=(east+305,north-410,east+490,north-190))
           if f.record['ID']=='34A647D9-03AD-4C32-844F-163F0DB0A8E9']
a,b=tx.transform(*np.array(item.shape.points).T,direction='INVERSE')
reference=sh.Polygon(np.column_stack(((a-lon)*69060,(lat-b)*111260)))
plans=[sh.Polygon(p) for p in json.load(open('build/east-street.json'))]
assert len(plans)==10

complex_plan=sh.union_all(plans,grid_size=0.00001)
assert sh.Polygon(town['boundary']).contains(complex_plan)
old=[sh.Polygon(b['points']).buffer(0) for b in town['buildings']+survey['buildings']]
separation=min(sh.distance(old,complex_plan))
print('Nearest existing building',round(separation,3))
assert separation>.2
# The native fit removes one classified crown at the western ridge.
trees=np.array(survey['trees'])[:,:2]
ridge,=trees[sh.contains_xy(complex_plan,*trees.T)]
assert plans[0].contains(sh.Point(ridge))
print('Modelled, OS and intersecting area in m²',*(round(x.area,2) for x in (complex_plan,reference,complex_plan.intersection(reference))))
remaining=sh.get_parts(reference.difference(complex_plan.buffer(1.5)))
print('Remaining areas',sh.area(remaining).round(2))
assert sh.area(remaining).sum()<60 and sh.area(remaining).max()<25
origin=np.asarray(reference.exterior.coords)[0]
u=reference.exterior.coords[1]-origin
u/=np.linalg.norm(u)
n=u[::-1]*[-1,1]
def at(x,d):
    return origin+x*u+d*n

coords=(np.loadtxt('build/thame-points.csv',delimiter=',')[:,::-1]-[lon,lat])*[69060,-111260]
for plan,count in zip(plans[:3],[10,2,1]):
    assert sh.contains_xy(plan,*coords.T).sum()==count
line=sh.LineString(next(r['points'] for r in town['roads'] if r['name']=='Gas Alley'))
assert line.length>118 and line.distance(complex_plan)>.95
print('Gas Alley minimum wall clearance from path axis',round(line.distance(complex_plan),2))
streets=json.load(open('streets.json'))
for layer in ['walk','road']:
    faces=np.array(streets[layer])
    close=faces[np.linalg.norm(faces[:,0]-origin,axis=1)<85]
    surface=sh.union_all(sh.polygons(close))
    print(layer,'minimum clearance',round(complex_plan.distance(surface),3))
    assert complex_plan.distance(surface)>.32
    if layer=='walk':
        route=sh.LineString([at(1.5,13.942),at(23.66,13.41),at(52.5,13.41)])
        assert surface.intersection(route).length>50.99
for key in ['bed','edge','joint']:
    triangles=sh.polygons(np.asarray(streets['paths'][key]))
    assert not sh.intersects(complex_plan,triangles).any()

# At intersecting roofs compare the highest structural plane with each EA cell.
with rasterio.open('build/surface.tif') as dsm:
    i,j=dsm.index(east+295,north-190)
    win=rasterio.windows.Window(j,i,165,155)
    z=dsm.read(1,window=win)
    rr,cc=np.indices(z.shape)
    a,b=tx.transform(dsm.transform.c+cc+j+.5,dsm.transform.f-rr-i-.5,direction='INVERSE')
xy=np.stack(((a-lon)*69060,(lat-b)*111260),axis=-1)
grid=np.array(survey['elevation']).reshape(-1,311)/100
roofs=json.load(open('build/east-street-roofs.json'))
assert len(roofs)==len(plans)
mask=sh.contains_xy(complex_plan.buffer(-.65),*xy.transpose(2,0,1))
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
print('All East Street roof samples',len(errors),np.percentile(errors,[50,90]).round(2))
assert len(errors)>420 and np.median(errors)<.13 and np.percentile(errors,90)<.59

# Visible pixels from the public 720 × 960 Thame Town Council photo.
# The same masks separate the blue steel door and dark enamel plaque in
# the game. Compare the centroids, allowing for partial occlusion by plants.
r,g,b=read('build/gas-photo.png')
assert r.shape==(960,720)
y,x=np.indices(r.shape)
blue=(b>r+27)&(b>g+15)&(y>290)&(y<452)&(x<422)&(r<80)
dark=(r<58)&(g<58)&(b<61)&(x<345)&(y>470)&(y<770)
for name,mask,reference_xy,area in [('garage',blue,[241.8,386.5],12121),('sign',dark,[140.9,595.9],21192)]:
    groups,_=label(binary_closing(mask,iterations=3))
    region=groups==1+np.bincount(groups.ravel())[1:].argmax()
    centre=np.array([x[region].mean(),y[region].mean()])
    delta=np.linalg.norm(centre-reference_xy)
    print(name,'projected centre, difference in pixels, area ratio',centre.round(1),round(delta,2),round(region.sum()/area,3))
    assert delta<32 and .69<region.sum()/area<1.38
