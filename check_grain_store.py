"""Audit the Old Grain Store, its neighbour and their footway after --test --render."""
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
    bounds=(east+100,north-70,east+240,north+128)
    record,=[r for r in source.iterShapeRecords(bbox=bounds)
             if r.record['ID']=='8BF7A4F9-88A2-4AD7-8BB5-18C0FB16C378']
    a,b=tx.transform(*np.array(record.shape.points).T,direction='INVERSE')
    outline=np.column_stack(((a-lon)*69060,(lat-b)*111260))
ref=sh.Polygon(outline)
plans=[sh.Polygon(p) for p in json.load(open('build/grain-plans.json'))]
assert len(plans)==2
model=sh.union_all(plans,grid_size=.00001)
print('Mapped, modelled and shared area',ref.area,model.area,ref.intersection(model).area)
assert model.geom_type=='MultiPolygon' and model.is_valid and model.intersection(ref).area>ref.area*.78
assert sh.Polygon(town['boundary']).contains(model)
old=[sh.Polygon(b['points']).buffer(0) for b in town['buildings']+survey['buildings']]
assert min(sh.distance(old,model))>2
assert not sh.contains_xy(model,*np.asarray(survey['trees'])[:,:2].T).any()
uprn=(np.loadtxt('build/thame-points.csv',delimiter=',')[:,::-1]-[lon,lat])*[69060,-111260]
points=np.unique(uprn[sh.contains_xy(ref,*uprn.T)],axis=0)
print('Property points by ridge',[int(sh.contains_xy(p,*points.T).sum()) for p in plans])
assert [sh.contains_xy(p,*points.T).sum() for p in plans]==[8,2]
origin=outline[0]
u=outline[1]-origin
u/=np.linalg.norm(u)
n=u[::-1]*[-1,1]
def at(x,d):
    return origin+x*u+d*n
line=sh.LineString([at(.022,0),at(.022,4),at(-.63,6.04),at(-.63,26)])
streets=json.load(open('streets.json'))
for layer in ['walk','road']:
    faces=np.array(streets[layer])
    surface=sh.union_all(sh.polygons(faces[np.linalg.norm(faces[:,0]-origin,axis=1)<85]))
    print(layer,'shared area',model.intersection(surface).area,'clearance',model.distance(surface))
    if layer=='road':
        assert model.distance(surface)>1.20
    else:
        assert model.intersection(surface).area<.001 and surface.covers(line.buffer(.36))

with rasterio.open('build/surface.tif') as dsm:
    i,j=dsm.index(east+130,north+100)
    z=dsm.read(1,window=rasterio.windows.Window(j,i,85,85))
    rr,cc=np.indices(z.shape)
    a,b=tx.transform(dsm.transform.c+cc+j+.5,dsm.transform.f-rr-i-.5,direction='INVERSE')
xy=np.stack(((a-lon)*69060,(lat-b)*111260),axis=-1)
grid=np.array(survey['elevation']).reshape(-1,311)/100
roofs=json.load(open('build/grain-roofs.json'))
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
assert len(all_errors)>110 and np.median(all_errors)<.19 and np.percentile(all_errors,90)<.57

# Locate the twelve street windows in the actual 2x render. The muted
# glazing is darker and less red than the surrounding brickwork. Coordinates
# are in the 800 x 524 reference photograph, from north to south.
ref_windows=np.array([[171,346],[172,279],[171,215],[222,351],[220,276],[217,209],
                      [313,361],[313,277],[311,197],[388,372],[388,278],[386,186]])
frame=read('build/grain-photo.png')
assert frame.shape==(3,1048,1600)
red,green,blue=frame.astype(float)
glass=(blue>red-30)&(red<128)&(red>15)
centres=[]
for x,y in ref_windows:
    rows,cols=np.where(glass[2*y-42:2*y+42,2*x-40:2*x+40])
    assert len(rows)>600
    centres.append([x-20+np.median(cols)/2,y-21+np.median(rows)/2])
offsets=np.linalg.norm(centres-ref_windows,axis=1)
print('Street window centres, reference pixel offsets',offsets.round(2))
assert max(offsets)<7

# A solid collision-free path can still be visually obscured by leaves.
# Require shrubs on both sides while keeping the foot of the door visible.
yard=read('build/grain-yard.png')
assert yard.shape==(3,800,1200)
red,green,blue=yard.astype(float)
leaf=(green>red*1.14)&(green>blue*1.33)
left,door,right=[leaf[630:685,a:b].mean() for a,b in [(360,480),(570,630),(710,874)]]
print('Leaf coverage on left, at entrance and on right',np.round([left,door,right],3))
assert door<.03 and min(left,right)>.22
