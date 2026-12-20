"""Check in-sample projected crown fit against the cached Environment Agency data."""
import json
import numpy as np
import rasterio
import shapely as sh
from pyproj import Transformer
from scipy.ndimage import uniform_filter

town=json.load(open('town.json'))
survey=json.load(open('survey.json'))
lon,lat=town['origin']
to_grid=Transformer.from_crs(4326,27700,always_xy=True)
boundary=sh.Polygon(town['boundary'])
assert boundary.is_valid
with rasterio.open('build/first.tif') as first, rasterio.open('build/surface.tif') as last, rasterio.open('build/ground.tif') as ground:
    assert first.transform==ground.transform==last.transform
    top=first.read(1)
    target=(top-ground.read(1)>3)&(uniform_filter((top-last.read(1)>1).astype('f'),5)>.17)
    grid=first.transform
clusters=np.array(json.load(open('woodland.json')))
trees=np.vstack((survey['trees'],clusters[:,:3]))
radii=np.concatenate((survey['radii'],clusters[:,3]))
assert len(trees)==len(radii) and np.all((radii>=1)&(radii<=8.6))
assert sh.contains_xy(boundary.buffer(16.01),*trees[:,:2].T).all()
for name,x,y in [('Watkins Bridge',-483,380),('Phoenix Trail',-649,504),('St Mary’s',-262,-347),('Elms Park',316,459)]:
    gx,gy=np.meshgrid(np.arange(x-50,x+51),np.arange(y-50,y+51))
    east,north=to_grid.transform(lon+gx/69060,lat-gy/111260)
    px,py=~grid*(east,north)
    valid=sh.contains_xy(boundary,gx,gy)
    reference=target[py.astype(int),px.astype(int)] & valid
    covered=np.zeros_like(valid)
    for (a,b,_),radius in zip(trees,radii):
        if abs(x-a)>60 or abs(y-b)>60:continue
        covered|=((gx-a)**2+(gy-b)**2)<radius**2
    covered&=valid
    overlap=(reference&covered).sum()
    recall=overlap/reference.sum()
    iou=overlap/(reference|covered).sum()
    print(f'{name}: {recall:.1%} recall, {iou:.1%} intersection over union')
    assert iou>0.55 and recall>0.60
