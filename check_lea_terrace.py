"""Compare the exported Cromwell Avenue terraces to OS, EA and street photographs."""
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
features=['BAA3B760-472B-4245-8D5C-8F1EA9822592','F97E82BB-B813-4EB4-8F91-F4802F9A0114',
          '0F6A7DB1-96B0-48AD-917B-78D5A475B66E']
refs={}
with shapefile.Reader(layer) as source:
    for record in source.iterShapeRecords(bbox=(east+790,north+100,east+900,north+230)):
        if record.record['ID'] in features:
            a,b=tx.transform(*np.array(record.shape.points).T,direction='INVERSE')
            refs[record.record['ID']]=sh.Polygon(np.column_stack(((a-lon)*69060,(lat-b)*111260)))
plans=[sh.Polygon(p) for p in json.load(open('build/lea-plans.json'))]
roofs=json.load(open('build/lea-roofs.json'))
assert len(plans)==len(roofs)==5
model=sh.union_all(plans,grid_size=.00001)
assert model.is_valid and sh.Polygon(town['boundary']).contains(model)
assert abs(model.area-sum(p.area for p in plans))<.002
old=[sh.Polygon(b['points']).buffer(0) for b in town['buildings']+survey['buildings'] if b['id'] not in (9000000470,9000000475)]
print('Neighbour clearance',min(sh.distance(old,model)))
assert min(sh.distance(old,model))>.1
assert not sh.contains_xy(model,*np.asarray(survey['trees'])[:,:2].T).any()
uprn=(np.loadtxt('build/thame-points.csv',delimiter=',')[:,::-1]-[lon,lat])*[69060,-111260]
for key,start,count in zip(features,[0,2,4],[3,2,4]):
    ref=refs[key]
    pair=sh.union_all(plans[start:start+2],grid_size=.00001)
    points=np.unique(uprn[sh.contains_xy(ref,*uprn.T)],axis=0)
    print(key[:8],'mapped, modelled, shared area and points',ref.area,pair.area,pair.intersection(ref).area,len(points))
    assert len(points)==count and sh.contains_xy(pair,*points.T).all()
    assert pair.geom_type=='Polygon' and pair.intersection(ref).area>ref.area*(.55 if start==2 else .75)
porches=[sh.Polygon(p) for p in json.load(open('build/lea-porches.json'))]
assert len(porches)==9
all_walls=sh.union_all(plans+porches,grid_size=.00001)
assert abs(all_walls.area-model.area-sum(p.area for p in porches))<.002
assert sh.Polygon(town['boundary']).contains(all_walls) and min(sh.distance(old,all_walls))>1.5
assert not sh.contains_xy(all_walls,*np.asarray(survey['trees'])[:,:2].T).any()
streets=json.load(open('streets.json'))
origin=np.array(refs[features[0]].exterior.coords[0])
for layer in ['walk','road']:
    faces=np.array(streets[layer])
    surface=sh.union_all(sh.polygons(faces[np.linalg.norm(faces[:,0]-origin,axis=1)<145]))
    print(layer,'shared area',all_walls.intersection(surface).area,'clearance',all_walls.distance(surface))
    assert all_walls.distance(surface)>.72

with rasterio.open('build/surface.tif') as dsm:
    i,j=dsm.index(east+775,north+210)
    z=dsm.read(1,window=rasterio.windows.Window(j,i,125,125))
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
assert len(all_errors)>235 and np.median(all_errors)<.04 and np.percentile(all_errors,90)<.12
# Locate four upper casements and one ground-floor window against
# the brickwork, using centres measured in the 800 x 531 listing image.
frame=read('build/lea-photo.png')
assert frame.shape==(3,1062,1600)
offsets=[]
for x,y in [(246,117),(244,325),(445,132),(601,143),(732,152)]:
    cx,cy=2*x,2*y
    left,right=max(0,cx-183),min(1600,cx+183)
    r,g,b=frame[:,cy-143:cy+143,left:right]
    mask=(b>r-7)&(g>r-8)&(b<170)&(b>30)
    labels,count=ndi.label(ndi.binary_closing(mask,iterations=6))
    assert count>0
    idx=np.argmax(np.bincount(labels.flatten())[1:])
    row,col=ndi.find_objects(labels)[idx]
    assert 115<col.stop-col.start<348 and 156<row.stop-row.start<265
    offsets.append(np.hypot((col.start+col.stop)/4+left/2-x,(row.start+row.stop)/4-71.5))
print('Window offsets at 800 pixels wide',np.round(offsets,1))
assert max(offsets)<13
