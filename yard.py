"""Resample the EA DTM along the embankment east of the business park."""
import json

import numpy as np
from pyproj import Transformer
import rasterio
from scipy.ndimage import map_coordinates, gaussian_filter

lon,lat=json.load(open('town.json'))['origin']
base=np.array(json.load(open('survey.json'))['elevation']).reshape(225,311)/100
z,x=np.mgrid[810:980.1:2,680:770.1:2]
gx,gy=Transformer.from_crs(4326,27700,always_xy=True).transform(lon+x/69060,lat-z/111260)
with rasterio.open('build/ground.tif') as dtm:
    assert dtm.crs.to_epsg()==27700 and tuple(dtm.bounds)==(469000,204700,472300,207100)
    sampled=map_coordinates(gaussian_filter(dtm.read(1),.6),[207100-gy-.5,gx-469000-.5],order=1)
assert sampled.shape==(86,46) and 69<sampled.min()<sampled.max()<80
i=np.floor(x/10+155).astype(int);j=np.floor(z/10+110).astype(int)
p=x/10+155-i;q=z/10+110-j
coarse=np.where(p+q<=1,(1-p-q)*base[j,i]+p*base[j,i+1]+q*base[j+1,i],
               (p+q-1)*base[j+1,i+1]+(1-p)*base[j+1,i]+(1-q)*base[j,i+1])
blend=np.clip(np.minimum.reduce([x-680,770-x,z-810,980-z])/8,0,1)
h=coarse+(sampled-coarse)*blend*blend*(3-2*blend)
values=np.rint(h*2000).astype(int)
assert abs(values[blend==0]/2000-coarse[blend==0]).max()<1e-6
print('Business park patch, elevation range (m ODN)',h.shape,h.min(),h.max())
with open('yard.json','w') as f:json.dump(values.ravel().tolist(),f,separators=(',',':'))
