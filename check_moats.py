"""Audit two pairs on Moat’s Crescent after --test --render."""
import json
import numpy as np
import rasterio
from scipy import ndimage as ndi
import shapefile
import shapely as sh
from national_grid import registration
from check_windows import read

town=json.load(open('town.json'))
survey=json.load(open('survey.json'))
lon,lat=town['origin']
tx=registration()
east,north=tx.transform(lon,lat)
os_layer='build/os.zip/OS OpenMap Local (ESRI Shape File) SP/data/SP_Building.shp'
with shapefile.Reader(os_layer) as source:
    bounds=(east+310,north-55,east+480,north+95)
    record,=[r for r in source.iterShapeRecords(bbox=bounds)
             if r.record['ID']=='BE7253E5-9912-41B9-B0C7-59BE8F66EF3C']
    a,b=tx.transform(*np.array(record.shape.points).T,direction='INVERSE')
    outline=np.column_stack(((a-lon)*69060,(lat-b)*111260))
ref=sh.Polygon(outline)
plans=[sh.Polygon(p) for p in json.load(open('build/moats-plans.json'))]
assert len(plans)==8
turn=plans[5:]
plans=plans[:5]
model=sh.union_all(plans,grid_size=.00001)
print('Mapped, modelled and shared area',ref.area,model.area,ref.intersection(model).area)
assert model.geom_type=='Polygon' and model.is_valid and model.intersection(ref).area>ref.area*.89
assert sh.Polygon(town['boundary']).contains(model)
old=[sh.Polygon(b['points']).buffer(0) for b in town['buildings']+survey['buildings']]
assert min(sh.distance(old,model))>.29
assert not sh.contains_xy(model,*np.asarray(survey['trees'])[:,:2].T).any()
uprn=(np.loadtxt('build/thame-points.csv',delimiter=',')[:,::-1]-[lon,lat])*[69060,-111260]
points=np.unique(uprn[sh.contains_xy(ref,*uprn.T)],axis=0)
print('Property points by ridge',[int(sh.contains_xy(p,*points.T).sum()) for p in plans])
assert [sh.contains_xy(p,*points.T).sum() for p in plans]==[4,0,0,0,0]
streets=json.load(open('streets.json'))
for layer in ['walk','road']:
    faces=np.array(streets[layer])
    surface=sh.union_all(sh.polygons(faces[np.linalg.norm(faces[:,0]-outline[0],axis=1)<85]))
    print(layer,'shared area',model.intersection(surface).area,'clearance',model.distance(surface))
    if layer=='road':
        assert model.distance(surface)>.84
    else:
        assert model.intersection(surface).area<.001

with rasterio.open('build/surface.tif') as dsm:
    i,j=dsm.index(east+350,north+56)
    z=dsm.read(1,window=rasterio.windows.Window(j,i,85,85))
    rr,cc=np.indices(z.shape)
    a,b=tx.transform(dsm.transform.c+cc+j+.5,dsm.transform.f-rr-i-.5,direction='INVERSE')
xy=np.stack(((a-lon)*69060,(lat-b)*111260),axis=-1)
grid=np.array(survey['elevation']).reshape(-1,311)/100
roofs=json.load(open('build/moats-roofs.json'))
assert len(roofs)==8
end_roofs=roofs[5:]
roofs=roofs[:5]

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
assert len(all_errors)>110 and np.median(all_errors)<.17 and np.percentile(all_errors,90)<.39

# Compare the five upper window centres with the 740 x 491 street
# photograph. The pane tint varies with the surroundings and curtains.
def window_offsets(name,shape,expected):
    frame=read('build/moats-'+name+'.png')
    assert frame.shape==shape
    offsets=[]
    for x,y in expected:
        # Find a connected patch of glass. Bridge the narrow bars between
        # panes but keep it separate from the brickwork and bright sky.
        r,g,b=frame[:,2*y-80:2*y+80,2*x-82:2*x+82]
        mask=(b>r+3)&(g>r+3)&(b<158)
        labels,count=ndi.label(ndi.binary_closing(mask,iterations=5))
        assert count>0
        largest=np.argmax(np.bincount(labels.flatten())[1:])
        row,col=ndi.find_objects(labels)[largest]
        assert 36<col.stop-col.start<150 and 60<row.stop-row.start<138
        assert np.count_nonzero(labels==largest+1)>1400
        offsets.append(np.hypot((col.start+col.stop)/4-41,(row.start+row.stop)/4-40))
    print(name,'window offsets at half resolution',np.round(offsets,1))
    return offsets

offsets=window_offsets('photo',(3,982,1480),[(111,172),(175,160),(302,148),(398,134),(513,123)])
assert np.median(offsets)<4 and max(offsets)<14

# Compare the exported ridge, eave and both street junctions with
# landmarks picked from the wider 1024 x 576 aerial view of the crescent.
from check_windows import height
axis=outline[1]-outline[0]
axis/=np.linalg.norm(axis)
normal=axis[::-1]*[-1,1]
def at(x,d):
    return outline[0]+x*axis+d*normal
eye=at(-86.495,-127)
aim=at(-3.132,10.05)
forward=(aim-eye)/np.linalg.norm(aim-eye)
right=forward[::-1]*[-1,1]
pitch=-.456614
def project(point,h):
    delta=point-eye
    t=delta@forward
    y=h-height(at(7,4),grid)-56.751
    z=np.sin(pitch)*y+np.cos(pitch)*t
    return [512,288]+np.array([delta@right,np.sin(pitch)*t-np.cos(pitch)*y])*288/(np.tan(np.deg2rad(39.445/2))*z)

points=np.array(roofs[0]).reshape(-1,3)
ridge=points[points[:,1]==np.max(points[:,1])]
ridge_end=max(ridge,key=lambda p:p[[0,2]]@axis)
projected=[project(ridge_end[[0,2]],ridge_end[1]+grid[110,155])]
for x,d in [(16.83,-10.66),(-13.06,-9.88),(54.3,-11.63)]:
    p=at(x,d)
    assert min(np.linalg.norm(np.array(r['points'])-p,axis=1).min() for r in town['roads'])<.02
    projected.append(project(p,height(p,grid)))
errors=np.linalg.norm(np.array(projected)-[[421,150],[378,207],[500,248],[251,167]],axis=1)
print('Aerial ridge end and junction errors at 1024 pixels wide',np.round(errors,1))
assert max(errors)<14

# The generalised outline at the turning head includes garden space.
# Its building axes are rotated relative to the pair by the side lane.
with shapefile.Reader(os_layer) as source:
    record,=[r for r in source.iterShapeRecords(bbox=bounds)
             if r.record['ID']=='168AA8C3-1A2B-4053-9D17-9961D5FE4194']
    a,b=tx.transform(*np.array(record.shape.points).T,direction='INVERSE')
    outline=np.column_stack(((a-lon)*69060,(lat-b)*111260))
ref=sh.Polygon(outline)
pair=sh.union_all(turn,grid_size=.00001)
print('Turning head mapped, modelled and shared area',ref.area,pair.area,ref.intersection(pair).area)
assert pair.geom_type=='Polygon' and pair.is_valid and ref.intersection(pair).area>ref.area*.61
assert sh.Polygon(town['boundary']).contains(pair)
assert min(sh.distance(old,pair))>.1
assert not sh.contains_xy(pair,*np.asarray(survey['trees'])[:,:2].T).any()
points=np.unique(uprn[sh.contains_xy(ref,*uprn.T)],axis=0)
assert len(points)==2 and sh.contains_xy(turn[0],*points.T).all()
for layer in ['walk','road']:
    faces=np.array(streets[layer])
    surface=sh.union_all(sh.polygons(faces[np.linalg.norm(faces[:,0]-outline[0],axis=1)<85]))
    print(layer,'turning head clearance',pair.distance(surface))
    assert pair.distance(surface)>7
with rasterio.open('build/surface.tif') as dsm:
    i,j=dsm.index(east+399,north+46)
    z=dsm.read(1,window=rasterio.windows.Window(j,i,75,75))
    rr,cc=np.indices(z.shape)
    a,b=tx.transform(dsm.transform.c+cc+j+.5,dsm.transform.f-rr-i-.5,direction='INVERSE')
xy=np.stack(((a-lon)*69060,(lat-b)*111260),axis=-1)
triangles=np.concatenate(end_roofs).reshape((-1,3,3))
triangles[:,:,1]+=grid[110,155]
errors=compare(pair.buffer(-.65),triangles)
print('Turning head roof samples',len(errors),np.percentile(errors,[50,90]).round(2))
assert len(errors)>90 and np.median(errors)<.19 and np.percentile(errors,90)<.58

# The second reference looks across the drive to the blue front door.
offsets=window_offsets('end',(3,918,1380),[(334,146),(219,139)])
assert max(offsets)<6
