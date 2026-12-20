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
profiles=survey['crowns']+[[] for _ in clusters]
assert len(profiles)==len(trees)
for (_,_,h),r,profile in zip(trees[:len(survey['trees'])],radii,profiles):
    assert len(profile)==(16 if h>=6 and r>=2.2 else 0)
    assert all(0.51*r<=reach/100<=min(10,1.37*r) for reach in profile[::2])
    assert all(52<=height<=99 for height in profile[1::2])

# Rasterise once for the full town. Keep the two nearby recreation ground
# samples separate from the overall total so no cell is counted twice.
west,north,east,south=boundary.bounds
xs=np.arange(np.floor(west),np.ceil(east)+1)
ys=np.arange(np.floor(north),np.ceil(south)+1)
disk_mask=np.zeros((len(ys),len(xs)),bool)
sector_mask=np.zeros_like(disk_mask)
for (x,y,_),r,profile in zip(trees,radii,profiles):
    i,j=np.searchsorted(xs,x),np.searchsorted(ys,y)
    cols=slice(max(0,i-10),i+10)
    rows=slice(max(0,j-10),j+10)
    dx,dy=xs[None,cols]-x,ys[rows,None]-y
    distance=np.hypot(dx,dy)
    disk_mask[rows,cols]|=distance<r
    if profile:
        sector=np.rint(np.arctan2(dy,dx)*4/np.pi).astype(int)%8
        r=np.asarray(profile[::2])[sector]/100
    sector_mask[rows,cols]|=distance<r
sh.prepare(boundary)
reference=np.zeros_like(disk_mask)
for i in range(0,len(ys),96):
    rows=slice(i,i+96)
    gx,gy=np.meshgrid(xs,ys[rows])
    inside=sh.contains_xy(boundary,gx,gy)
    e,n=to_grid.transform(lon+gx[inside]/69060,lat-gy[inside]/111260)
    px,py=~grid*(e,n)
    reference[rows][inside]=target[py.astype(int),px.astype(int)]
    disk_mask[rows]&=inside
    sector_mask[rows]&=inside


def check_fit(name,rows,cols):
    truth=reference[rows,cols]
    def overlap(mask):
        fit=mask[rows,cols]
        return (truth&fit).sum()/(truth|fit).sum()
    recall=(truth&sector_mask[rows,cols]).sum()/truth.sum()
    before,after=overlap(disk_mask),overlap(sector_mask)
    print(f'{name}: {recall:.1%} recall, disk {before:.2%}, directional {after:.2%} intersection over union')
    assert after>before and after>0.55 and recall>0.60


for name,x,y in [('Southern Road',-275,199),('Moreton Lane',-174,221),('Watkins Bridge',-483,380),('Phoenix Trail',-649,504),('St Mary’s',-262,-347),('Elms Park',316,459)]:
    check_fit(name,slice(*np.searchsorted(ys,[y-50,y+51])),slice(*np.searchsorted(xs,[x-50,x+51])))
check_fit('Full town',slice(None),slice(None))
