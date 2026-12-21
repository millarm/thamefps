"""Audit The Crescent terraces against the OS-derived wall chain and game views."""
import json
import numpy as np
import shapely as sh
from scipy.optimize import least_squares
from check_windows import read, height

district=json.load(open('crescent.json'))
blocks={b['id']:np.array(b['points']) for b in district['blocks']}
grid=np.array(json.load(open('survey.json'))['elevation']).reshape(-1,311)/100
paths=sh.union_all([sh.LineString(r['points']).buffer(r['width']/2) for r in district['paths']])
course=sh.LineString(json.load(open('build/courses.json'))['Crescent Circuit'])
ranges=[]
for key,count in [(9200000100,6),(9200000102,3),(9200000104,3)]:
    points=blocks[key][:count+1]
    wall=sh.LineString(points)
    hedge=wall.offset_curve(4.46,join_style='mitre')
    assert len(hedge.coords)==len(points)
    gardens=sh.Polygon([*points,*list(hedge.coords)[::-1]])
    assert gardens.is_valid and gardens.distance(paths)>1.7 and gardens.distance(course)>3
    assert gardens.intersection(sh.Polygon(blocks[key])).area<.001
    print(key,'paved m², path and course clearances',round(gardens.area,2),
          round(gardens.distance(paths),2),round(gardens.distance(course),2))
    ranges.append((points,np.array(hedge.coords)))

# Compare the southern garden dividers with the independent overhead projection.
# Sample the centre of each stone cap and the same level above both patio floors.
plan=read('build/terrace-plan.png')
assert plan.shape==(3,800,1200)
eye=np.array([186.,365.])
focal=400/np.tan(np.deg2rad(27))
def sample(point,y):
    px=(point-eye)*focal/(height(eye,grid)+32-y)+[600,400]
    x,z=px.astype(int)
    assert 2<x<1198 and 2<z<798
    return plan[:,z-1:z+2,x-1:x+2].mean(axis=(1,2))
wall,hedge=ranges[0]
for a,b in zip(wall,hedge):
    u=(b-a)/np.linalg.norm(b-a)
    across=u[::-1]*[-1,1]
    h=height(b,grid)+1.548
    levels=[np.median([sample(a+u*d+across*x,h) for d in np.arange(2.2,3.8,.075)],axis=0) for x in (-.27,0,.27)]
    print('Divider cap',a,np.round(levels[1],1))
    # The coping is warmer than the grey patio slabs. At least one
    # adjacent sample must show material other than the cap itself.
    colour=levels[1]
    assert colour[0]>colour[2]+2 and colour[1]<=colour[0]+2 and colour[2]>100
    assert max(np.linalg.norm(side-colour) for side in levels[::2])>7


# Manually picked image coordinates in the 1920 × 1080 oblique photograph
# (19 May Field Q50-71, source and limitations in README). Solve a pinhole
# camera without roll. The window centres and patio caps are excluded from the fit.
b=blocks[9200000100]
pts=b[:7]
band=np.array(sh.LineString(pts).offset_curve(1.62,join_style='mitre').coords)
garden=ranges[0][1]
def project(q,p,y):
    x,z,h,yaw,pitch,fov=q
    lens=540/np.tan(np.deg2rad(fov/2))
    d=p-[x,z]
    u=np.array([np.sin(yaw),np.cos(yaw)])
    r=u[::-1]*[-1,1]
    f=d@u
    dy=y-h
    depth=f*np.cos(pitch)+dy*np.sin(pitch)
    return np.column_stack((960+lens*(d@r)/depth,540+lens*(f*np.sin(pitch)-dy*np.cos(pitch))/depth))

glass=np.array([[650,565],[896,550],[1031,542],[1239,539],[1371,536],[1596,534]])
roof=np.array([[561,500],[1675,490]])
edge=np.array([[610,596],[819,578],[1002,567],[1165,559],[1338,555],[1512,552],[1715,551]])
coping=np.array([[925,794],[1088,760],[1245,742],[1406,730],[1576,724]])
lower=np.c_[edge[:,0],[757,718,693,676,669,665,665]]
def residual(q):
    return np.concatenate([project(q,pts[[0,-1]],9.68)-roof,
                           project(q,band,6.96)-edge,
                           project(q,band,3.11)-lower,
                           project(q,b[[22]],9.68)-[378,500]]).ravel()

q=least_squares(residual,[212,320,9,-.45,-.03,39],bounds=([180,250,6,-1,-.4,12],[260,350,18,0,.4,75])).x

rms=np.sqrt(np.mean(np.sum(residual(q).reshape(-1,2)**2,axis=1)))
base=height(b.mean(0),grid)
rise=q[2]+base-height(q[:2],grid)
look=q[:2]+np.array([np.sin(q[3]),np.cos(q[3])])*40
print('Camera',q,'rise',rise,'look',look,'control RMS pixels',rms)
assert rms<1920*.01
assert np.allclose([*q[:2],*look,rise,q[4],q[5]],
                   [199.940987,335.647508,194.320677,375.250691,8.319743,-.04242167,61.006989],atol=.001)
# Check patio wall tips that were excluded from the fit. There are five
# internal walls. The two end returns are partly hidden by planting.
y=np.array([height(p,grid)-base+1.548 for p in garden[1:-1]])
diff=project(q,garden[1:-1],y)-coping
print('Patio cap errors in pixels',np.round(diff,1))
assert np.linalg.norm(diff,axis=1).max()<78

# Compare the approximate upper light positions with the original centred
# layout. Use the actual 110 mm glazing offset in both projections.
along=np.diff(pts,axis=0)
along/=np.linalg.norm(along,axis=1)[:,None]
n=along[:,::-1]*[-1,1]
central=(pts[1:]+pts[:-1])/2+n*.11
windows=central+along*np.array([-.8,.3,-1.62,.55,-.8,.4])[:,None]
def error(points):
    delta=project(q,points,7.775)-glass
    return np.sqrt(np.mean(np.sum(delta**2,axis=1)))
print('Window centre RMS before and after (pixels)',error(central),error(windows))
assert error(windows)<.5*error(central)

# Confirm the rendered upper sash pairs and the three narrow lights.
# Use nearby brick at the same elevation for each exposure reference.
photo=read('build/gallery-photo.png')
assert photo.shape==(3,1080,1920)
def tone(point,level):
    x,z=project(q,np.array([point]),level)[0].astype(int)
    return np.median(photo[:,z-2:z+3,x-2:x+3],axis=(1,2))
for i,(p,u) in enumerate(zip(windows,along)):
    pair=[tone(p+u*x,7.88) for x in (-.64,.64)]
    flank=tone(p+(1.75 if i%2==0 else -1.75)*u,7.88)
    # Even where glazing reflects a bright wall, the brick reveal
    # should remain warmer than the panes on either side of the mullion.
    warmth=flank[0]-flank[2]
    assert warmth>14 and all(rgb[0]-rgb[2]<warmth-9 for rgb in pair)
    print('Window pair and wall',i,pair,flank)
    if i%2==0:
        slot=central[i]+along[i]*[1.78,1.15,2.37][i//2]
        rgb=tone(slot,7.89)
        assert rgb[0]-rgb[2]<warmth-9
        print('Narrow window',rgb)
