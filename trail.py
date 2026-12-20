"""Generate the finer Cuttle Brook terrain patch from the same EA DTM as survey.py."""
import json
import numpy as np
from pyproj import Transformer
import rasterio
from scipy.ndimage import map_coordinates

lon,lat=json.load(open('town.json'))['origin']
survey=json.load(open('survey.json'))
base=np.array(survey['elevation']).reshape(225,311)/100
z,x=np.mgrid[470:530.1:.5,-680:-629.9:.5]
gx,gy=Transformer.from_crs(4326,27700,always_xy=True).transform(lon+x/69060,lat-z/111260)
with rasterio.open('build/ground.tif') as dtm:
    assert dtm.crs.to_epsg()==27700 and tuple(dtm.bounds)==(469000,204700,472300,207100)
    sampled=map_coordinates(dtm.read(1),[207100-gy-.5,gx-469000-.5],order=1)
assert sampled.shape==(121,101) and 55<sampled.min()<sampled.max()<85

# The old railway crosses the brook at a skew. LiDAR interpolates the banks
# into the void below the railway. Leave the channel open under the masonry.
a,b=np.array([-663.68,501.38]),np.array([-649.05,504.36])
u=(b-a)/np.linalg.norm(b-a)
r=(x-a[0])*u[0]+(z-a[1])*u[1]
s=(z-a[1])*u[0]-(x-a[0])*u[1]
offset=np.abs(r-(7.59-.365*s))
def mix(a,b,t):return a+(b-a)*np.clip(t,0,1)
h=sampled.astype(float)
# Reduce the smoothed bank at the arch mouth. The flat trail is a separate
# surface over the void. Its flanking earth meets the outer abutments.
h=mix(h,np.minimum(h,62.52),np.minimum(4.0-offset,12-abs(s)))
h=mix(h,67.07,np.minimum.reduce([offset-3.85,4.35-abs(s),r+7,22-r]))
# Clear the masonry steps and approaches. The smooth walking surface and
# the stepped render mesh are defined in Trail.swift in the same frame.
t=np.clip((s+13.55)/11.1,0,1)
grade=63.96+3.18*t
h=mix(h,grade-.17,np.minimum.reduce([2.62-np.abs(r+.33*s),s+16.8,-s+1.6]))
# Keep the approach clear along the 2.8 m paved width at either end.
h=mix(h,67.08,np.minimum.reduce([3.2-np.abs(s),np.maximum(-r,r-14.93)+1,13+r,28-r]))
# Match the coarse triangulation exactly along every edge, including the
# 0.5 m samples between 10 m terrain vertices.
i=np.floor(x/10+155).astype(int);j=np.floor(z/10+110).astype(int)
p=x/10+155-i;q=z/10+110-j
coarse=np.where(p+q<=1,(1-p-q)*base[j,i]+p*base[j,i+1]+q*base[j+1,i],
               (p+q-1)*base[j+1,i+1]+(1-p)*base[j+1,i]+(1-q)*base[j,i+1])
blend=np.minimum.reduce([x+680,-630-x,z-470,530-z])/7
h=mix(coarse,h,blend)
print('Patch in m ODN',h.shape,h.min(),h.max(),'largest seam error',np.abs(h-coarse)[blend==0].max())
with open('trail.json','w') as f:json.dump(np.rint(h*2000).astype(int).ravel().tolist(),f,separators=(',',':'))
