"""Reproject Park Street against the OS long axis, EA roofs and rendered views."""
import json
import numpy as np
import rasterio
import shapefile
import shapely as sh
from national_grid import registration
from check_windows import read, height

town=json.load(open('town.json'))
survey=json.load(open('survey.json'))
lon,lat=town['origin']
tx=registration()
east,north=tx.transform(lon,lat)
layer='build/os.zip/OS OpenMap Local (ESRI Shape File) SP/data/SP_Building.shp'
with shapefile.Reader(layer) as source:
    item,=[f for f in source.iterShapeRecords(bbox=(east+200,north-460,east+480,north-200))
           if f.record['ID']=='23CA3869-82D4-4134-9963-B07EE300FE8D']
a,b=tx.transform(*np.array(item.shape.points).T,direction='INVERSE')
outline=np.column_stack(((a-lon)*69060,(lat-b)*111260))
origin=outline[0]
u=outline[1]-origin
assert 144.5<np.linalg.norm(u)<144.7
u/=np.linalg.norm(u)
n=u[::-1]*[-1,1]
def at(x,d):
    return origin+np.asarray(x)[...,None]*u+np.asarray(d)[...,None]*n

reference=sh.Polygon(outline)
buildings=town['buildings']+survey['buildings']
old=[sh.Polygon(b['points']).buffer(0) for b in buildings]
overlap=[b['id'] for b,p in zip(buildings,old) if reference.intersection(p).area>.5]
assert overlap==[331922862]
old=sh.union_all([p for p in old if p.distance(reference)<10])
ranges=json.load(open('build/park-street.json'))
assert len(ranges)==12
plans=[]
for r in ranges:
    l,h,d,e=r['lo'],r['hi'],r['front'],r['back']
    plans.append(sh.Polygon(at([l,h,h,l],[d,d,e,e])))
new=sh.union_all(plans)
assert sh.Polygon(town['boundary']).contains(new)
assert new.intersection(old).area<.001 and abs(sum(p.area for p in plans)-new.area)<.001
streets=json.load(open('streets.json'))
for layer in ['walk','road']:
    faces=np.array(streets[layer])
    close=faces[np.linalg.norm(faces[:,0]-at(71,4),axis=1)<140]
    separation=sh.distance(new,sh.polygons(close)).min()
    assert separation>.5
    print(layer,'minimum wall clearance',round(separation,2))
print('New roof plan area',round(new.area,2),'m², OS overlap before and after',
      round(old.intersection(reference).area,2),round(reference.intersection(old.union(new)).area,2))

# Compare cell centres, not interpolated maxima. One-metre EA surface
# samples exclude a 70 cm strip around parapets, trees and rear wings.
with rasterio.open('build/ground.tif') as dtm,rasterio.open('build/surface.tif') as dsm:
    i,j=dtm.index(east+260,north-240)
    win=rasterio.windows.Window(j,i,220,210)
    z=dsm.read(1,window=win)
    rr,cc=np.indices(z.shape)
    a,b=tx.transform(dtm.transform.c+cc+j+.5,dtm.transform.f-rr-i-.5,direction='INVERSE')
xy=np.stack(((a-lon)*69060,(lat-b)*111260),axis=-1)
x=(xy-origin)@u
d=(xy-origin)@n
grid=np.array(survey['elevation']).reshape(-1,311)/100
deltas=[]
for k,(r,plan) in enumerate(zip(ranges,plans)):
    mask=sh.contains_xy(plan.buffer(-.7),xy[:,:,0],xy[:,:,1])
    v,l,h=(x,r['lo'],r['hi']) if r['cross'] else (d,r['front'],r['back'])
    rise=1-abs(2*(v[mask]-l)/(h-l)-1)
    predicted=height(at((r['lo']+r['hi'])/2,(r['front']+r['back'])/2),grid)+r['eave']+rise*(r['peak']-r['eave'])
    error=abs(predicted-z[mask])
    print(k,len(error),'median and p90 roof error',np.percentile(error,[50,90]).round(2))
    deltas.extend(error)
print('All roof samples',len(deltas),np.percentile(deltas,[50,90]).round(2))
assert len(deltas)>740 and np.median(deltas)<.5 and np.percentile(deltas,90)<1.25

# The Hog House front camera looks directly across the street. Project
# through the 57 degree vertical FOV, accounting for the projecting bay.
image=read('build/park-hog.png')
assert image.shape==(3,800,1200)
r=ranges[5]
centre=(r['lo']+r['hi'])/2
base=height(at(centre,(r['front']+r['back'])/2),grid)
eye=height(at(67.2,-13),grid)+1.68
pitch=.315
def pixel(x,depth,y):
    # Observer's right points towards Upper High Street.
    dx=x+67.2-centre
    dz=13+r['front']-depth
    dy=base+y-eye
    focal=400/np.tan(np.deg2rad(28.5))
    distance=dz*np.cos(pitch)+dy*np.sin(pitch)
    return np.rint([600+dx*focal/distance,400+(dz*np.sin(pitch)-dy*np.cos(pitch))*focal/distance]).astype(int)

def tone(x,depth,y):
    j,k=pixel(x,depth,y)
    assert 4<j<1196 and 4<k<796
    return np.median(image[:,k-3:k+4,j-3:j+4])

for y in [1.31,4.43]:
    panes=[tone(x,.809,y+.48) for x in [-1.695,-.125]]
    columns=[tone(x,.934,y+.48) for x in [-2.44,-.91,.62]]
    assert min(columns)>max(panes)+8
    print('Hog House sashes / piers',np.round(panes),np.round(columns))
gable,upper,entry=tone(-.91,.809,8.24),tone(2.24,.119,5),tone(2.24,.15,1.1)
print('Gable, upper sash, door',gable,upper,entry)
assert max(gable,upper)<min(columns)-12
for side in [-1,1]:
    stones=[tone(2.24+side*.624,.215,.34+.373*j) for j in range(6)]
    assert min(stones[::2])>max(stones[1::2])+45
    # The stone band stops at the portal instead of crossing the door.
    assert entry<min(stones[::2])*.8
    print('Striped jamb',side,np.round(stones))

# Compare the horizontal window rhythm with page 1 of the Hog House
# particulars. Manual picks on a 530 × 760 crop of the front elevation.
# X coordinates are relative to the two outer quoins in the same row.
photo_fraction=(np.array([164,259,419,210,423])-14)/(514-14)
game_fraction=.5+np.array([-1.695,-.125,2.24,-.91,2.24])/(r['hi']-r['lo'])
print('Window and door offsets (% width)',(100*abs(photo_fraction-game_fraction)).round(2))
assert max(abs(photo_fraction-game_fraction))<.055

# Sample both roof pitches from the overhead camera. Check the cross
# ridge with the axes exchanged. The roof behind the main ridge is lit.
plan=read('build/park-nadir.png')
assert plan.shape==(3,800,1200)
eye=height(at(71,4),grid)+118
focal=400/np.tan(np.deg2rad(27))
for k,r in enumerate(ranges):
    cx=(r['lo']+r['hi'])/2
    cz=(r['front']+r['back'])/2
    h=height(at(cx,cz),grid)+(r['eave']+r['peak'])/2
    scale=focal/(eye-h)
    levels=[]
    for side in (-1,1):
        a,b=(side,0) if r['cross'] else (0,side)
        px=round(600+scale*(cx-71+a*(r['hi']-r['lo'])/4))
        py=round(400+scale*(cz-4+b*(r['back']-r['front'])/4))
        levels.append(np.median(plan[:,py-3:py+4,px-3:px+4]))
    if r['cross']:
        assert levels[0]>levels[1]+6
    else:
        assert levels[1]>levels[0]+15
    print('Roof slopes',k,np.round(levels))
