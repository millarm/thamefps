"""Compare the modelled school roofs with the EA surface and the mapped outlines.

Run after --test --render, with the EA rasters in build. The block heights were
read from the same survey, so this is a fit check and not independent evidence."""
import json
from pathlib import Path
import numpy as np, rasterio, shapely as sh
from shapely.ops import unary_union
from national_grid import registration

SITES={
    'lower':([105272218,105272650,105272654,105273340,105273344,105273495,105274478,
              105274482,105274485,331926944,331926951,331926952,804723605],0.98),
    'upper':([168205991,168205992,168206000,168206002,168206004,168206688,168206690,
              331926937,729719312],0.98),
    'hampden':([331922857,331922864,331922866,331922867,9000000739],0.98),
    'barley':([105355171,105355174,105355180,105355184,105355313,105355773,105356034,105356930,105356935],0.98),
    'josephs':([97682968,152403605,152660478,168207203],0.98)}
town=json.load(open('town.json'));lon,lat=town['origin'];grid=registration()
buildings=town['buildings']+json.load(open('survey.json'))['buildings']
for name,(IDS,cover) in SITES.items():
    tris=np.array(json.load(open('build/'+name+'-school-roofs.json')))
    plan=[sh.Polygon(t[:,:2]) for t in tris]
    outline={b['id']:sh.Polygon(b['points']).buffer(0) for b in buildings if b['id'] in IDS}
    assert len(outline)==len(IDS)
    # Some outlines are corrected to the survey when the game loads.
    fitted=Path('build/'+name+'-school-outlines.json')
    if fitted.exists(): outline.update({int(i):sh.Polygon(p) for i,p in json.load(open(fitted)).items()})
    assert set(outline)==set(IDS)
    roof=unary_union([p.buffer(0.02) for p in plan]);mapped=unary_union(list(outline.values()))
    missing,extra=mapped.difference(roof).area,roof.difference(mapped).area
    print(name,f'Outline {mapped.area:.0f} m2, not roofed {missing:.0f} m2, beyond outline {extra:.0f} m2')
    assert missing<0.02*mapped.area and extra<0.03*mapped.area

    with rasterio.open('build/surface.tif') as f: surface=f.read(1);index=f.index
    x0,y0,x1,y1=mapped.bounds
    pts=np.stack(np.meshgrid(np.arange(x0,x1),np.arange(y0,y1)),-1).reshape(-1,2)
    inner=mapped.buffer(-1.5);pts=np.array([p for p in pts if inner.contains(sh.Point(p))])
    top=np.full(len(pts),-np.inf)
    for t in tris:
        a,b,c=t;m=np.array([b[:2]-a[:2],c[:2]-a[:2]]).T
        if abs(np.linalg.det(m))<1e-6: continue
        u=np.linalg.solve(m,(pts-a[:2]).T).T
        hit=(u>=-1e-6).all(1)&(u.sum(1)<=1+1e-6)
        top[hit]=np.maximum(top[hit],a[2]+u[hit]@np.array([b[2]-a[2],c[2]-a[2]]))
    ok=np.isfinite(top)
    # The outlines and the survey can differ by up to a metre in plan. Find that
    # shift first, so that steep roofs are judged on height.
    def heights(dx,dz):
        e,n=grid.transform(lon+(pts[ok,0]+dx)/69060,lat-(pts[ok,1]+dz)/111260)
        return np.array([surface[index(a,b)] for a,b in zip(e,n)])
    steps=np.arange(-1,1.01,0.25)
    dx,dz=min(((a,b) for a in steps for b in steps),key=lambda s:np.abs(top[ok]-heights(*s)).mean())
    assert np.hypot(dx,dz)<1.1
    error=np.abs(top[ok]-heights(dx,dz))
    print(name,f'{ok.sum()} surface samples, survey shift {dx:+.2f} m east {dz:+.2f} m south, median error {np.median(error):.2f} m, 90th percentile {np.percentile(error,90):.2f} m')
    assert ok.mean()>cover and np.median(error)<0.15 and np.percentile(error,90)<0.8
