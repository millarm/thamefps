"""Measure Westgate Court and the open route under its roof."""
import json
import xml.etree.ElementTree as ET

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
    bounds=(east+550,north-650,east+750,north-420)
    feature,=[r for r in source.iterShapeRecords(bbox=bounds)
              if r.record['ID']=='4A1BC3B6-C8C4-4BCC-BAA2-C7F8CDFB7CD0']
    a,b=tx.transform(*np.array(feature.shape.points).T,direction='INVERSE')
    ref=sh.Polygon(np.column_stack(((a-lon)*69060,(lat-b)*111260)))
plans=[sh.Polygon(p) for p in json.load(open('build/westgate-plans.json'))]
piers=[sh.Polygon(p) for p in json.load(open('build/westgate-solids.json'))]
assert len(plans)==5 and len(piers)==2
model=sh.union_all(plans,grid_size=.00001)
solid=sh.union_all(plans[:1]+piers+plans[2:],grid_size=.00001)
print('Projected area, OS area, overlap, covered passage',model.area,ref.area,model.intersection(ref).area,model.area-solid.area)
assert model.intersection(ref).area>310
assert abs(model.area-sum(p.area for p in plans))<.01
assert sh.Polygon(town['boundary']).contains(model)
old=[sh.Polygon(b['points']).buffer(0) for b in town['buildings']+survey['buildings']]
old.extend(sh.Polygon(p) for p in json.load(open('build/park-court-plans.json')))
print('Other building clearance',min(sh.distance(old,model)))
assert min(sh.distance(old,model))>.1
assert not sh.contains_xy(model,*np.asarray(survey['trees'])[:,:2].T).any()
root=ET.parse('thame.osm')
way=root.find("way[@id='1062618090']")
assert way.find("tag[@k='tunnel']").get('v')=='building_passage'
nodes=[root.find("node[@id='%s']"%n.get('ref')) for n in way.findall('nd')]
drive=sh.LineString([(round((float(n.get('lon'))-lon)*69060,2),
                      round((lat-float(n.get('lat')))*111260,2)) for n in nodes])
assert abs(solid.distance(drive)-2.22)<.001
assert abs(model.area-solid.area-4.44*drive.intersection(model).length)<.001
streets=json.load(open('streets.json'))
for layer in ['road','walk']:
    faces=np.array(streets[layer])
    close=faces[np.linalg.norm(faces[:,0]-ref.centroid.coords[0],axis=1)<120]
    surface=sh.union_all(sh.polygons(close))
    print(layer,'clearance',solid.distance(surface))
    assert solid.distance(surface)>.25

with rasterio.open('build/surface.tif') as dsm:
    i,j=dsm.index(east+590,north-440)
    z=dsm.read(1,window=rasterio.windows.Window(j,i,160,160))
    rr,cc=np.indices(z.shape)
    a,b=tx.transform(dsm.transform.c+cc+j+.5,dsm.transform.f-rr-i-.5,direction='INVERSE')
xy=np.stack(((a-lon)*69060,(lat-b)*111260),axis=-1)
grid=np.array(survey['elevation']).reshape(-1,311)/100
roofs=json.load(open('build/westgate-roofs.json'))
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
assert len(all_errors)>300 and np.median(all_errors)<.45
assert np.percentile(all_errors,90)<1.2

# Measured gable points from Hamnett Hayward photo 23 resized to 835 x 557.
# Reproject the game's exported vertices with the estimated street camera.
origin,u=np.array(ref.exterior.coords)[:2]
u=u-origin
u/=np.linalg.norm(u)
n=u[::-1]*[-1,1]
eye=origin+u*11.458-n*15.31
forward=u*(11.777-11.458)+n*14.36
forward/=np.linalg.norm(forward)
right=forward[::-1]*[-1,1]
pitch=.0638
focal=(835/3)/np.tan(np.deg2rad(78.021)/2)
eye_y=height(eye,grid)+1.88
vertices=triangles.reshape(-1,3)
def project(x,d):
    point=origin+u*x+n*d
    dist=np.linalg.norm(vertices[:,[0,2]]-point,axis=1)
    assert dist.min()<.001
    rise=vertices[dist.argmin(),1]-eye_y
    depth=(point-eye).dot(forward)
    screen=np.array([(point-eye).dot(right),np.sin(pitch)*depth-np.cos(pitch)*rise])
    return np.array([417.5,835/3])+screen*focal/(np.cos(pitch)*depth+np.sin(pitch)*rise)

source=np.array([[708,219],[594,119],[469,219],[482,165],[441,132],[356,132],[316,165]])
rendered=np.array([project(x,-1.43) for x in [.22,4.62,9.02]]+
                  [project(x,-.95) for x in [9.02,11.07,14.54,16.34]])
errors=np.linalg.norm(rendered-source,axis=1)
print('Gable edge offsets in reference pixels',errors.round(1))
assert np.median(errors)<10 and np.max(errors)<20

# Compare pixels too. Projected vertices alone won't detect a foreground
# tree obscuring the right gable, or trim drawn over the glazing.
frame=read('build/westgate-photo.png').mean(0)
assert frame.shape==(1080,1620)
k=1620/835
row,col=np.where(frame[155:300,1060:1240]<80)
tip=np.array([np.median(col[row<row.min()+4])+1060,row.min()+155])/k
print('Brick gable peak in photo coordinates',tip.round(2))
assert np.linalg.norm(tip-source[1])<10
offsets=[]
for y in [183,240]:
    for x in [370,430]:
        lo,hi=int((x-25)*k),int((x+25)*k)
        profile=frame[int(k*(y-5)):int(k*(y+6)),lo:hi].mean(0)
        edges=np.where(profile<65)[0]
        offsets.append((lo+(edges[0]+edges[-1])/2)/k-x)
print('Central window horizontal offsets',np.round(offsets,2))
assert np.max(np.abs(offsets))<8

passage=read('build/drive-1062618090.png')
grey=passage.mean(0)
floor=grey[609:685,550:650]
exit_view=grey[390:510,540:660]
assert np.percentile(floor,12)>16 and exit_view.std()>12 and exit_view.mean()>floor.mean()+12
r,g,b=passage[:,585:,150:1050]
grass=((g>r+6)&(g>b+7)).mean()
print('Westgate passage green edge fraction',grass)
assert grass<.001
