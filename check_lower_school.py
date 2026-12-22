"""Compare the Lower School roofs with the EA surface and the mapped outlines.

Run after --test --render, with the EA rasters in build. The block heights were
read from the same survey, so this is a fit check and not independent evidence."""
import json
import numpy as np, rasterio, shapely as sh
from shapely.ops import unary_union
from national_grid import registration

IDS=[105272218,105272650,105272654,105273340,105273344,105273495,105274478,
     105274482,105274485,331926944,331926951,331926952,804723605]
town=json.load(open('town.json'));lon,lat=town['origin'];grid=registration()
tris=np.array(json.load(open('build/lower-school-roofs.json')))
plan=[sh.Polygon(t[:,:2]) for t in tris]
outline={b['id']:sh.Polygon(b['points']).buffer(0) for b in town['buildings'] if b['id'] in IDS}
assert len(outline)==len(IDS)
roof=unary_union([p.buffer(0.02) for p in plan]);mapped=unary_union(list(outline.values()))
missing,extra=mapped.difference(roof).area,roof.difference(mapped).area
print(f'Outline {mapped.area:.0f} m2, not roofed {missing:.0f} m2, beyond outline {extra:.0f} m2')
assert missing<0.02*mapped.area and extra<0.03*mapped.area

with rasterio.open('build/surface.tif') as f: surface=f.read(1);index=f.index
old=json.load(open('roofs.json'))
x0,y0,x1,y1=mapped.bounds
pts=np.stack(np.meshgrid(np.arange(x0,x1),np.arange(y0,y1)),-1).reshape(-1,2)
inner=mapped.buffer(-1.5);pts=np.array([p for p in pts if inner.contains(sh.Point(p))])
e,n=grid.transform(lon+pts[:,0]/69060,lat-pts[:,1]/111260)
seen=np.array([surface[index(a,b)] for a,b in zip(e,n)])
top=np.full(len(pts),-np.inf)
for t in tris:
    a,b,c=t;m=np.array([b[:2]-a[:2],c[:2]-a[:2]]).T
    if abs(np.linalg.det(m))<1e-6: continue
    u=np.linalg.solve(m,(pts-a[:2]).T).T
    hit=(u>=-1e-6).all(1)&(u.sum(1)<=1+1e-6)
    top[hit]=np.maximum(top[hit],a[2]+u[hit]@np.array([b[2]-a[2],c[2]-a[2]]))
ok=np.isfinite(top);error=np.abs(top[ok]-seen[ok])
print(f'{ok.sum()} surface samples, median error {np.median(error):.2f} m, 90th percentile {np.percentile(error,90):.2f} m')
assert ok.mean()>0.98 and np.median(error)<0.15 and np.percentile(error,90)<0.8
