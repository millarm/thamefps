"""Check rendered roofs and entrance slots from the Mays Field nadir camera."""
import json
import numpy as np
import shapely as sh
from check_windows import read, height

blocks=json.load(open('crescent.json'))['blocks']
plans={b['id']:b for b in blocks}
grid=np.array(json.load(open('survey.json'))['elevation']).reshape(-1,311)/100
photo=read('build/coach-roofs.png')
assert photo.shape==(3,800,1200)
eye=np.array([190.,378.])
eye_y=height(eye,grid)+44
focal=400/np.tan(np.deg2rad(27))

def sample(block,margin):
    # Use the same roof datum as the native mesh, the vertex mean of
    # each component. Stay inside the coping and away from shared walls.
    points=np.array(block['points'])
    level=height(points.mean(axis=0),grid)+block['height']
    polygon=sh.Polygon(points).buffer(-margin)
    assert not polygon.is_empty
    lo,top,hi,bottom=polygon.bounds
    x,z=np.mgrid[lo:hi:.085,top:bottom:.085]
    samples=np.column_stack([x.ravel(),z.ravel()])
    samples=samples[sh.contains_xy(polygon,*samples.T)]
    px=((samples-eye)*focal/(eye_y-level)+[600,400]).astype(int)
    valid=np.all((px>=0)&(px<[1200,800]),axis=1)
    assert valid.mean()>.80
    return photo[:,px[valid,1],px[valid,0]].T

for key in range(9200000110,9200000113):
    surface=sample(plans[key],.7)
    assert np.mean((surface[:,0]>surface[:,1]+5)&(surface[:,1]>surface[:,2]+8))>.85
    print(key,'garage roof',len(surface),np.median(surface,axis=0),np.percentile(surface[:,0]-surface[:,1],[10,90]))
for key in range(9200000120,9200000124):
    surface=sample(plans[key],.71)
    assert np.mean((surface[:,1]>surface[:,0]+10)&(surface[:,1]>surface[:,2]+20))>.8
    print(key,'planted link',len(surface),np.median(surface,axis=0),np.percentile(surface[:,1]-surface[:,0],[10,90]))

# From the oblique aerial camera, check every door and upper sash against
# the pale brickwork beside it. Include the two angled end pairs.
oblique=read('build/coach-aerial.png')
origin=np.array([201.,424.])
forward=np.array([177.,339.])-origin
forward/=np.linalg.norm(forward)
right=forward[::-1]*[-1,1]
elevation=height(origin,grid)+24.5
pitch=-.43
def project(point,level):
    delta=point-origin
    forward_m=delta@forward
    dy=level-elevation
    depth=forward_m*np.cos(pitch)+dy*np.sin(pitch)
    x=600+focal*(delta@right)/depth
    z=400+focal*(forward_m*np.sin(pitch)-dy*np.cos(pitch))/depth
    assert 4<x<1196 and 4<z<796
    return np.median(oblique[:,int(z)-2:int(z)+3,int(x)-2:int(x)+3])
for key in range(9200000110,9200000113):
    points=np.array(plans[key]['points'])
    a,b=points[:2]
    base=height(points.mean(axis=0),grid)
    def panel(t,h):
        return project(a+(b-a)*t,base+h)
    doors=[panel(t,1.3) for t in (.25,.75)]
    panes=[panel(t,3.83) for t in (.108,.358,.608,.858)]
    brick=[panel(t,3.83) for t in (.25,.75)]
    assert min(brick)>max(doors+panes)+12, (key,doors,panes,brick)
    print(key,'doors / panes / piers',np.round(doors),np.round(panes),np.round(brick))
