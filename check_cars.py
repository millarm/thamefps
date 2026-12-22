"""Audit parking slopes, capture placement, all six environment faces and car renders."""
import json
import warnings
import xml.etree.ElementTree as ET
from itertools import combinations
from shapely.geometry import LineString, Point, Polygon
from check_windows import height

import numpy as np
import shapely as sh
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
drives=json.load(open('drive_cars.json'))
# Shared reflections for the kerbside cars follow the individual ones.
count=160+len(drives)+8
assert len(probes)>count and probes.shape[1]==3 and np.isfinite(probes).all()
shared=probes[count:]
probes=probes[:count]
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
for key,p in zip(mapped,np.vstack((centres[:4],centres[78:90]))):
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
# Check the estimated Upper High Street layout independently against the
# source parking polygon, the eight trees and every mapped aisle.
def project(node):
    return (np.asarray(nodes[str(node)])-town['origin'])*[69060,-111260]

def way(key):
    return np.array([project(n.get('ref')) for n in root.find(f"way[@id='{key}']").findall('nd')])

lot=Polygon(way(37992314))
trees=np.array([project(key) for key in [9543991212,9543991132,9543991047,9543991313,
                                         9543991251,9543991176,9543991089,9543991127]])
aisles=[LineString(way(i)) for i in [1035876476,*range(359269815,359269822)]]
axis=np.diff(way(359269815),axis=0)[0]
axis/=np.linalg.norm(axis)
normal=axis[::-1]*[-1,1]
slots=[]
for tree,n in zip(trees,[9,9,8,7,6,5,3,2]):
    for side in (-1,1):
        for i in range(n):
            pos=tree+axis*(1.46+2.49*(i+.5))+normal*2.42*side
            slots.append(pos)
assert len(slots)==98
bounds=Polygon(town['boundary'])
clearance=[]
used=set()
for p in centres[90:150]:
    nearest=np.linalg.norm(slots-p,axis=1)
    assert nearest.min()<.025 and nearest.argmin() not in used
    used.add(nearest.argmin())
    envelope=Polygon([p+i*2.144*normal+j*1.101*axis for i,j in [(-1,-1),(1,-1),(1,1),(-1,1)]])
    assert lot.covers(envelope) and bounds.covers(envelope)
    assert all(envelope.distance(Point(tree))>1 for tree in trees)
    clearance.append(min(envelope.distance(line) for line in aisles))
    bodies.append(envelope)
print('Upper High Street vehicles and minimum distance to aisle centreline',len(used),round(min(clearance),3))
assert len(used)==60 and min(clearance)>2.8

# The Church Road cars are staged along the mapped road, not marked bays.
# Verify the full bodies including mirrors clear both kerbs, and preserve
# a continuous three-metre lane west of all four cars.
network=json.load(open('streets.json'))
kerb=LineString([[-288.75655,-227.94104],[-272.68854,-260.32361]])
direction=np.diff(np.asarray(kerb.coords),axis=0)[0]/kerb.length
west=direction[::-1]*[1,-1]
road=sh.polygons(np.asarray(network['road']))
asphalt=sh.union_all(road[sh.intersects(road,kerb.buffer(7))]).buffer(.0001)
route=LineString([kerb.interpolate(d).coords[0]+3.88*west for d in [3,32]])
lane=route.buffer(1.5,cap_style='flat')
assert asphalt.covers(lane)
for p in centres[150:154]:
    body=Polygon([p+i*2.144*direction+j*1.101*west for i,j in [(-1,-1),(1,-1),(1,1),(-1,1)]])
    assert asphalt.covers(body) and bounds.covers(body)
    assert 8<kerb.project(Point(p))<30 and body.disjoint(lane)
    bodies.append(body)
print('Church Road vehicle envelopes on asphalt, free lane width 3 m')

# Units 18–20. Include the mirror envelope and test against the actual
# centreline and width of every nearby mapped access road.
corner = np.array([671.72,892.03])
along = np.array([10.1,-43.49])
along /= np.linalg.norm(along)
across = along[::-1]*[-1,1]
roads = [(LineString(r['points']),r['width']/2) for r in town['roads']
         if len(r['points'])>=2 and LineString(r['points']).distance(Point(corner))<55]
margins = []
for slot,p in zip([0,2,6,9,10,14],centres[154:160]):
    expected = corner+(2.2+(slot+.5)*2.54)*along+4.56*across
    assert np.linalg.norm(p-expected)<.001
    body = Polygon([p+i*2.144*across+j*1.101*along for i,j in [(-1,-1),(1,-1),(1,1),(-1,1)]])
    assert bounds.covers(body)
    bay = Polygon([corner+(2.2+(slot+i)*2.54)*along+z*across for i,z in [(0,2.08),(1,2.08),(1,7.04),(0,7.04)]])
    assert bay.covers(body)
    margins.append(min(body.distance(line)-half for line,half in roads))
    bodies.append(body)
print('Bertie Court minimum mirror envelope clearance from road edge (m)',round(min(margins),3))
assert min(margins)>.8

# Units 9–17. Check the occupied spaces independently of the Swift
# allocator, including the two deliberately empty bays under Unit 16.
corner = np.array([608.35,784.42])
along = np.array([138.63,32.33])
along /= np.linalg.norm(along)
across = along[::-1]*[-1,1]
roads = [(LineString(r['points']),r['width']/2) for r in town['roads']
         if len(r['points'])>=2 and LineString(r['points']).distance(Point(corner))<155]
margins = []
for x,p in zip([1.525,4.075,22.575,69.465,72.515,98.175,106.325,108.875],centres[-8:]):
    expected = corner+x*along+4.6*across
    assert np.linalg.norm(p-expected)<.001
    body = Polygon([p+i*2.144*across+j*1.101*along for i,j in [(-1,-1),(1,-1),(1,1),(-1,1)]])
    bay = Polygon([expected+i*2.5*across+j*1.275*along for i,j in [(-1,-1),(1,-1),(1,1),(-1,1)]])
    assert bounds.covers(body) and bay.covers(body)
    for a,z in [(17.40,6.84),(43.96,11.27),(45.62,4.77),(70.43,10.61)]:
        assert body.distance(Point(corner+a*along+z*across))>1.30
    margins.append(min(body.distance(line)-half for line,half in roads))
    bodies.append(body)
print('Bertie north minimum mirror envelope clearance from road edge (m)',round(min(margins),3))
assert min(margins)>2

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
errors=abs(raw-fine)
# Retain the original yard checks. The two additional bays lie within
# four metres of the north seam of the 2 m terrain grid.
assert mask[:-8].sum()==36 and mask[-8:].sum()==2
assert errors[:-2].max()<.025 and np.percentile(errors[:-2],95)<.02
assert errors[-2:].max()<.03


def image(name):
    with warnings.catch_warnings():
        warnings.simplefilter('ignore', NotGeoreferencedWarning)
        with rasterio.open(name) as src:
            return src.read([1,2,3])


# Reproject occupied and empty bay centres into the high camera render.
# Windscreens, roof edges and trim break up the surface more than the tarmac.
eye=np.array([164.13,141.41])
east=np.array([.78,.626])
east/=np.linalg.norm(east)
south=east[::-1]*[-1,1]
plan=image('build/upperpark-plan.png').astype(float)
focal=400/np.tan(np.deg2rad(27))
samples=[[],[]]
for i,p in enumerate(slots):
    occupied=i in used
    h=height(eye,base)+102-height(p,base)-(1.45 if occupied else .034)
    x,y=np.rint([600,400]+focal*((p-eye)@np.stack([east,south]).T)/h).astype(int)
    patch=plan[:,y-6:y+7,x-11:x+12]
    assert patch.shape==(3,13,23)
    samples[int(occupied)].append(patch.mean(axis=0).std())
empty,parked=map(np.asarray,samples)
print('Overhead median contrast, empty / occupied',np.median(empty),np.median(parked))
assert (parked>10).sum()>=57 and np.median(parked)>np.median(empty)+10

atlas=image('Vehicles.jpg')
tiles=len(probes)+len(shared)
rows=(tiles+5)//6
assert atlas.shape==(3,rows*128,4608)
faces=atlas.reshape(3,rows,128,6,6,128).transpose(1,3,4,0,2,5).reshape(rows*6,6,3,128,128)[:tiles]
sky,ground=faces[:,4].mean(axis=(1,2,3)),faces[:,5].mean(axis=(1,2,3))
assert (sky-ground).min()>25
assert faces[:,:4].std(axis=(2,3,4)).min()>18
print('Vehicle views',len(faces)*6,'minimum sky to ground contrast',round((sky-ground).min(),2))
for label in ['upperpark-swan','upperpark-west','upperpark-east','upperpark-aisle','hatch-front','projector','hatch-nose','hatch-tail','hatch-side','alloy','parking','bays-west','bays-east','bays-post','bays-charge','bays-plan','start-5','stop-7','business-park']:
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

# OSM footway 40521403 originally ran straight through two newer
# charging spaces. Compare the original strip with the narrow part of
# the new crossing still exposed between the bay paint and raised kerb.
way = root.find("way[@id='40521403']")
points = (np.array([nodes[n.get('ref')] for n in way.findall('nd')])-town['origin'])*[69060,-111260]
a,b = points[3:5].round(2)
axis = (b-a)/np.linalg.norm(b-a)
normal = axis[::-1]*[-1,1]
old = LineString([a,b])
crossing = LineString([a,a+axis*1.1+normal*2,b-axis*1.1+normal*2,b])
spaces = [Polygon(bays[key]) for key in town['charging']]
assert sum(old.intersects(bay) for bay in spaces)==2
clearance = min(crossing.distance(bay) for bay in spaces)-.9
assert clearance>.18

# Sample off centre to avoid the green plug symbol in the open bay.
section = a+np.linspace(2.4,6.45,100)[:,None]*axis
def warmth(shift):
    x,y=pixels(section+shift*normal).T
    return np.median(plan[0,y,x]-plan[2,y,x])
print('Crossing clearance (m), red minus blue on former and revised path',round(clearance,3),warmth(.55),warmth(1.25))
assert warmth(1.25)>warmth(.55)+5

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

# The first car must read OY18 DQV from both directions. Check the sizes,
# open and enclosed counters and orientation on actual shaded bumper panels.
from scipy.ndimage import label as components
masks=[]
for face,centre in [('front',356),('rear',386)]:
    panel=image('build/plate-'+face+'.png')[:,centre-44:centre+44,390:810]
    r,g,b=panel[:,20:64,:7].mean(axis=(1,2))
    if face=='front':
        assert min(r,g,b)>110 and max(r,g,b)-min(r,g,b)<25
    else:
        assert r>185 and g>130 and b<80
    mask=panel[0]<72
    runs=np.flatnonzero(np.diff(np.r_[False,mask.sum(axis=0)>5,False])).reshape(-1,2)
    assert len(runs)==7
    widths=runs[:,1]-runs[:,0]
    gaps=runs[1:,0]-runs[:-1,1]
    assert 20<=widths[2]<=29 and np.all((np.delete(widths,2)>=39)&(np.delete(widths,2)<=49))
    assert 28<=gaps[3]<=36 and np.all((np.delete(gaps,3)>=7)&(np.delete(gaps,3)<=16))
    holes=[]
    for left,right in runs:
        glyph=np.pad(mask[:,left:right],1)
        regions,n=components(~glyph)
        holes.append(int((np.bincount(regions.ravel())[2:]>30).sum()))
    print(face,'plate holes',holes,'widths',widths,'gaps',gaps)
    assert holes==[1,0,0,2,1,1,0]
    # The Y must fork at the top, with a single stem below it.
    left,right=runs[1]
    stem=mask[:,left+16:right-16]
    assert stem[53:69].mean()>.8 and stem[13:23].mean()<.15
    masks.append(mask)
assert max(np.corrcoef(masks[0].ravel(),np.roll(masks[1],dy,axis=0).ravel())[0,1]
           for dy in range(-5,6))>.84
