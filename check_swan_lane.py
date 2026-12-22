"""Check the service lane rows against OS buildings, OS Open UPRN and EA heights."""
import json
import numpy as np
import rasterio
import shapefile
import shapely as sh
from national_grid import registration
from check_windows import height

town=json.load(open('town.json'))
survey=json.load(open('survey.json'))
lon,lat=town['origin']
tx=registration()
east,north=tx.transform(lon,lat)
layer='build/os.zip/OS OpenMap Local (ESRI Shape File) SP/data/SP_Building.shp'
features=['0434962B-4E92-4B5E-8CA3-691EB197E59A','5A35FD29-2715-4A68-A7AD-42126B1D3822']
refs={}
with shapefile.Reader(layer) as source:
    for record in source.iterShapeRecords(bbox=(east+165,north-71,east+203,north-38)):
        if record.record['ID'] in features:
            a,b=tx.transform(*np.array(record.shape.points).T,direction='INVERSE')
            refs[record.record['ID']]=sh.Polygon(np.column_stack(((a-lon)*69060,(lat-b)*111260)))
plans=[sh.Polygon(p) for p in json.load(open('build/swan-lane-plans.json'))]
roofs=json.load(open('build/swan-lane-roofs.json'))
assert len(plans)==len(roofs)==6
model=sh.union_all(plans,grid_size=.00001)
assert model.is_valid and sh.Polygon(town['boundary']).contains(model)
assert abs(model.area-sum(p.area for p in plans))<.002
old=[sh.Polygon(b['points']).buffer(0) for b in town['buildings']+survey['buildings'] if b['id'] not in (9000001037,9000001039)]
print('Neighbour clearance',min(sh.distance(old,model)))
assert min(sh.distance(old,model))>.5
assert not sh.contains_xy(model,*np.asarray(survey['trees'])[:,:2].T).any()
uprn=(np.loadtxt('build/thame-points.csv',delimiter=',')[:,::-1]-[lon,lat])*[69060,-111260]
for i,key in enumerate(features):
    ref=refs[key]
    row=plans[i*3:i*3+3]
    points=np.unique(uprn[sh.contains_xy(ref,*uprn.T)],axis=0)
    assert len(points)==3
    for p in row:
        assert sh.contains_xy(p,*points.T).sum()==1
    area=sh.union_all(row,grid_size=.00001)
    print(key[:8],ref.area,area.area,area.intersection(ref).area)
    assert area.intersection(ref).area>.98*area.area and area.intersection(ref).area>.63*ref.area
streets=json.load(open('streets.json'))
for layer in ['walk','road']:
    faces=np.array(streets[layer])
    surface=sh.union_all(sh.polygons(faces[sh.contains_xy(model.buffer(90),*faces[:,0].T)]))
    print(layer,'shared area',model.intersection(surface).area,'clearance',model.distance(surface))
    assert model.distance(surface)>.22

with rasterio.open('build/surface.tif') as dsm:
    i,j=dsm.index(east+144,north-14)
    z=dsm.read(1,window=rasterio.windows.Window(j,i,75,68))
    rr,cc=np.indices(z.shape)
    a,b=tx.transform(dsm.transform.c+cc+j+.5,dsm.transform.f-rr-i-.5,direction='INVERSE')
xy=np.stack(((a-lon)*69060,(lat-b)*111260),axis=-1)
grid=np.array(survey['elevation']).reshape(-1,311)/100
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

assert len(all_errors)>150 and np.percentile(all_errors,90)<.28
# Count the high returns removed with the coarse corners. Neighbouring
# roofs can contaminate the outer half metre, so measure inside the gap.
for ref in refs.values():
    excluded=ref.difference(model).buffer(-.5)
    mask=sh.contains_xy(excluded,*xy.transpose(2,0,1))
    above=z[mask]-[height(p,grid) for p in xy[mask]]
    assert len(above)>=7 and np.median(above)<1.5
    print('Excluded corner samples and median height',len(above),np.median(above))
original=json.load(open('roofs.json'))
for i,key in enumerate([9000001037,9000001039]):
    mesh=original[str(key)]
    old=next(sh.Polygon(b['points']) for b in survey['buildings'] if b['id']==key)
    points=np.array(mesh['vertices'])[:,[0,2,1]]
    points[:,1]+=height(np.mean(np.array(old.exterior.coords)[:-1],axis=0),grid)+mesh['base']
    before=points[np.array(mesh['faces']).reshape(-1,3)]
    shared=old.intersection(model).buffer(-.65)
    a=compare(shared,before)
    b=compare(shared,triangles)
    print(key,len(a),'original and revised mean absolute errors, m',a.mean(),b.mean())
    assert len(a)>45 and b.mean()<.65*a.mean()
