"""Audit the nine Wellington Street cottages after --test --render."""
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
    bounds=(east+100,north-70,east+240,north+80)
    record,=[r for r in source.iterShapeRecords(bbox=bounds)
             if r.record['ID']=='7C01A8E2-8906-4F3E-B9F9-B3EBD5B699A1']
    a,b=tx.transform(*np.array(record.shape.points).T,direction='INVERSE')
    outline=np.column_stack(((a-lon)*69060,(lat-b)*111260))
ref=sh.Polygon(outline)
plans=[sh.Polygon(p) for p in json.load(open('build/wellington-plans.json'))]
assert len(plans)==2
model=sh.union_all(plans,grid_size=.00001)
print('Mapped, modelled and shared area',ref.area,model.area,ref.intersection(model).area)
assert model.geom_type=='Polygon' and model.is_valid and model.intersection(ref).area>ref.area*.89
assert sh.Polygon(town['boundary']).contains(model)
old=[sh.Polygon(b['points']).buffer(0) for b in town['buildings']+survey['buildings']]
assert min(sh.distance(old,model))>2
assert not sh.contains_xy(model,*np.asarray(survey['trees'])[:,:2].T).any()
uprn=(np.loadtxt('build/thame-points.csv',delimiter=',')[:,::-1]-[lon,lat])*[69060,-111260]
points=np.unique(uprn[sh.contains_xy(ref,*uprn.T)],axis=0)
print('Property points by ridge',[int(sh.contains_xy(p,*points.T).sum()) for p in plans])
assert [sh.contains_xy(p,*points.T).sum() for p in plans]==[6,3]
origin=outline[0]
u=outline[1]-origin
u/=np.linalg.norm(u)
n=u[::-1]*[-1,1]
def at(x,d):
    return origin+x*u+d*n
# Follow the walking test around the street lamp at station 4.01.
line=sh.LineString([at(.5,6.95),at(2.01,6.982),at(4.01,7.554),at(6.01,7.086),
                    at(22.8,7.52),at(36.7,6.62)])
assert line.distance(sh.Point(at(4.01,6.854)))>.55
streets=json.load(open('streets.json'))
for layer in ['walk','road']:
    faces=np.array(streets[layer])
    surface=sh.union_all(sh.polygons(faces[np.linalg.norm(faces[:,0]-origin,axis=1)<85]))
    print(layer,'shared area',model.intersection(surface).area,'clearance',model.distance(surface))
    if layer=='road':
        assert model.distance(surface)>1.05
    else:
        assert model.intersection(surface).area<.001 and surface.covers(line.buffer(.36))

with rasterio.open('build/surface.tif') as dsm:
    i,j=dsm.index(east+145,north+65)
    z=dsm.read(1,window=rasterio.windows.Window(j,i,85,85))
    rr,cc=np.indices(z.shape)
    a,b=tx.transform(dsm.transform.c+cc+j+.5,dsm.transform.f-rr-i-.5,direction='INVERSE')
xy=np.stack(((a-lon)*69060,(lat-b)*111260),axis=-1)
grid=np.array(survey['elevation']).reshape(-1,311)/100
roofs=json.load(open('build/wellington-roofs.json'))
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
assert len(all_errors)>175 and np.median(all_errors)<.14 and np.percentile(all_errors,90)<.39

# Detect the brass letter plates on the first three doors. Compare
# horizontal centres only, since the ironwork varies with door type.
frame=read('build/wellington-photo.png')
assert frame.shape==(3,922,1380)
red,green,blue=frame.astype(float)
brass=(red>140)&(green>125)&(green-blue>25)&(red-green<51)
centres=[]
for x in [168,386,473]:
    rows,cols=np.where(brass[660:760,2*x-40:2*x+40])
    assert len(cols)>55
    centres.append(x-20+np.median(cols)/2)
print('Door centres in reference pixels',np.round(centres,1))
assert np.max(np.abs(np.array(centres)-[168,386,473]))<12

# Blue-grey glazing separates the upper sashes from the red brick and
# cream paint. Work in a search window around each reference position.
lights=[]
for x,y in [(207,225),(347,213),(518,204)]:
    region=np.s_[2*y-34:2*y+34,2*x-100:2*x+100]
    row,col=np.where((blue[region]>red[region]+5)&(blue[region]<170)&(blue[region]>42))
    assert len(col)>1700
    lights.append(x-50+np.median(col)/2)
print('Upper sash centres in reference pixels',np.round(lights,1))
assert np.max(np.abs(np.array(lights)-[207,347,518]))<12
