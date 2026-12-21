"""Measure the Park Street terrace and the open route under its roof."""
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
    bounds=(east+305,north-410,east+490,north-190)
    feature,=[r for r in source.iterShapeRecords(bbox=bounds)
              if r.record['ID']=='D692D835-DFF6-4530-B8BC-0AE525C91A20']
    a,b=tx.transform(*np.array(feature.shape.points).T,direction='INVERSE')
    ref=sh.Polygon(np.column_stack(((a-lon)*69060,(lat-b)*111260)))
plans=[sh.Polygon(p) for p in json.load(open('build/park-court-plans.json'))]
piers=[sh.Polygon(p) for p in json.load(open('build/park-court-solids.json'))]
assert len(plans)==22 and len(piers)==2
model=sh.union_all(plans,grid_size=.00001)
solid=sh.union_all(plans[:7]+piers+plans[8:],grid_size=.00001)
print('Projected area, OS area, overlap, covered passage',model.area,ref.area,model.intersection(ref).area,model.area-solid.area)
assert model.intersection(ref).area>460
assert abs(model.area-sum(p.area for p in plans))<.01
assert sh.Polygon(town['boundary']).contains(model)
old=[sh.Polygon(b['points']).buffer(0) for b in town['buildings']+survey['buildings'] if b['id']!=9000000836]
old.extend(sh.Polygon(p) for p in json.load(open('build/keys.json')))
print('Other building clearance',min(sh.distance(old,model)))
assert min(sh.distance(old,model))>.1
assert not sh.contains_xy(model,*np.asarray(survey['trees'])[:,:2].T).any()
drive,=[sh.LineString(r['points']) for r in town['roads'] if r['name']=='Park Court']
assert abs(solid.distance(drive)-1.75)<.001
streets=json.load(open('streets.json'))
for layer in ['road','walk']:
    faces=np.array(streets[layer])
    close=faces[np.linalg.norm(faces[:,0]-ref.centroid.coords[0],axis=1)<120]
    surface=sh.union_all(sh.polygons(close))
    print(layer,'encroachment',solid.intersection(surface).area)
    assert solid.intersection(surface).area<.05

with rasterio.open('build/surface.tif') as dsm:
    i,j=dsm.index(east+325,north-270)
    z=dsm.read(1,window=rasterio.windows.Window(j,i,160,160))
    rr,cc=np.indices(z.shape)
    a,b=tx.transform(dsm.transform.c+cc+j+.5,dsm.transform.f-rr-i-.5,direction='INVERSE')
xy=np.stack(((a-lon)*69060,(lat-b)*111260),axis=-1)
grid=np.array(survey['elevation']).reshape(-1,311)/100
roofs=json.load(open('build/park-court-roofs.json'))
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
assert len(all_errors)>600 and np.median(all_errors)<.45
assert np.percentile(all_errors,90)<1.2

previous,=[b for b in survey['buildings'] if b['id']==9000000836]
old_roof=json.load(open('roofs.json'))['9000000836']
vertices=np.array(old_roof['vertices'])[:,[0,2,1]]
vertices[:,1]+=height(np.mean(previous['points'],axis=0),grid)+old_roof['base']
before=vertices[np.array(old_roof['faces']).reshape(-1,3)]
court=sh.union_all(plans[16:],grid_size=.00001)
common=court.intersection(sh.Polygon(previous['points'])).buffer(-.65)
old_error=compare(common,before)
new_error=compare(common,triangles)
print('Courtyard sample count, mean difference before and after',len(old_error),old_error.mean(),new_error.mean())
assert new_error.mean()<old_error.mean()

# Compare the actual 2x render in the 690 x 463 reference frame. Locate
# the first dark tiles above each gable and the two bright window jambs.
garden=read('build/park-garden.png').mean(0)
assert garden.shape==(926,1380)
for x,y in [(171,72),(313,102),(535,143),(630,145)]:
    rows,cols=np.nonzero(garden[2*(y-34):2*(y+69),2*(x-26):2*(x+26)]<86)
    dx=np.median(cols[rows<rows.min()+4])/2-26
    dy=rows.min()/2-34
    print('Dormer',x,'offset in reference pixels',dx,dy)
    assert abs(dx)<9 and abs(dy)<35
for x in [171,310,424]:
    row=garden[562:626,2*(x-36):2*(x+36)].mean(0)
    bright=np.where(row>170)[0]
    dx=(bright.min()+bright.max())/4-36
    print('Opening',x,'centre offset',dx)
    assert abs(dx)<11
drive_view=read('build/drive-40409829.png').mean(0)
floor=drive_view[609:685,550:650]
exit_view=drive_view[390:510,540:660]
assert np.percentile(floor,12)>16 and exit_view.std()>12 and exit_view.mean()>floor.mean()+12
print('Park Court floor and exit brightness',round(floor.mean()),round(exit_view.mean()))
