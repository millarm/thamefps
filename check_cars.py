"""Audit parking slopes, capture placement, all six environment faces and car renders."""
import json
import warnings
import xml.etree.ElementTree as ET
from itertools import combinations
from shapely.geometry import Polygon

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
assert probes.shape==(90,3) and np.isfinite(probes).all()
centres=probes[:,[0,2]]
bays=dict(zip(town['bayIDs'],np.array(town['bays'])))
assert len(bays)==27 and set(town['charging'])==set(range(1559129773,1559129785))
# Check the projected corners against the original OSM ways independently
# of the order in which the map importer encountered them.
root=ET.parse('thame.osm')
nodes={n.get('id'):[float(n.get('lon')),float(n.get('lat'))] for n in root.findall('node')}
seen=set()
for way in root.findall('way'):
    key=int(way.get('id'))
    if key in bays:
        coords=np.array([nodes[n.get('ref')] for n in way.findall('nd')])
        assert np.array_equal(coords[0],coords[-1])
        projected=(coords[:-1]-town['origin'])*[69060,-111260]
        assert abs(bays[key]-projected).max()<.00501
        seen.add(key)
assert seen==set(bays)
mapped=[1038782275,1038782276,1038782278,1038782279,
        1038782282,1038782283,1038782285,1038782286,1038782287,1038782289,
        1559129773,1559129776,1559129777,1559129780,1559129781,1559129783]
bodies=[]
for key,p in zip(mapped,np.vstack((centres[:4],centres[78:]))):
    bay=bays[key]
    sides=np.roll(bay,-1,axis=0)-bay
    axis=sides[np.argmax(np.linalg.norm(sides,axis=1))] if key in town['charging'] else sides[1]
    axis=axis/np.linalg.norm(axis)
    normal=axis[::-1]*[-1,1]
    delta=p-bay.mean(axis=0)
    offset=.216 if key in town['charging'] else 0
    assert abs(abs(delta@axis)-offset)<.001 and abs(delta@normal)<.001
    def footprint(a,b):
        return Polygon([p+i*a*axis+j*b*normal for i,j in [(-1,-1),(1,-1),(1,1),(-1,1)]])
    assert Polygon(bay).covers(footprint(1.31,.768)),key
    # Conservatively include the plate faces and full mirror span.
    bodies.append(footprint(2.144,1.101))
gap=min(a.distance(b) for a,b in combinations(bodies,2))
print('Minimum separation of mapped vehicle envelopes (m)',round(gap,3))
assert gap>.15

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
rows=len(probes)//6
assert atlas.shape==(3,rows*128,4608)
faces=atlas.reshape(3,rows,128,6,6,128).transpose(1,3,4,0,2,5).reshape(len(probes),6,3,128,128)
sky,ground=faces[:,4].mean(axis=(1,2,3)),faces[:,5].mean(axis=(1,2,3))
assert (sky-ground).min()>25
assert faces[:,:4].std(axis=(2,3,4)).min()>18
print('Vehicle views',len(faces)*6,'minimum sky to ground contrast',round((sky-ground).min(),2))
for label in ['hatch-front','projector','hatch-nose','hatch-tail','hatch-side','alloy','parking','bays-west','bays-east','bays-post','bays-charge','bays-plan','start-5','stop-7','business-park']:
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

# Reproject the bay lines onto the downward-looking Southern Road render.
# Only the empty bays have fully visible plug symbols and unobstructed edges.
plan=image('build/bays-plan.png').astype(float)
eye=np.array([-79.5,65.99])
def elevation(p):
    return heights(base,p[...,0]/10+155,p[...,1]/10+110)

def pixels(points):
    scale=400/np.tan(np.deg2rad(27))/(22+elevation(eye)-elevation(points)-.054)
    return np.rint([600,400]+(points-eye)*scale[...,None]).astype(int)

coverage=[]
for key in sorted(set(town['charging'])-set(mapped)):
    bay=bays[key]
    x,y=pixels(bay.mean(axis=0))
    r,g,b=plan[:,y-25:y+25,x-25:x+25]
    assert ((g-r>27)&(g>b)).sum()>950,key
    assert ((r>140)&(g>140)&(r>b)).sum()>90,key
    for a,b in zip(bay,np.roll(bay,-1,axis=0)):
        points=np.linspace(a,b,60)
        x,y=pixels(points).T
        r,g,blue=plan[:,y,x]
        # Car shadows cool the paint. Compare with adjacent tarmac
        # 12 cm inside the same bay under similar illumination.
        normal=(b-a)[::-1]*[1,-1]/np.linalg.norm(b-a)
        if normal@(bay.mean(axis=0)-a)<0:
            normal=-normal
        ix,iy=pixels(points+.12*normal).T
        coverage.append(((r>100)&(g>100)&(r-plan[0,iy,ix]>28)).mean())
print('Visible fraction of empty charging bay lines, median and minimum',np.median(coverage),min(coverage))
assert np.median(coverage)>.85 and min(coverage)>.35

# Compare the four blue projector centres with their dark cups and bevels.
nose=image('build/hatch-nose.png').astype(float)
for x in [371,410,789,827]:
    crop=nose[:,364:394,x-15:x+15]
    light=crop.mean(axis=0)
    red,green,blue=crop[:,13:18,13:18].mean(axis=(1,2))
    assert light.min()<45 and light.max()>140 and blue-red>24 and green>90
# Exclude the bright surround when counting the four horizontal slats.
grille=nose[:,380:443,564:636].mean(axis=(0,2))
assert np.count_nonzero(np.diff((grille>75).astype(int))==1)==4
assert (grille<18).sum()>34
wheel=image('build/alloy.png').astype(float)
y,x=np.indices(wheel.shape[1:])
radius=np.hypot((x-607)/.974,y-382)
annulus=(radius>63)&(radius<119)
rotor=(wheel[0]-wheel[2]>4)&annulus
spokes=(wheel.mean(axis=0)>135)&annulus
print('Exposed brake disc and bright spoke pixels',rotor.sum(),spokes.sum())
assert rotor.sum()>8000 and spokes.sum()>6000
