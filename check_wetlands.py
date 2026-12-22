"""Audit the local terrain, navigation grid and reflection cameras on macOS."""
import ctypes as ct
import json
from pathlib import Path
import numpy as np
from pyproj.enums import TransformDirection
import rasterio
import shapely as sh
from national_grid import registration


def estimate(h,x,z):
    i,j = np.floor(x).astype(int),np.floor(z).astype(int)
    a,b = x-i,z-j
    return np.where(a+b <= 1,
                    (1-a-b)*h[j,i]+a*h[j,i+1]+b*h[j+1,i],
                    (a+b-1)*h[j+1,i+1]+(1-a)*h[j+1,i]+(1-b)*h[j,i+1])


wet = json.loads(Path('wetlands.json').read_text())
pond,west,east = [sh.Polygon(r) for r in wet['rings']]
lon,lat = json.loads(Path('town.json').read_text())['origin']
base = np.array(json.loads(Path('survey.json').read_text())['elevation']).reshape(225,311)/100
dtm = registration()
with rasterio.open('build/ground.tif') as src:
    heights = src.read(1)
    for k,(x0,z0,w,step) in enumerate([(-390,160,101,.5),(-930,-360,131,1)]):
        h = np.array(wet['patches'][k]).reshape(101,w)/2000
        j,i = np.indices(h.shape)
        x,z = x0+i*step,z0+j*step
        edge = (i==0)|(j==0)|(i==w-1)|(j==100)
        assert np.allclose(h[edge],estimate(base,x[edge]/10+155,z[edge]/10+110),atol=1e-8,rtol=0)
        e,n = dtm.transform(lon+x0/69060,lat-z0/111260)
        r,c = src.index(e,n)
        rr,cc = np.mgrid[r-5:r+110,c-5:c+w+10]
        gx,gy = src.transform*(cc+.5,rr+.5)
        a,b = dtm.transform(gx,gy,direction=TransformDirection.INVERSE)
        x,z = (a-lon)*69060,(lat-b)*111260
        u,v = (x-x0)/step,(z-z0)/step
        mask = (u>8/step)&(u<w-1-8/step)&(v>8/step)&(v<100-8/step)
        if k==0:
            mask &= ~sh.contains_xy(pond.buffer(1.5),x,z)
            assert abs(np.median(heights[rr,cc][sh.contains_xy(pond.buffer(-3),x,z)])-wet['level'])<.01
            points = sh.line_interpolate_point(pond.exterior,np.arange(0,pond.length,.05))
            rim = estimate(h,(sh.get_x(points)-x0)/step,(sh.get_y(points)-z0)/step)
            assert rim.max()<wet['level'] and rim.min()>wet['level']-.2
            print('Minimum bed clearance at the rim (cm)',round(100*(wet['level']-rim.max()),2))
        err = np.abs(estimate(h,u[mask],v[mask])-heights[rr,cc][mask])
        old = np.abs(estimate(base,x[mask]/10+155,z[mask]/10+110)-heights[rr,cc][mask])
        print(k,len(err),'samples, median and p95 error in metres, old and new',
              np.round([np.percentile(e,[50,95]) for e in [old,err]],3))
        assert np.median(err)<np.median(old) and np.percentile(err,95)<np.percentile(old,95)

data = Path('Walk.lzfse').read_bytes()
grid = np.empty((5800,8000),dtype=np.uint8)
decode = ct.CDLL('/usr/lib/libcompression.dylib').compression_decode_buffer
decode.argtypes = [ct.c_void_p,ct.c_size_t,ct.c_char_p,ct.c_size_t,ct.c_void_p,ct.c_int]
decode.restype = ct.c_size_t
assert decode(ct.c_void_p(grid.ctypes.data),grid.size,data,len(data),None,0x801)==grid.size
for area in [pond,west,east]:
    a,b,c,d = area.bounds
    j,i = np.mgrid[int((b+1140)/.4)-1:int((d+1140)/.4)+2,int((a+1600)/.4)-1:int((c+1600)/.4)+2]
    selected = sh.contains_xy(area,.4*i-1600,.4*j-1140)
    open_cells = np.count_nonzero(grid[j,i][selected])
    print('Walkable cells',open_cells,'of',selected.sum())
    if area is pond: assert open_cells==0
    else: assert open_cells>selected.sum()*.95
cameras = np.array(json.loads(Path('Water.json').read_text()))
local = cameras[sh.contains_xy(pond,cameras[:,0],cameras[:,2])]
assert len(local)==5 and np.allclose(local[:,1]+base[110,155],wet['level']+.19)
