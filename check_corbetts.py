"""Cross-check both Corbetts Way rows against OS, EA and street photography."""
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
keys=['7971A12B-8074-4AD5-A8D4-F983AA6FA3F3','62B2A1BD-80BE-4040-8BD9-1C164883A2CC']
refs={}
with shapefile.Reader(layer) as source:
    bounds=(east-220,north-620,east+40,north-380)
    for record in source.iterShapeRecords(bbox=bounds):
        key=record.record['ID']
        if key in keys:
            a,b=tx.transform(*np.array(record.shape.points).T,direction='INVERSE')
            refs[key]=sh.Polygon(np.column_stack(((a-lon)*69060,(lat-b)*111260)))
plans=[sh.Polygon(p) for p in json.load(open('build/corbetts-plans.json'))]
assert len(plans)==3
model=sh.union_all(plans,grid_size=.00001)
assert abs(model.area-sum(p.area for p in plans))<.001
assert sh.Polygon(town['boundary']).contains(model)
for key in keys:
    ref=refs[key]
    print(key,'area, model overlap',ref.area,ref.intersection(model).area)
    assert ref.intersection(model).area>ref.area*.78
old=[sh.Polygon(b['points']).buffer(0) for b in town['buildings']+survey['buildings']]
print('Other building clearance',min(sh.distance(old,model)))
assert min(sh.distance(old,model))>4
assert not sh.contains_xy(model,*np.asarray(survey['trees'])[:,:2].T).any()
streets=json.load(open('streets.json'))
for layer in ['road','walk']:
    faces=np.array(streets[layer])
    close=faces[np.linalg.norm(faces[:,0]-model.centroid.coords[0],axis=1)<140]
    surface=sh.union_all(sh.polygons(close))
    print(layer,'clearance',model.distance(surface))
    print('individual', [round(p.distance(surface),3) for p in plans])
    if layer=='road':
        # The northern end faces a narrow service lane without a footway.
        assert plans[2].distance(surface)>.50
        assert min(p.distance(surface) for p in plans[:2])>.95
    else:
        assert model.distance(surface)>.14
    if layer=='walk':
        origin,u=np.array(refs[keys[0]].exterior.coords)[:2]
        u=u-origin
        u/=np.linalg.norm(u)
        n=u[::-1]*[-1,1]
        # Check the whole line on the narrowed pavement, including both tapers.
        axis=sh.LineString([origin+25.79*u+d*n for d in (-4,12.5)])
        assert surface.covers(axis.buffer(.32))

with rasterio.open('build/surface.tif') as dsm:
    i,j=dsm.index(east-170,north-400)
    z=dsm.read(1,window=rasterio.windows.Window(j,i,160,160))
    rr,cc=np.indices(z.shape)
    a,b=tx.transform(dsm.transform.c+cc+j+.5,dsm.transform.f-rr-i-.5,direction='INVERSE')
xy=np.stack(((a-lon)*69060,(lat-b)*111260),axis=-1)
grid=np.array(survey['elevation']).reshape(-1,311)/100
roofs=json.load(open('build/corbetts-roofs.json'))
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
assert len(all_errors)>280 and np.median(all_errors)<.17
assert np.percentile(all_errors,90)<.5

# Compare exported roof points with the fitted 800 x 522 frontage
# photograph. Positive yaw rotates from the garden axis to screen right.
eye=origin+9.808*u-15.098*n
forward=(12.544-9.808)*u+15.098*n
forward/=np.linalg.norm(forward)
right=forward[::-1]*[-1,1]
pitch=.2092
focal=261/np.tan(np.deg2rad(56.304)/2)
eye_y=height(eye,grid)+1.35
vertices=triangles.reshape(-1,3)
def project(x,d):
    point=origin+u*x+n*d
    dist=np.linalg.norm(vertices[:,[0,2]]-point,axis=1)
    assert dist.min()<.001
    rise=vertices[dist.argmin(),1]-eye_y
    depth=(point-eye).dot(forward)
    screen=np.array([(point-eye).dot(right),np.sin(pitch)*depth-np.cos(pitch)*rise])
    return np.array([400,261])+screen*focal/(np.cos(pitch)*depth+np.sin(pitch)*rise)

corners=np.array([project(x,-.94) for x in [20.385,23.21,17.56,25.19]])
photo=np.array([[183,94],[85,209],[254,196],[28,213]])
print('Cross gable and end eave in photo pixels',corners.round(1))
errors=np.linalg.norm(corners-photo,axis=1)
print('Offsets',errors.round(1))
assert max(errors)<26

# Compare visible silhouettes with the 800 x 522 photograph. The rendered
# fascia extends above the structural ridge tested above.
frame=read('build/corbetts-photo.png')
assert frame.shape==(3,1044,1600)
grey=frame.mean(0)
def apex(left,right,top,bottom,threshold):
    y,x=np.where(grey[top*2:bottom*2,left*2:right*2]<threshold)
    assert len(y)>0
    return [left+np.median(x[y<=y.min()+4])/2,top+y.min()/2]

tips=np.array([apex(145,219,60,136,80),apex(405,451,112,146,128),apex(488,535,112,146,128)])
print('Rendered gable and dormer tips',tips)
assert np.all(np.linalg.norm(tips-[[183,94],[431,141],[509,137]],axis=1)<12)
profile=grey[680:790,750:1160].mean(0)
edges=np.flatnonzero(np.diff(np.r_[False,profile<42,False])).reshape(-1,2)
shutters=np.array([(a+b)/4+375 for a,b in edges if b-a>100])
print('Rendered central garage centres',shutters)
assert len(shutters)==2 and max(abs(shutters-[431,525]))<8

# A low canopy can hide the entries even when the footprint and trunk pass.
red,green,blue=frame.astype(float)
leaf=(green>red*1.12)&(green>blue*1.25)
for x in [65,278,689]:
    strip=leaf[:,2*(x-26):2*(x+26)]
    assert strip[556:628].mean()>.6
    assert strip[736:800].mean()<.08
