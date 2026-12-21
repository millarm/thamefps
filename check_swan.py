"""Compare the actual Swan Hotel collision shell to 1 m EA surface returns."""
import json
from pathlib import Path

import numpy as np
from pyproj import Transformer
import rasterio
import shapely as sh

from check_windows import height
from roofs import mesh_height


def compare():
    town = json.loads(Path('town.json').read_text())
    origin = np.array(town['origin'])
    hotel = next(b for b in town['buildings'] if b['id'] == 1035876458)
    points = np.array(hotel['points'])
    footprint = sh.Polygon(points)
    assert sh.Polygon(town['boundary']).buffer(0).contains(footprint)
    grid = np.array(json.loads(Path('survey.json').read_text())['elevation']).reshape(-1,311)/100
    with rasterio.open('build/surface.tif') as dsm:
        assert dsm.crs.to_epsg() == 27700
        centre = origin+points.mean(axis=0)/[69060,-111260]
        i,j = dsm.index(*Transformer.from_crs(4326,27700,always_xy=True).transform(*centre))
        rows,cols = np.mgrid[i-18:i+18,j-18:j+18]
        east,north = dsm.transform*(cols.ravel()+.5,rows.ravel()+.5)
        geo = Transformer.from_crs(27700,4326,always_xy=True).transform(east,north)
        samples = (np.column_stack(geo)-origin)*[69060,-111260]
        inside = sh.contains_xy(footprint.buffer(-.8),*samples.T)
        xy = samples[inside]
        observed = dsm.read(1,window=((i-18,i+18),(j-18,j+18))).ravel()[inside]
    auto = json.loads(Path('roofs.json').read_text())['1035876458']
    original = mesh_height(xy,auto)+height(points.mean(axis=0),grid)
    # The same shell includes the soffit, door jambs and roof. Use the
    # uppermost intersection at each pixel centre, in metres above datum.
    shell = json.loads(Path('build/swan-shell.json').read_text())
    top = np.full(len(xy),np.nan)
    for tri in shell:
        layer = mesh_height(xy,dict(vertices=tri,faces=[0,1,2],base=0))
        top = np.fmax(top,layer)
    assert len(xy)>100 and np.isfinite(top).all()
    for label,model in [('Single gable',original),('Rebuilt hotel',top)]:
        residual = abs(model-observed)
        print(label,len(xy),'samples, median, mean and p90 errors in metres',
              np.round([np.median(residual),residual.mean(),np.percentile(residual,90)],3))
    return abs(original-observed),abs(top-observed)


if __name__ == '__main__':
    old,new = compare()
    assert new.mean()<old.mean()
