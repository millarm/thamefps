"""Cross-check the Cross Keys corner, both roof directions and the street silhouette."""
import json

import numpy as np
import rasterio
import shapely as sh
from scipy.ndimage import label
from national_grid import registration
from check_windows import height, read


town=json.load(open('town.json'))
survey=json.load(open('survey.json'))
lon,lat=town['origin']
tx=registration()
east,north=tx.transform(lon,lat)
previous,=[np.array(b['points']) for b in town['buildings'] if b['id']==164246168]
plans=[sh.Polygon(p) for p in json.load(open('build/keys.json'))]
assert len(plans)==5
model=sh.union_all(plans)
assert sh.Polygon(town['boundary']).contains(model)
old=[sh.Polygon(b['points']).buffer(0) for b in town['buildings']+survey['buildings'] if b['id']!=164246168]
start=np.array([313.327062,290.007133])
axis=np.array([415.864723,391.942302])-start
axis/=np.linalg.norm(axis)
for section in json.load(open('build/park-street.json')):
    old.append(sh.Polygon([start+axis*section[x]+axis[::-1]*[-1,1]*section[d]
                           for x,d in [('lo','front'),('hi','front'),('hi','back'),('lo','back')]]))
print('Other building clearance',round(min(sh.distance(old,model)),2))
assert min(sh.distance(old,model))>.3
assert not sh.contains_xy(model,*np.asarray(survey['trees'])[:,:2].T).any()
streets=json.load(open('streets.json'))
for layer in ['road','walk']:
    faces=np.array(streets[layer])
    close=faces[np.linalg.norm(faces[:,0]-previous[0],axis=1)<85]
    surface=sh.union_all(sh.polygons(close))
    print(layer,'before and after clearance',round(sh.Polygon(previous).distance(surface),3),round(model.distance(surface),3))
    assert model.distance(surface)>.25

with rasterio.open('build/surface.tif') as dsm:
    i,j=dsm.index(east+290,north-235)
    z=dsm.read(1,window=rasterio.windows.Window(j,i,130,130))
    rr,cc=np.indices(z.shape)
    a,b=tx.transform(dsm.transform.c+cc+j+.5,dsm.transform.f-rr-i-.5,direction='INVERSE')
xy=np.stack(((a-lon)*69060,(lat-b)*111260),axis=-1)
grid=np.array(survey['elevation']).reshape(-1,311)/100
roofs=json.load(open('build/keys-roofs.json'))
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

triangles=np.array(roofs).reshape((-1,3,3))
triangles[:,:,1]+=grid[110,155]
area=model.buffer(-.65)
all_errors=compare(area,triangles)
print('All new roof samples',len(all_errors),np.percentile(all_errors,[50,90]).round(2))
for k,p in enumerate(plans):
    errors=compare(p.intersection(area),triangles)
    print(k,len(errors),np.percentile(errors,[50,90]).round(2))
# Compare on the same cells that still have a roof in both versions.
common=area.intersection(sh.Polygon(previous).buffer(-.65))
mesh=json.load(open('roofs.json'))['164246168']
old_vertices=np.array(mesh['vertices'])[:,[0,2,1]]
old_vertices[:,1]+=height(previous.mean(axis=0),grid)+mesh['base']
before=compare(common,old_vertices[mesh['faces']].reshape(-1,3,3))
after=compare(common,triangles)
print('Common cells, former and current median / p90',len(after),np.percentile(before,[50,90]).round(2),np.percentile(after,[50,90]).round(2))
assert np.median(after)<np.median(before) and np.percentile(after,90)<np.percentile(before,90)

assert len(all_errors)>250 and np.median(all_errors)<.3 and np.percentile(all_errors,90)<.8
assert len(after)>115 and np.median(after)<.2 and np.percentile(after,90)<.6

# Fit the two visible roof slopes away from the chimney. Compare the
# intersection and the dark doorway with the same measurements on the
# Bob Denton street reference at 480 x 360. Coordinates below are in
# reference pixels, with half-size measurements for the game frame.
r,g,b=read('build/keys-photo.png')
y,x=np.indices(r.shape);scale=r.shape[1]/480
dark=(r<69)&(g<69)&(b<78)
group,_=label(dark&(x>210*scale)&(x<295*scale)&(y>218*scale)&(y<326*scale))
mask=(group==np.bincount(group.ravel())[1:].argmax()+1)
def slope(a,b):
    xs=np.arange(round(a*scale),round(b*scale))
    top=np.argmax(dark[:int(97*scale),xs],axis=0)
    return np.polyfit(xs/scale,top/scale,1)
l,h=slope(202,239);m,k=slope(282,316)
apex=(k-h)/(l-m)

assert r.shape==(720,960) and -.85<l<-.4 and .4<m<.85
peak=np.array([apex,l*apex+h])
door=np.array([np.median(x[mask]),np.median(y[mask])])/scale
error=np.linalg.norm(np.array([peak,door])-[[252.28,32.07],[265,288]],axis=1)
print('Gable and door positions, differences in reference pixels',peak.round(2),door.round(2),error.round(2))
assert max(error)<17
