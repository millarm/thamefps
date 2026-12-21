"""Reproject the listing references and the separate OS court, then check EA roof returns."""
import json

import numpy as np
import rasterio
import shapefile
import shapely as sh
from scipy.ndimage import label, find_objects
from national_grid import registration
from check_windows import read


town=json.load(open('town.json'))
survey=json.load(open('survey.json'))
lon,lat=town['origin']
tx=registration()
east,north=tx.transform(lon,lat)
layer='build/os.zip/OS OpenMap Local (ESRI Shape File) SP/data/SP_Building.shp'
with shapefile.Reader(layer) as source:
    item,=[f for f in source.iterShapeRecords(bbox=(east-500,north+230,east-350,north+340))
           if f.record['ID']=='1869164B-7971-487D-93AD-0A9B6B2D1061']
a,b=tx.transform(*np.array(item.shape.points).T,direction='INVERSE')
reference=sh.Polygon(np.column_stack(((a-lon)*69060,(lat-b)*111260)))
plans=[sh.Polygon(p) for p in json.load(open('build/lodges.json'))]
assert len(plans)==8
for p,ref in zip(plans[:2],[(470172,206158),(470179,206163)]):
    assert len(p.exterior.coords)==9 and 8<p.area<9
    x,y=p.centroid.coords[0]
    position=tx.transform(lon+x/69060,lat-y/111260)
    delta=np.linalg.norm(np.array(position)-ref)
    print('Lodge and listing reference offset in metres',np.round(position,2),round(delta,2))
    assert delta<2

court=sh.union_all(plans[2:])
new=sh.union_all(plans)
assert sh.Polygon(town['boundary']).contains(new)
old=[sh.Polygon(b['points']).buffer(0) for b in town['buildings']+survey['buildings']]
assert min(sh.distance(old,new))>.3
assert not sh.contains_xy(new,*np.array(survey['trees'])[:,:2].T).any()
print('Court, OS and intersecting area in m²',*(round(x.area,2) for x in (court,reference,court.intersection(reference))))
gaps=sh.get_parts(reference.difference(court.buffer(1.5)))
assert sh.area(gaps).sum()<70 and sh.area(gaps).max()<40
streets=json.load(open('streets.json'))
# Reconstruct the approach direction from the actual long terrace edge.
a,b=np.asarray(plans[2].exterior.coords)[:2]
axis=(b-a)/np.linalg.norm(b-a)
assert abs(np.linalg.norm(b-a)-28.22)<.01
normal=axis[::-1]*[1,-1]
def route(x,d,end,far):
    return sh.LineString([a+axis*(s-68.96)+normal*(t-69.38) for s,t in [(x,d),(end,far)]])

for layer in ['walk','road']:
    faces=np.array(streets[layer])
    close=faces[np.linalg.norm(faces[:,0]-court.centroid.coords[0],axis=1)<125]
    surface=sh.union_all(sh.polygons(close))
    print(layer,'court and lodge clearances',*[round(p.distance(surface),3) for p in [court,*plans[:2]]])
    if layer=='road':
        assert surface.distance(new)>.8
        assert surface.intersection(route(128,29.88,142,29.88)).length>13.99
    else:
        assert surface.distance(court)>.25
        assert surface.intersection(route(65,67.87,89.8,68.4156)).length>24.8
        # The two strips round the corner onto Priest End at the far end.
        for d in [26.69,33.11]:
            assert surface.intersection(route(128,d,142,d)).length>12.75
        for p in plans[:2]:
            assert surface.intersection(p).area<2

# The trees above the gatehouses make the surface model unreliable there.
# Compare the six ranges only, taking the upper envelope at intersections.
with rasterio.open('build/surface.tif') as dsm:
    i,j=dsm.index(east-520,north+355)
    win=rasterio.windows.Window(j,i,165,155)
    z=dsm.read(1,window=win)
    rr,cc=np.indices(z.shape)
    a,b=tx.transform(dsm.transform.c+cc+j+.5,dsm.transform.f-rr-i-.5,direction='INVERSE')
xy=np.stack(((a-lon)*69060,(lat-b)*111260),axis=-1)
grid=np.array(survey['elevation']).reshape(-1,311)/100
roofs=json.load(open('build/lodges-roofs.json'))
assert len(roofs)==len(plans)
mask=sh.contains_xy(court.buffer(-.65),*xy.transpose(2,0,1))
points=xy[mask]
predicted=np.full(len(points),-np.inf)
for triangles in roofs[2:]:
    for tri in np.array(triangles):
        basis=tri[:,[0,2]]
        s,t=np.linalg.solve((basis[1:]-basis[0]).T,(points-basis[0]).T)
        inside=(s>=0)&(t>=0)&(s+t<=1)
        y=(1-s-t)*tri[0,1]+s*tri[1,1]+t*tri[2,1]
        predicted[inside]=np.maximum(predicted[inside],y[inside])
assert np.isfinite(predicted).all()
errors=abs(predicted+grid[110,155]-z[mask])
for k,p in enumerate(plans[2:]):
    e=errors[sh.contains_xy(p,*points.T)]
    print(k,len(e),'median and p90 roof error',np.percentile(e,[50,90]).round(2))
print('All court roof samples',len(errors),np.percentile(errors,[50,90]).round(2))
assert len(errors)>450 and np.median(errors)<.22 and np.percentile(errors,90)<.95

# Compare dimensionless proportions with the 2000 gatehouse photo on
# workhouses.org.uk/Thame/. Read the actual plank colour and finial silhouette.
for name in ['photo','left']:
    r,g,b=read(f'build/lodge-{name}.png')
    assert r.shape==(800,1200)
    components,_=label((b>r+22)&(b>g+13)&(r<80))
    row,col=max(find_objects(components),key=lambda obj:obj[0].stop-obj[0].start)
    assert col.start<600<col.stop and 680<row.stop<790
    top=np.flatnonzero((b-r)[:,597:604].mean(axis=1)<30)[0]
    assert 105<top<170
    door=row.stop-row.start
    proportion=door/(row.stop-top)
    print(name,'blue door pixels, fraction of threshold to finial',door,round(proportion,3))
    assert abs(proportion-98/233)<.07
