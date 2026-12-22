"""Measure the fitted leisure centre against the three public geometry sources."""
import json
from pathlib import Path
import numpy as np
import rasterio
import shapefile
import shapely as sh
from national_grid import registration


def load(name):
    return json.loads(Path(name+'.json').read_text())


town = load('town')
lon,lat = town['origin']
b = next(b for b in town['buildings'] if b['id']==97417352)
osm = sh.Polygon(b['points'])
triangles = np.array(load('build/leisure-roof'))
assert triangles.shape==(36,3,3)
polygons = [sh.Polygon(t[:,:2]) for t in triangles]
model = sh.union_all(polygons)
assert model.is_valid and model.geom_type=='Polygon' and not model.interiors
assert abs(model.area-sum(p.area for p in polygons))<.001
assert sh.Polygon(town['boundary']).buffer(0).contains(model)
transform = registration()
e,n = transform.transform(lon-980/69060,lat-180/111260)
layer = 'build/os.zip/OS OpenMap Local (ESRI Shape File) SP/data/SP_Building.shp'
with shapefile.Reader(layer) as source:
    record = next(r for r in source.iterShapeRecords(bbox=(e-25,n-25,e+25,n+25))
                  if r.record['ID']=='C29F68D0-D8D3-4E71-97A1-C2A17975A182')
    a,c = transform.transform(*np.array(record.shape.points).T,direction='INVERSE')
    survey = sh.Polygon(np.column_stack(((a-lon)*69060,(lat-c)*111260)))
for name,ref in [('OSM',osm),('OS',survey)]:
    score = ref.intersection(model).area/ref.union(model).area
    print(name,'outline area',round(ref.area,1),'fitted',round(model.area,1),'intersection over union',round(score,3))
    assert score>.80
with rasterio.open('build/surface.tif') as src:
    j,i = src.index(e,n)
    rows,cols = np.mgrid[j-72:j+72,i-72:i+72]
    observed = src.read(1)[rows,cols]
    gx,gy = src.transform*(cols+.5,rows+.5)
a,c = transform.transform(gx,gy,direction='INVERSE')
x,z = (a-lon)*69060,(lat-c)*111260
height = np.full_like(x,np.nan)
for panel,t in zip(polygons,triangles):
    mask = sh.contains_xy(panel.buffer(.00001),x,z)
    slope = np.linalg.solve(np.column_stack((t[:,:2],np.ones(3))),t[:,2])
    height[mask] = x[mask]*slope[0]+z[mask]*slope[1]+slope[2]
# Reproduce the original game height at the OSM polygon's vertex mean.
grid = np.array(load('survey')['elevation']).reshape(225,311)/100
q = np.mean(b['points'],axis=0)/10+[155,110]
i,j = np.floor(q).astype(int)
r,s = q-[i,j]
ground = ((1-r-s)*grid[j,i]+r*grid[j,i+1]+s*grid[j+1,i] if r+s<1 else
          (r+s-1)*grid[j+1,i+1]+(1-r)*grid[j+1,i]+(1-s)*grid[j,i+1])
old = ground+load('roofs')['97417352']['base']
for label,footprint in [('shared',model.intersection(osm)),('whole',model)]:
    valid = sh.contains_xy(footprint.buffer(-1.5),x,z)
    error = np.abs(observed[valid]-height[valid])
    assert np.isfinite(error).all() and len(error)>2300
    print(label,len(error),'fitted median, p90, mean absolute error in m',np.round([*np.percentile(error,[50,90]),error.mean()],3))
    if label=='shared':
        before = np.abs(observed[valid]-old)
        print('previous roof ODN',round(old,3),'median, p90, mean errors',np.round([*np.percentile(before,[50,90]),before.mean()],3))
        assert error.mean()<before.mean()*.5
    assert np.median(error)<.2 and np.percentile(error,90)<.8

# Compare three coloured landmarks in the --look view against their measured
# centres in the 900 x 529 Daily Info photograph. This camera is fitted by
# eye, so test image-space agreement, not a recovered physical camera pose.
from check_windows import read
from scipy import ndimage
r,g,b = read('build/photo.png')
assert g.shape == (675,1200)
green = (g>r*1.25)&(g>b*1.23)&(g>33)
regions = ndimage.find_objects(ndimage.label(ndimage.binary_closing(green,iterations=3))[0])
boxes = []
for sy,sx in regions:
    if np.count_nonzero(green[sy,sx])<400: continue
    boxes.append(np.array([sx.start+sx.stop,sy.start+sy.stop])/[2400,1350])
assert len(boxes)>=3
for name,x,y in [('door sign',466,202),('directory',605,137),('bin',213,366)]:
    reference = np.array([x/900,y/529])
    pos = min(boxes,key=lambda p:np.linalg.norm(p-reference))
    diff = np.abs(pos-reference)
    print(name,'photo and render centres',np.round([reference,pos],3),'absolute error',diff.round(3))
    assert diff.max()<.09
