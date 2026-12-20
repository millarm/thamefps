"""Fit the Watkins Bridge channel to EA ground returns, with OSM reach boundaries."""
import json
import numpy as np
from pyproj import Transformer
import rasterio
from scipy.ndimage import map_coordinates, gaussian_filter1d
from scipy.spatial import cKDTree

town=json.load(open('town.json'))
lon,lat=town['origin']
project=Transformer.from_crs(4326,27700,always_xy=True)
with rasterio.open('build/ground.tif') as dtm:
    assert dtm.crs.to_epsg()==27700 and tuple(dtm.bounds)==(469000,204700,472300,207100)
    grid=dtm.read(1)
def ground(x,z):
    a,b=project.transform(lon+x/69060,lat-z/111260)
    return map_coordinates(grid,[207100-b-.5,a-469000-.5],order=1).astype(float)
start,end=[-497.38,410.34],[-470.71,353.07]
line=next(s for s in town['streams'] if start in s and end in s)
points=np.array(line[line.index(start):line.index(end)+1])
along=np.r_[0,np.cumsum(np.linalg.norm(np.diff(points,axis=0),axis=1))]
d=np.concatenate([np.linspace(a,b,round((b-a)*4),endpoint=False) for a,b in zip(along,along[1:])]+[along[-1:]])
axis=np.column_stack([np.interp(d,along,c) for c in points.T])
u=np.gradient(gaussian_filter1d(axis,5,axis=0),axis=0)
u/=np.linalg.norm(u,axis=1)[:,None]
n=np.stack([-u[:,1],u[:,0]],axis=1)
# Use the centre of the depression, weighting deeper returns more heavily.
offset=np.linspace(-6,6,97)
profile=ground(*(axis[:,None,:]+offset[None,:,None]*n[:,None,:]).transpose(2,0,1))
wet=np.clip(62.67-profile,0,.42)
ok=wet.sum(axis=1)>0.01
assert ok.mean()>.85
print("Interpolated sections",sum(~ok))
def smooth(t):
    t=np.clip(t,0,1)
    return t*t*(3-2*t)
blend=smooth(np.minimum(d,along[-1]-d)/8)
shift=gaussian_filter1d(np.interp(d,d[ok],(wet[ok]*offset).sum(axis=1)/wet[ok].sum(axis=1)),5)*blend
centre=axis+shift[:,None]*n
# Use the near-water contour to estimate width. Interpolate through the
# bridge shadow where the DTM connects both banks across the opening.
radius=gaussian_filter1d((profile<62.56).sum(axis=1)*.0625,4)
radius=np.clip(radius,1.34,2.52)
radius=1.9+(radius-1.9)*blend
level=62.55-d*.001
z,x=np.mgrid[340:420.1:.5,-510:-449.9:.5]
base=np.array(json.load(open('survey.json'))['elevation']).reshape(225,311)/100
i=np.floor(x/10+155).astype(int);j=np.floor(z/10+110).astype(int)
p=x/10+155-i;q=z/10+110-j
coarse=np.where(p+q<=1,(1-p-q)*base[j,i]+p*base[j,i+1]+q*base[j+1,i],
               (p+q-1)*base[j+1,i+1]+(1-p)*base[j+1,i]+(1-q)*base[j,i+1])
raw=ground(x,z)
h=coarse+(raw-coarse)*smooth(np.minimum.reduce([x+510,-450-x,z-340,420-z])/7)
dist,k=cKDTree(centre).query(np.stack([x,z],axis=-1))
edge=dist-radius[k]
# Fill isolated low pockets at the margins, cut through interpolated
# obstructions and let the measured bank grade take over above the lip.
bed=level[k]+np.clip(edge*.39,-.32,.19)
bank=np.where(edge<0,np.minimum(h,bed),np.maximum(h,bed))
bank+=(bed-bank)*smooth((.85-abs(edge))/.72)
h+=(bank-h)*blend[k]*smooth((2.3-edge)/1.4)
# Keep the timber approaches flush with the walking surface.
for a,y in [([-488.35,377.83],62.90),([-479.12,382.29],63.06)]:
    h+=(y-.055-h)*smooth((1.85-np.hypot(x-a[0],z-a[1]))/.95)
saved=np.rint(h*2000).astype(int)
rim=(x==-510)|(x==-450)|(z==340)|(z==420)
assert np.max(abs(saved[rim]/2000-coarse[rim]))<1e-6
rows=np.column_stack([centre,n,radius,level,blend])
indices=np.searchsorted(d,along)
runs=[dict(a=a.tolist(),b=b.tolist(),rows=rows[l:r+1].round(6).tolist())
      for a,b,l,r in zip(points,points[1:],indices,indices[1:])]
with open('banks.json','w') as f:
    json.dump(dict(elevation=saved.ravel().tolist(),runs=runs),f,separators=(',',':'))
print('Span, sections, width range, largest centre correction',along[-1],len(rows),radius.min()*2,radius.max()*2,max(abs(shift)))
print('Ground errors (median, p95 m) within 5 m of channel')
for v in [coarse,saved/2000]:
    print(np.percentile(abs(v-raw)[dist<5],[50,95]))
