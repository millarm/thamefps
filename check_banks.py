"""Check both the DTM fit at pixel centres and submersion along the fitted channel."""
import json

import numpy as np
from pyproj import Transformer
import rasterio
from scipy.spatial import cKDTree


def estimate(grid, u, v):
    """Use the same diagonal as Survey.height and the rendered triangle pair."""
    i, j = u.astype(int), v.astype(int)
    assert np.all((i >= 0) & (j >= 0) & (i+1 < grid.shape[1]) & (j+1 < grid.shape[0]))
    p, q = u-i, v-j
    return np.where(p+q <= 1,
                    (1-p-q)*grid[j,i] + p*grid[j,i+1] + q*grid[j+1,i],
                    (p+q-1)*grid[j+1,i+1] + (1-p)*grid[j+1,i] + (1-q)*grid[j,i+1])


banks = json.load(open('banks.json'))
sections = np.vstack([np.array(run['rows']) for run in banks['runs']])
grid = np.array(banks['elevation']).reshape(161,121)/2000
base = np.array(json.load(open('survey.json'))['elevation']).reshape(225,311)/100
lon,lat = json.load(open('town.json'))['origin']
with rasterio.open('build/ground.tif') as dtm:
    e,n = Transformer.from_crs(4326,27700,always_xy=True).transform(lon-483/69060,lat-380/111260)
    j,i = dtm.index(e,n)
    rows,cols = np.mgrid[j-47:j+47,i-36:i+36]
    actual = dtm.read(1)[rows,cols]
    east,north = dtm.transform*(cols+.5,rows+.5)
a,b = Transformer.from_crs(27700,4326,always_xy=True).transform(east,north)
x,z = (a-lon)*69060,(lat-b)*111260
valid = cKDTree(sections[:,:2]).query(np.stack([x,z],axis=-1))[0] < 5
x,z,actual = x[valid],z[valid],actual[valid]
coarse = estimate(base,x/10+155,z/10+110)
fine = estimate(grid,2*(x+510),2*(z-340))
for name,g in [('town',coarse),('banks',fine)]:
    print(name,len(g),'samples, median, p95 and max height error (m)',np.percentile(abs(g-actual),[50,95,100]))
assert len(actual)>700
assert np.percentile(abs(fine-actual),95)<.25
assert np.median(abs(fine-actual))<.025
assert np.mean(abs(fine-actual))<.3*np.mean(abs(coarse-actual))

# The end ramps blend back into the shallow strips. On the central reach,
# the reflective sheet sits 6 mm above the nominal water level. Its outer
# edges must disappear into the ground while the centre remains open.
interior = sections[sections[:,6]==1]
assert len(interior)>180
for side in [-1,0,1]:
    p = interior[:,:2] + interior[:,2:4]*side*(interior[:,4]+.68)[:,None]
    heights = estimate(grid,2*(p[:,0]+510),2*(p[:,1]-340))
    clearance = heights-interior[:,5]-.006
    print('Side',side,'ground relative to water (m)',clearance.min(),clearance.max())
    if side:
        assert clearance.min()>0
    else:
        assert clearance.max()<-.30
