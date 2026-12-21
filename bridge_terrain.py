"""Sample and stitch 70 by 60 metre bridge insets on the town grid."""
import json
import numpy as np
from pyproj import Transformer
import rasterio
from scipy.ndimage import map_coordinates

def mix(a,b,t):
    return a+(b-a)*np.clip(t,0,1)

def axis(a,b):
    v=np.subtract(b,a)
    return v/np.linalg.norm(v)


def sample(corner):
    west,north=corner
    z,x=np.mgrid[north:north+60.1:.5,west:west+70.1:.5]
    town=json.load(open('town.json'))
    lon,lat=town['origin']
    gx,gy=Transformer.from_crs(4326,27700,always_xy=True).transform(lon+x/69060,lat-z/111260)
    with rasterio.open('build/ground.tif') as dtm:
        assert dtm.crs.to_epsg()==27700 and tuple(dtm.bounds)==(469000,204700,472300,207100)
        sampled=map_coordinates(dtm.read(1),[207100-gy-.5,gx-469000-.5],order=1)

    def along(a,u):
        return (x-a[0])*u[0]+(z-a[1])*u[1]

    return sampled.astype(float),along


def write(name,corner,h):
    west,north=corner
    z,x=np.mgrid[north:north+60.1:.5,west:west+70.1:.5]
    base=np.array(json.load(open('survey.json'))['elevation']).reshape(225,311)/100
    # Seam vertices match the 10 m terrain triangles, even between samples.
    i=np.floor(x/10+155).astype(int);j=np.floor(z/10+110).astype(int)
    p=x/10+155-i;q=z/10+110-j
    coarse=np.where(p+q<=1,(1-p-q)*base[j,i]+p*base[j,i+1]+q*base[j+1,i],
                   (p+q-1)*base[j+1,i+1]+(1-p)*base[j+1,i]+(1-q)*base[j,i+1])
    blend=np.minimum.reduce([x-west,west+70-x,z-north,north+60-z])/8
    h=mix(coarse,h,blend)
    assert h.shape==(121,141) and np.abs(h-coarse)[blend==0].max()==0
    print('Bridge patch, min / max ODN',h.shape,h.min(),h.max())
    with open(name+'.json','w') as f:
        json.dump(np.rint(h*2000).astype(int).ravel().tolist(),f,separators=(',',':'))
