"""Audit parking slopes, capture placement, all six environment faces and car renders."""
import json
import warnings

import numpy as np
from pyproj import Transformer
import rasterio
from rasterio.errors import NotGeoreferencedWarning
from scipy.ndimage import map_coordinates


def heights(grid,x,z):
    i,j=np.floor(x).astype(int),np.floor(z).astype(int)
    p,q=x-i,z-j
    return np.where(p+q<=1,(1-p-q)*grid[j,i]+p*grid[j,i+1]+q*grid[j+1,i],
                    (p+q-1)*grid[j+1,i+1]+(1-p)*grid[j+1,i]+(1-q)*grid[j,i+1])


town=json.load(open('town.json'))
probes=np.array(json.load(open('Vehicles.json')))
assert probes.shape==(78,3) and np.isfinite(probes).all()
centres=probes[:,[0,2]]
for i,bay in enumerate([0,1,3,4]):
    assert np.linalg.norm(np.mean(town['bays'][bay],axis=0)-centres[i])<.001

# Compare the two terrain meshes with the source DTM under the parked cars.
lon,lat=town['origin']
base=np.array(json.load(open('survey.json'))['elevation']).reshape(225,311)/100
yard=np.array(json.load(open('yard.json'))).reshape(86,46)/2000
x,z=centres.T
mask=(x>682)&(x<768)&(z>812)&(z<978)
x,z=x[mask],z[mask]
gx,gy=Transformer.from_crs(4326,27700,always_xy=True).transform(lon+x/69060,lat-z/111260)
with rasterio.open('build/ground.tif') as dtm:
    raw=map_coordinates(dtm.read(1),[207100-gy-.5,gx-469000-.5],order=1)
fine=heights(yard,(x-680)/2,(z-810)/2)
coarse=heights(base,x/10+155,z/10+110)
for label,g in [('town',coarse),('yard',fine)]:
    print(label,len(x),'cars, median, p95 and max height error (m)',np.percentile(abs(raw-g),[50,95,100]))
assert len(x)==33 and max(abs(raw-fine))<.025
assert np.percentile(abs(raw-fine),95)<.02


def image(name):
    with warnings.catch_warnings():
        warnings.simplefilter('ignore', NotGeoreferencedWarning)
        with rasterio.open(name) as src:
            return src.read([1,2,3])


atlas=image('Vehicles.jpg')
assert atlas.shape==(3,1664,4608)
faces=atlas.reshape(3,13,128,6,6,128).transpose(1,3,4,0,2,5).reshape(78,6,3,128,128)
sky,ground=faces[:,4].mean(axis=(1,2,3)),faces[:,5].mean(axis=(1,2,3))
assert (sky-ground).min()>25
assert faces[:,:4].std(axis=(2,3,4)).min()>18
print('Vehicle views',len(faces)*6,'minimum sky to ground contrast',round((sky-ground).min(),2))
for label in ['hatch-front','hatch-tail','hatch-side','alloy','parking','start-5','stop-7','business-park']:
    r,g,b=image('build/'+label+'.png')
    assert not np.any((r>248)&(g<5)&(b>248)),label
    if label=='hatch-tail':
        amber=(r>140)&(g>95)&(g<218)&(b<86)
        red=(r>128)&(g<64)&(b<70)
        plate=amber[465:507,789:855].sum()
        lamps=red[398:446,728:904].sum()
        print('Amber rear plate and red lamp pixels',plate,lamps)
        assert plate>850 and lamps>1000
    if label=='hatch-front':
        glass=(b.astype(float)-r)[293:367,500:630]
        assert glass.mean()>40 and r[293:367,500:630].std()>25
    if label=='alloy':
        spokes=r[290:520,450:730]
        assert spokes.std()>40 and (spokes<55).sum()>8000
