"""Check the modelled Health Centre against the metre survey near East Street."""
import json
from pathlib import Path

import numpy as np
import rasterio
import shapely as sh
import roofs
from check_windows import height
from national_grid import registration


def check():
    town=json.loads(Path('town.json').read_text())
    survey=json.loads(Path('survey.json').read_text())
    roofs.lon,roofs.lat=town['origin']
    site=next(b for b in town['buildings'] if b['id']==98168987)
    outline=sh.Polygon(site['points'])
    base=height(np.mean(site['points'],axis=0),np.array(survey['elevation']).reshape(-1,311)/100)
    with rasterio.open('build/surface.tif') as d:
        roofs.grid=d.transform
        roofs.surface=d.read(1)-base
    xy,observed,_=roofs.samples(outline,registration())
    model=json.loads(Path('roofs.json').read_text())['98168987']
    assert model==json.loads(json.dumps(roofs.clinic_roof(site['points'])))
    v=np.array(model['vertices'])
    triangles=sh.polygons(v[np.reshape(model['faces'],(-1,3)),:2])
    assert outline.symmetric_difference(sh.union_all(triangles)).area<.001
    assert abs(outline.area-sh.area(triangles).sum())<.001
    edges=v[np.reshape(model['edges'],(-1,2)),:2]
    assert abs(np.linalg.norm(edges[:,0]-edges[:,1],axis=1).sum()-outline.length)<.001
    predicted=roofs.mesh_height(xy,model)
    old=abs(observed-4.012)
    new=abs(observed-predicted)
    print(len(observed),'samples above the building datum',base)
    for name,e in [('flat',old),('clinic',new)]:
        print(name,'median, mean, p90',np.median(e),np.mean(e),np.percentile(e,90))
    assert np.isfinite(new).all() and np.mean(new)<np.mean(old)


if __name__=='__main__':
    check()
