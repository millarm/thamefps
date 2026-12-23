"""Generate a local elevation grid, roof estimates and supplemental footprints."""
import io, json, zipfile
import numpy as np
from scipy.ndimage import gaussian_filter, maximum_filter
import rasterio, shapefile, shapely as sh
from national_grid import registration
from crowns import profiles
import marston
import weldon
import broadwaters
import arnold
import blake
import terraces
import stock
import clipped
import lea_dormers
import partition
import positions

town=json.load(open('town.json'))
lon,lat=town['origin']
to_grid=registration(legacy=True)
def local(x,y):
    a,b=to_grid.transform(x,y,direction='INVERSE')
    return (a-lon)*69060,(lat-b)*111260
true_grid=registration()
def pixel(x,y,grid=to_grid):
    a,b=grid.transform(lon+x/69060,lat-y/111260)
    return a-469000,207100-b

with rasterio.open('build/ground.tif') as dtm, rasterio.open('build/surface.tif') as dsm:
    assert dtm.transform==dsm.transform and dtm.crs.to_epsg()==27700
    assert tuple(dtm.bounds)==(469000,204700,472300,207100)
    ground=dtm.read(1)
    height=dsm.read(1)-ground
assert 50<ground.min()<ground.max()<100
gx,gy=np.meshgrid(np.arange(-1550,1551,10),np.arange(-1100,1141,10))
px,py=pixel(gx,gy)
smooth=gaussian_filter(ground,4)
elev=smooth[py.astype(int),px.astype(int)]
print('Terrain range and origin (m ODN)',elev.min(),elev.max(),elev[110,155])
boundary=sh.Polygon(town['boundary']).buffer(0)
placed=[sh.Polygon(b['points']).buffer(0) for b in town['buildings']]
# Choose the extra outlines with the mapped positions, so that their ids stay
# the same whatever positions.py moves.
town['buildings']=positions.mapped(town)
moved=positions.shifts()
original=[sh.Polygon(b['points']).buffer(0) for b in town['buildings']]
index=sh.STRtree(original)
roads=sh.STRtree([sh.LineString(r['points']).buffer(r['width']/2) for r in town['roads'] if r['width']>=3.5])
def roof(poly,grid=to_grid):
    # Reject street pixels along the boundary and use robust roof quantiles.
    x,y=pixel(*np.array(poly.exterior.coords).T,grid)
    outline=sh.Polygon(np.stack([x,y],axis=1)).buffer(-0.65)
    if outline.is_empty:return None
    l,t,r,b=map(int,outline.bounds)
    if l<0 or t<0 or r>=height.shape[1] or b>=height.shape[0]:return None
    yy,xx=np.mgrid[t:b+1,l:r+1]
    sample=height[yy,xx][sh.contains_xy(outline,xx+0.5,yy+0.5)]
    if sample.size<8:return None
    low,mid,high=np.percentile(sample,[20,50,93])
    if not 2.2<mid<22 or high-mid>5 or low<1.6:return None
    eave=max(2.2,min(low,mid-0.25))
    return [round(float(eave),2),round(float(min(high,eave+4.5)),2)]

heights={}
for b,p in zip(town['buildings'],placed):
    if p.geom_type=='Polygon' and not p.is_empty:
        # Outlines that positions.py moved are true to the ground, so they need
        # the accurate conversion. The rest keep the one they were fitted with.
        h=roof(p,true_grid if b['id'] in moved else to_grid)
        if h:heights[b['id']]=h
print('OSM roof matches',len(heights),'hall',heights.get(220669954))
extra=[]
estate=[]
dropped=[]
blank=[]
with zipfile.ZipFile('build/os.zip') as archive:
    name=next(k for k in archive.namelist() if k.endswith('SP_Building.shp'))
    data=io.BytesIO(archive.read(name))
    reader=shapefile.Reader(shp=data)
    for feature in reader.iterShapes(bbox=[469000,204700,472300,207100]):
        x,y=local(*np.array(feature.points).T)
        poly=sh.Polygon(np.stack([x,y],axis=1)).buffer(0)
        if poly.geom_type!='Polygon' or poly.area<20 or not boundary.contains(poly):continue
        if stock.member(poly):estate.append(poly)
        if (any(poly.intersection(original[j]).area>0.5 for j in index.query(poly)) or
            any(poly.intersection(roads.geometries[j]).area>1 for j in roads.query(poly))):
            if not stock.member(poly):dropped.append(poly)
            continue
        h=roof(poly)
        if not h:
            blank.append(poly)
            continue
        key=9000000000+len(extra)
        heights[key]=h
        extra.append(dict(id=key,name='',height=h[0],points=np.round(poly.exterior.coords[:-1],2).tolist()))
drawn={b['id']:b['points'] for b in extra}
marston.rebuild(extra,heights,roof)
# The broad outline opposite Glenham Road straddles way 98029994.
# Use its short edge for orientation and fit three separate ridges to
# the 1 m EA returns, including the missing building to the southwest.
def glenham():
    old=extra[880]
    assert old['id']==9000000880 and old['points'][0]==[1235.04,39.26]
    outline=np.array(old['points'])
    origin=outline.mean(axis=0)
    u=outline[1]-outline[0]
    u/=np.linalg.norm(u)
    n=u[::-1]*[-1,1]
    # Offsets across and along the footpath in metres, positive to the road.
    for key,l,r,back,front in [(9000000880,-9.24,-.94,-5.51,2.52),
                               (9100008801,1.52,7.29,-1.82,6.53),
                               (9100008802,-20.03,-10.65,-9.39,-2.36)]:
        corners=np.round([origin+x*n+y*u for x,y in
                          [(r,front),(l,front),(l,back),(r,back)]],5)
        poly=sh.Polygon(corners)
        h=roof(poly)
        assert h and 4<h[0]<7 and 6<h[1]<9, (key,h)
        heights[key]=h
        block=dict(id=key,name='',height=h[0],points=corners.tolist())
        if key==old['id']:extra[880]=block
        else:extra.append(block)

glenham()
# Cromwell Avenue. The OS generalised outline includes the side paths
# and projecting garages. Fit the main ridges separately from those lower
# returns. Stations increase north-east along the original street edge.
def cromwell():
    old=extra[813]
    assert old['id']==9000000813 and old['points'][3]==[412.59,-475.63]
    a=np.array(old['points'][3])
    u=np.array(old['points'][0])-a
    u/=np.linalg.norm(u)
    inward=u[::-1]*[1,-1]
    for j,(lo,hi,front,back) in enumerate([
            (-.13,7.53,2.95,10.96),(9.05,16.56,2.92,10.91),
            (18.23,25.44,2.64,11.06),(27.36,34.65,2.68,11.04),
            (36.53,43.72,2.75,10.58),(45.55,52.95,2.65,10.56)]):
        corners=np.round([a+x*u+d*inward for x,d in
                          [(lo,front),(hi,front),(hi,back),(lo,back)]],5)
        h=roof(sh.Polygon(corners))
        assert h and 4<h[0]<7 and 6<h[1]<9,(j,h)
        # Odd keys keep all six front doors to the left of the drive.
        key=9100008130+2*j-1 if j else old['id']
        heights[key]=h
        block=dict(id=key,name='',height=h[0],points=corners.tolist())
        if j:extra.append(block)
        else:extra[813]=block

cromwell()
weldon.rebuild(extra,heights,roof)
broadwaters.rebuild(extra,heights)
arnold.rebuild(extra,heights)
blake.rebuild(extra,heights)
with rasterio.open('build/first.tif') as canopy:
    first=canopy.read(1)-ground
addresses=(np.loadtxt('build/thame-points.csv',delimiter=',')[:,::-1]-[lon,lat])*[69060,-111260]
# Leave alone every outline the estate modules above have refined.
refined={b['id'] for b in extra if drawn.get(b['id'])!=b['points']}
stock.rebuild(extra,heights,estate,town,addresses)
refined|={b['id'] for b in extra if stock.owns(b['id'])}
# The surface here shows a factory that has gone. Treat it as bare ground.
outdated=stock.outdated(height.shape,pixel,extra)
height[outdated]=0
first[outdated]=0
terraces.rebuild(extra,heights,town,height,first,pixel,local,roof,addresses,boundary,refined)
clipped.rebuild(extra,heights,dropped,town,roof,addresses)
clipped.raised(extra,heights,dropped+blank,town,height,pixel,local,roof,addresses)


def sample(poly):
    # Cells clear of the outline's edge, with one in five held back.
    ring=sh.Polygon(np.column_stack(pixel(*np.array(poly.exterior.coords).T))).buffer(-.74)
    if ring.is_empty:return None
    l,t,r,b=map(int,ring.bounds)
    yy,xx=np.mgrid[t:b+1,l:r+1]
    keep=sh.contains_xy(ring,xx+.5,yy+.5)
    xx,yy=xx[keep],yy[keep]
    return np.column_stack(local(xx+.5+469000,207100-yy-.5)),height[yy,xx],(xx+2*yy)%5!=0


partition.rebuild(extra,heights,roof,sample)
print('Additional OS footprints',len(extra))
# First returns see more of the crown than the last returns used for roofs.
# Require penetration nearby to suppress roofs, then sample in descending
# height order with a variable spacing so continuous woodland retains cover.
with rasterio.open('build/first.tif') as first:
    assert first.transform==dtm.transform and first.crs.to_epsg()==27700
    top=first.read(1)-ground
top[outdated]=0
assert -5<top.min() and top.max()<100
from scipy.ndimage import uniform_filter
penetration=uniform_filter((top-height>1.0).astype(np.float32),5)
canopy=gaussian_filter(top,0.82)
yy,xx=np.where((canopy>2.25) & (penetration>0.17) & (canopy==maximum_filter(canopy,3)))
tx,ty=local(xx+469000.5,207099.5-yy)
mask=sh.STRtree([p.buffer(1.35) for p in placed]+[sh.Polygon(b['points']).buffer(1.35) for b in extra]
    +[sh.LineString(r['points']).buffer(r['width']/2+0.65) for r in town['roads']]
    +[sh.LineString(s).buffer(1.95) for s in town['streams']]
    +[sh.Point(a).buffer(3.0) for a in town['trees']])
# Keep a narrow visual fringe across the centreline at the trail and bypass.
fringe=boundary.buffer(16)
crowns=[]
radii=[]
# Fit the projected crown edge using overlap with the penetrable surface.
# Limit radius by height so a single peak cannot span an entire copse.
dy0,dx0=np.mgrid[-9:10,-9:10]
distances=np.hypot(dx0,dy0)
cover=(top>2.2)&(penetration>0.14)
blocked=np.zeros(top.shape,dtype=bool)
for k in np.argsort(-canopy[yy,xx],kind='stable'):
    i,j=yy[k],xx[k]
    if blocked[i,j]:continue
    x,y=round(tx[k],2),round(ty[k],2)
    p=sh.Point(x,y)
    if not fringe.contains(p) or mask.query(p,predicate='intersects').size:continue
    patch=top[i-2:i+3,j-2:j+3]
    h=float(np.percentile(patch,90))
    if h<2.6 or h>31:continue
    radius=np.clip(h*0.36,1.35,6.1)
    crowns.append([x,y,round(h,2)])
    samples=cover[i-9:i+10,j-9:j+10]
    candidates=np.arange(max(1,radius*0.7),min(8.6,radius*1.65)+1e-8,0.25)
    disks=distances[None,:,:]<=candidates[:,None,None]
    gain=np.sum(disks & samples,axis=(1,2))-1.4*np.sum(disks & ~samples,axis=(1,2))
    radii.append(round(float(candidates[np.argmax(gain)]),2))
    spacing=radius*1.25
    n=int(np.ceil(spacing))
    dy,dx=np.ogrid[-n:n+1,-n:n+1]
    blocked[i-n:i+n+1,j-n:j+n+1]|=dx*dx+dy*dy<spacing**2
trees=crowns
print('Canopy candidates',len(trees),'inside',sum(boundary.contains(sh.Point(x,y)) for x,y,_ in trees))
for cx,cy in [(-483,380),(-649,504),(-262,-347),(0,0)]:
    group=[h for x,y,h in trees if (cx-x)**2+(cy-y)**2<50**2]
    print('Within 50 m of',cx,cy,len(group),'crowns, max',max(group,default=0))
lea_dormers.trim(extra)
with open('survey.json','w') as f:
    json.dump(dict(elevation=np.rint(elev*100).astype(int).flatten().tolist(),roofs=heights,buildings=extra,trees=trees,radii=radii,
        sources=['© Environment Agency copyright and/or database right 2022. All rights reserved.',
                 'Contains Ordnance Survey data © Crown copyright and database right 2026',
                 '© OpenStreetMap contributors, ODbL 1.0 https://www.openstreetmap.org/copyright'],
        crowns=profiles(trees,radii,pixel,top,penetration)),f,separators=(',',':'))
