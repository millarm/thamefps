"""Compare the exported Sharman Beer Court and Poplars roofs to OS, EA and street photographs."""
import json
import numpy as np
import rasterio
import shapefile
import shapely as sh
from scipy import ndimage as ndi
from national_grid import registration
from check_windows import height, read

town=json.load(open('town.json'))
survey=json.load(open('survey.json'))
lon,lat=town['origin']
tx=registration()
east,north=tx.transform(lon,lat)
layer='build/os.zip/OS OpenMap Local (ESRI Shape File) SP/data/SP_Building.shp'
features=['F956B386-B24D-4A3B-8919-B77093993ABA','ED4C837E-ADBA-42E1-BAE2-5152AC567749',
          '396AA975-803F-4592-A413-EED8156B104E','A313C15C-72B9-4B66-B19F-78079600368D']
refs={}
with shapefile.Reader(layer) as source:
    for record in source.iterShapeRecords(bbox=(east-205,north-338,east+310,north-120)):
        if record.record['ID'] in features:
            a,b=tx.transform(*np.array(record.shape.points).T,direction='INVERSE')
            refs[record.record['ID']]=sh.Polygon(np.column_stack(((a-lon)*69060,(lat-b)*111260)))
plans=[sh.Polygon(p) for p in json.load(open('build/sharman-plans.json'))]
roofs=json.load(open('build/sharman-roofs.json'))
assert len(plans)==len(roofs)==15
model=sh.union_all(plans,grid_size=.00001)
assert model.is_valid and sh.Polygon(town['boundary']).contains(model)
assert abs(model.area-sum(p.area for p in plans))<.002
old=[sh.Polygon(b['points']).buffer(0) for b in town['buildings']+survey['buildings'] if b['id'] not in (9000001133,9000001207)]
print('Neighbour clearance',min(sh.distance(old,model)))
assert min(sh.distance(old,model))>7.4
assert not sh.contains_xy(model,*np.asarray(survey['trees'])[:,:2].T).any()
uprn=(np.loadtxt('build/thame-points.csv',delimiter=',')[:,::-1]-[lon,lat])*[69060,-111260]
for key,start,end,count in zip(features,[0,1,3,10],[1,3,10,11],[2,2,1,0]):
    ref=refs[key]
    pair=sh.union_all(plans[start:end]+(plans[11:] if start==3 else []),grid_size=.00001)
    points=np.unique(uprn[sh.contains_xy(ref,*uprn.T)],axis=0)
    print(key[:8],'mapped, modelled, shared area and points',ref.area,pair.area,pair.intersection(ref).area,len(points))
    assert len(points)==count and sh.contains_xy(pair,*points.T).all()
    assert pair.geom_type=='Polygon' and pair.intersection(ref).area>ref.area*(.89 if start==3 else .79)
streets=json.load(open('streets.json'))
for layer in ['walk','road']:
    faces=np.array(streets[layer])
    surface=sh.union_all(sh.polygons(faces[sh.contains_xy(model.buffer(20),*faces[:,0].T)]))
    print(layer,'shared area',model.intersection(surface).area,'clearance',model.distance(surface))
    assert model.distance(surface)>.22

with rasterio.open('build/surface.tif') as dsm:
    i,j=dsm.index(east-205,north-120)
    z=dsm.read(1,window=rasterio.windows.Window(j,i,525,230))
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

old=next(sh.Polygon(b['points']) for b in survey['buildings'] if b['id']==9000001133)
garden=sh.union_all(plans[3:10]+plans[11:],grid_size=.00001)
def at(x,d):
    return np.array([-133.77482087,264.25837222])+np.array([.20063363*x+.97966634*d,-.97966634*x+.20063363*d])
court=sh.Polygon([at(x,d) for x,d in [(27,-9.9),(51.8,-9.9),(51.8,10.2),(27,10.2)]])
print('Courtyard overlap before and after',old.intersection(court).area,garden.intersection(court).area)
assert 31<old.intersection(court).area<34 and garden.disjoint(court)
for name,area in [('pairs',sh.union_all(plans[:3])),('main',garden),('outbuilding',plans[10])]:
    errors=compare(area.buffer(-.65),triangles)
    print(name,len(errors),np.percentile(errors,[50,90]).round(3))
# Overhanging trees obscure the rear four metres in the EA surface.
shed=np.asarray(plans[10].exterior.coords)[:4]
rear=shed[[3,2]]-shed[:2]
front=sh.Polygon([*shed[:2],*(shed[:2]+rear*.66)[::-1]])
errors=compare(front.buffer(-.65),triangles)
print('Exposed roof',len(errors),np.percentile(errors,[50,90]).round(3))
assert len(errors)>=28 and np.percentile(errors,90)<.14
assert np.percentile(compare(sh.union_all(plans[:3]).buffer(-.65),triangles),90)<.12
assert np.median(compare(garden.buffer(-.65),triangles))<.25
# Compare the two versions on the same cells. The old generalised
# outline included part of the central lawn and missed two gable ends.
mesh=json.load(open('roofs.json'))['9000001133']
points=np.array(mesh['vertices'])[:,[0,2,1]]
points[:,1]+=height(np.mean(np.array(old.exterior.coords)[:-1],axis=0),grid)+mesh['base']
before=points[np.array(mesh['faces']).reshape(-1,3)]
shared=old.intersection(garden).buffer(-.65)
old_err=compare(shared,before)
new_err=compare(shared,triangles)
print('Common cells, old and new MAE, medians',len(old_err),old_err.mean(),new_err.mean(),np.median(old_err),np.median(new_err))
assert len(old_err)>975 and new_err.mean()<.68*old_err.mean() and np.median(new_err)<.26
# Locate the four openings between the dark brown frame edges in
# the perspective of the reference photograph for number 22.
frame=read('build/sharman-photo.png')
assert frame.shape==(3,1024,1536)
offsets=[]
for x,y in [(267,445),(482,457),(269,290),(478,213)]:
    cx,cy=round(1.5*x),round(1.5*y)
    r,g,b=frame[:,cy-147:cy+147,cx-102:cx+102]
    mask=(b>r-7)&(g>r-8)&(b<170)&(b>26)
    labels,count=ndi.label(ndi.binary_closing(mask,iterations=6))
    assert count>0
    idx=np.argmax(np.bincount(labels.flatten())[1:])
    row,col=ndi.find_objects(labels)[idx]
    assert 52<col.stop-col.start<134 and 112<row.stop-row.start<220
    offsets.append(np.hypot((col.start+col.stop)/3-68,(row.start+row.stop)/3-98))
print('Window offsets at 1024 pixels wide',np.round(offsets,1))
assert max(offsets)<36
