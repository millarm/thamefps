"""Generate a local elevation grid, roof estimates and supplemental footprints."""
import io, json, zipfile
import numpy as np
from scipy.ndimage import gaussian_filter, maximum_filter
import rasterio, shapefile, shapely as sh
from pyproj import Transformer

town=json.load(open('town.json'))
lon,lat=town['origin']
to_grid=Transformer.from_crs(4326,27700,always_xy=True)
from_grid=Transformer.from_crs(27700,4326,always_xy=True)
def local(x,y):
    a,b=from_grid.transform(x,y)
    return (a-lon)*69060,(lat-b)*111260
def pixel(x,y):
    a,b=to_grid.transform(lon+x/69060,lat-y/111260)
    return a-469000,207100-b

with rasterio.open('build/ground.tif') as dtm, rasterio.open('build/surface.tif') as dsm:
    assert dtm.transform==dsm.transform and dtm.crs.to_epsg()==27700
    assert tuple(dtm.bounds)==(469000,204700,472300,207100)
    ground=dtm.read(1)
    height=dsm.read(1)-ground
assert 50<ground.min()<ground.max()<100
gx,gy=np.meshgrid(np.arange(-1550,1551,10),np.arange(-1100,1101,10))
px,py=pixel(gx,gy)
smooth=gaussian_filter(ground,4)
elev=smooth[py.astype(int),px.astype(int)]
print('Terrain range and origin (m ODN)',elev.min(),elev.max(),elev[110,155])
boundary=sh.Polygon(town['boundary']).buffer(0)
original=[sh.Polygon(b['points']).buffer(0) for b in town['buildings']]
index=sh.STRtree(original)
roads=sh.STRtree([sh.LineString(r['points']).buffer(r['width']/2) for r in town['roads'] if r['width']>=3.5])
def roof(poly):
    # Reject street pixels along the boundary and use robust roof quantiles.
    x,y=pixel(*np.array(poly.exterior.coords).T)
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
for b,p in zip(town['buildings'],original):
    if p.geom_type=='Polygon' and not p.is_empty:
        h=roof(p)
        if h:heights[b['id']]=h
print('OSM roof matches',len(heights),'hall',heights.get(220669954))
extra=[]
with zipfile.ZipFile('build/os.zip') as archive:
    name=next(k for k in archive.namelist() if k.endswith('SP_Building.shp'))
    data=io.BytesIO(archive.read(name))
    reader=shapefile.Reader(shp=data)
    for feature in reader.iterShapes(bbox=[469000,204700,472300,207100]):
        x,y=local(*np.array(feature.points).T)
        poly=sh.Polygon(np.stack([x,y],axis=1)).buffer(0)
        if poly.geom_type!='Polygon' or poly.area<20 or not boundary.contains(poly):continue
        if any(poly.intersection(original[j]).area>0.5 for j in index.query(poly)):continue
        if any(poly.intersection(roads.geometries[j]).area>1 for j in roads.query(poly)):continue
        h=roof(poly)
        if not h:continue
        key=9000000000+len(extra)
        heights[key]=h
        extra.append(dict(id=key,name='',height=h[0],points=np.round(poly.exterior.coords[:-1],2).tolist()))
print('Additional OS footprints',len(extra))
# Isolated elevated peaks outside building masks are canopy candidates.
mask=sh.STRtree([p.buffer(3.5) for p in original]+[sh.Polygon(b['points']).buffer(3.5) for b in extra])
canopy=gaussian_filter(height,1.15)
yy,xx=np.where((canopy==maximum_filter(canopy,size=9)) & (canopy>5.5))
tx,ty=local(xx+469000.5,207099.5-yy)
trees=[]
for x,y,i,j in zip(tx,ty,yy,xx):
    p=sh.Point(x,y)
    if not boundary.contains(p) or mask.query(p,predicate='intersects').size or roads.query(p,predicate='intersects').size:continue
    if any(p.distance(sh.Point(a))<4 for a in town['trees']):continue
    if min(i,j)<4 or np.std(height[i-3:i+4,j-3:j+4])<1.25:continue
    trees.append([round(x,2),round(y,2),round(float(canopy[i,j]),2)])
print('Canopy candidates',len(trees))
with open('survey.json','w') as f:
    json.dump(dict(elevation=np.rint(elev*100).astype(int).flatten().tolist(),roofs=heights,buildings=extra,trees=trees,
        sources=['© Environment Agency copyright and/or database right 2022. All rights reserved.',
                 'Contains Ordnance Survey data © Crown copyright and database right 2026',
                 '© OpenStreetMap contributors, ODbL 1.0 https://www.openstreetmap.org/copyright']),f,separators=(',',':'))
