"""Audit the three Michaelis Road houses after --test --render."""
import json
import numpy as np
import rasterio
import shapefile
import shapely as sh
from national_grid import registration
from check_windows import read

town=json.load(open('town.json'))
survey=json.load(open('survey.json'))
lon,lat=town['origin']
tx=registration()
east,north=tx.transform(lon,lat)
layer='build/os.zip/OS OpenMap Local (ESRI Shape File) SP/data/SP_Building.shp'
with shapefile.Reader(layer) as source:
    bounds=(east-600,north+230,east-490,north+340)
    record,=[r for r in source.iterShapeRecords(bbox=bounds)
             if r.record['ID']=='C102ADA4-1389-4944-98C3-4B18F736E000']
    a,b=tx.transform(*np.array(record.shape.points).T,direction='INVERSE')
    outline=np.column_stack(((a-lon)*69060,(lat-b)*111260))
ref=sh.Polygon(outline)
plans=[sh.Polygon(p) for p in json.load(open('build/michaelis-plans.json'))]
assert len(plans)==5
model=sh.union_all(plans,grid_size=.00001)
print('Mapped, modelled and shared area',ref.area,model.area,ref.intersection(model).area)
assert model.geom_type=='Polygon' and model.is_valid and model.intersection(ref).area>ref.area*.95
assert sh.Polygon(town['boundary']).contains(model)
old=[sh.Polygon(b['points']).buffer(0) for b in town['buildings']+survey['buildings']]
assert min(sh.distance(old,model))>2
assert not sh.contains_xy(model,*np.asarray(survey['trees'])[:,:2].T).any()
uprn=(np.loadtxt('build/thame-points.csv',delimiter=',')[:,::-1]-[lon,lat])*[69060,-111260]
points=np.unique(uprn[sh.contains_xy(ref,*uprn.T)],axis=0)
print('Property points by ridge',[int(sh.contains_xy(p,*points.T).sum()) for p in plans])
assert [sh.contains_xy(p,*points.T).sum() for p in plans]==[1,0,1,1,0]
streets=json.load(open('streets.json'))
for layer in ['walk','road']:
    faces=np.array(streets[layer])
    surface=sh.union_all(sh.polygons(faces[np.linalg.norm(faces[:,0]-outline[0],axis=1)<85]))
    print(layer,'shared area',model.intersection(surface).area,'clearance',model.distance(surface))
    if layer=='road':
        assert model.distance(surface)>.26
    else:
        assert model.intersection(surface).area<.001

with rasterio.open('build/surface.tif') as dsm:
    i,j=dsm.index(east-580,north+325)
    z=dsm.read(1,window=rasterio.windows.Window(j,i,85,85))
    rr,cc=np.indices(z.shape)
    a,b=tx.transform(dsm.transform.c+cc+j+.5,dsm.transform.f-rr-i-.5,direction='INVERSE')
xy=np.stack(((a-lon)*69060,(lat-b)*111260),axis=-1)
grid=np.array(survey['elevation']).reshape(-1,311)/100
roofs=json.load(open('build/michaelis-roofs.json'))
assert len(roofs)==len(plans)

def compare(area,triangles):
    mask=sh.contains_xy(area,*xy.transpose(2,0,1))
    points=xy[mask]
    predicted=np.full(len(points),-np.inf)
    for tri in triangles:
        base=tri[:,[0,2]]
        s,t=np.linalg.solve((base[1:]-base[0]).T,(points-base[0]).T)
        inside=(s>=0)&(t>=0)&(s+t<=1)
        y=(1-s-t)*tri[0,1]+s*tri[1,1]+t*tri[2,1]
        predicted[inside]=np.maximum(predicted[inside],y[inside])
    assert np.isfinite(predicted).all()
    return abs(predicted-z[mask])

triangles=np.concatenate(roofs).reshape((-1,3,3))
triangles[:,:,1]+=grid[110,155]
area=model.buffer(-.65)
all_errors=compare(area,triangles)
print('All new roof samples',len(all_errors),np.percentile(all_errors,[50,90]).round(2))
for k,p in enumerate(plans):
    errors=compare(p.buffer(-.65),triangles)
    if len(errors):print(k,len(errors),np.percentile(errors,[50,90]).round(2))
assert len(all_errors)>110 and np.median(all_errors)<.22 and np.percentile(all_errors,90)<.62

# Window centres from the downhill photograph at 690 x 460. Locate
# blue-grey glazing inside each search window in the double-size render.
frame=read('build/michaelis-photo.png')
assert frame.shape==(3,920,1380)
offsets=[]
for x,y in [(222,165),(222,251),(315,263),(413,257),(462,265),(524,261),(573,213),(574,266)]:
    r,g,b=frame[:,2*y-34:2*y+34,2*x-46:2*x+46]
    row,col=np.where((r<157)&(b>r-8)&(g>r-7)&(b<165))
    assert len(col)>560,(x,y,len(col))
    offsets.append(np.hypot(np.median(col)/2-23,np.median(row)/2-17))
print('Window offsets at 690 pixels wide',np.round(offsets,1))
assert max(offsets)<10
