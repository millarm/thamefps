"""Compare the native Mercian Road exports to OS, EA and street photographs."""
import json
import numpy as np
import rasterio
import shapefile
import shapely as sh
from scipy import ndimage as ndi
from national_grid import registration
from check_windows import read

town=json.load(open('town.json'))
survey=json.load(open('survey.json'))
lon,lat=town['origin']
tx=registration()
east,north=tx.transform(lon,lat)
layer='build/os.zip/OS OpenMap Local (ESRI Shape File) SP/data/SP_Building.shp'
features=['9C3DFC90-50A9-402C-A580-3B714A735BA5','96CF8670-769C-4EFC-80EC-6D2D45C45410',
          '4548685B-5843-441F-8B2E-47507241FB28']
refs={}
with shapefile.Reader(layer) as source:
    for record in source.iterShapeRecords(bbox=(east-1160,north+175,east-930,north+355)):
        if record.record['ID'] in features:
            a,b=tx.transform(*np.array(record.shape.points).T,direction='INVERSE')
            refs[record.record['ID']]=sh.Polygon(np.column_stack(((a-lon)*69060,(lat-b)*111260)))
plans=[sh.Polygon(p) for p in json.load(open('build/mercian-plans.json'))]
roofs=json.load(open('build/mercian-roofs.json'))
assert len(plans)==len(roofs)==8
model=sh.union_all(plans,grid_size=.00001)
assert model.is_valid and sh.Polygon(town['boundary']).contains(model)
assert abs(model.area-sum(p.area for p in plans))<.002
old=[sh.Polygon(b['points']).buffer(0) for b in town['buildings']+survey['buildings'] if b['id']!=9000000067]
print('Neighbour clearance',min(sh.distance(old,model)))
assert min(sh.distance(old,model))>.1
assert not sh.contains_xy(model,*np.asarray(survey['trees'])[:,:2].T).any()
uprn=(np.loadtxt('build/thame-points.csv',delimiter=',')[:,::-1]-[lon,lat])*[69060,-111260]
for key,start,count in zip(features,[0,2,3],[2,1,1]):
    ref=refs[key]
    pair=sh.union_all(plans[start:start+count] + ([plans[7]] if start==3 else []),grid_size=.00001)
    points=np.unique(uprn[sh.contains_xy(ref,*uprn.T)],axis=0)
    print(key[:8],'mapped, modelled, shared area and points',ref.area,pair.area,pair.intersection(ref).area,len(points))
    assert len(points)==count and sh.contains_xy(pair,*points.T).all()
    assert pair.geom_type=='Polygon' and pair.intersection(ref).area>ref.area*(.56 if start==3 else .74)
streets=json.load(open('streets.json'))
origin=np.array(refs[features[0]].exterior.coords[0])
for layer in ['walk','road']:
    faces=np.array(streets[layer])
    surface=sh.union_all(sh.polygons(faces[np.linalg.norm(faces[:,0]-origin,axis=1)<145]))
    print(layer,'shared area',model.intersection(surface).area,'clearance',model.distance(surface))
    assert model.distance(surface)>.01

with rasterio.open('build/surface.tif') as dsm:
    i,j=dsm.index(east-1120,north+325)
    z=dsm.read(1,window=rasterio.windows.Window(j,i,160,160))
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
for k,p in enumerate(plans):
    errors=compare(p.buffer(-.65),triangles)
    if len(errors):print(k,len(errors),np.percentile(errors,[50,90]).round(2))
assert len(all_errors)>205 and np.median(all_errors)<.08 and np.percentile(all_errors,90)<.36

# Compare the six lower windows across the pair in the fitted view.
# Search for neutral glass and pale frames against red masonry.
frame=read('build/mercian-photo.png')
assert frame.shape==(3,1020,1530)
offsets=[]
for x,y in [(106,145),(171,142),(221,154),(291,151),(101,213),(292,226)]:
    r,g,b=frame[:,y*3-76:y*3+76,x*3-75:x*3+75]
    mask=(b>r-7)&(g>r-8)&(b<170)&(b>30)
    labels,count=ndi.label(ndi.binary_closing(mask,iterations=5))
    assert count>0
    idx=np.argmax(np.bincount(labels.flatten())[1:])
    row,col=ndi.find_objects(labels)[idx]
    assert 77<col.stop-col.start<123 and 83<row.stop-row.start<137
    offsets.append(np.hypot((col.start+col.stop)/6-25,(row.start+row.stop)/6-76/3))
print('Window offsets at 510 pixels wide',np.round(offsets,1))
assert max(offsets)<11
