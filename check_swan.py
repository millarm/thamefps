"""Check the Swan Hotel against street photography and 1 m EA surface returns."""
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


def facade(path='build/swan-photo.png'):
    """Locate sash sills in the oblique Fields Commercial view."""
    from PIL import Image
    from scipy.ndimage import uniform_filter1d

    image = np.asarray(Image.open(path).convert('RGB')).astype(float)
    scale = len(image)/1260
    assert image.shape[1] == round(1890*scale)
    white = (image.min(axis=2)>160) & (np.ptp(image,axis=2)<53)
    # Centre x, measured y and half span of the white band in the 1890 x
    # 1260 source. Use columns inside each jamb to exclude the side trim.
    anchors = [(692,614,54), (916,647,37), (1242,682,32), (1431,703,19),
               (1522,715,17), (684,914,55), (915,913,42), (1433,909,21), (1522,912,17)]
    errors = []
    for x,y,w in anchors:
        strip = white[:,round((x-w)*scale):round((x+w)*scale)]
        score = uniform_filter1d(strip.mean(axis=1),5)
        radius = 70 if y<800 else 120
        start = round((y-radius)*scale)
        peaks = np.flatnonzero(score[start:round((y+radius)*scale)]>.56)+start
        assert len(peaks)>1, (x,y)
        groups = np.split(peaks,np.flatnonzero(np.diff(peaks)>1)+1)
        # Prefer the thickest continuous light strip over thin glazing bars.
        sill = max(groups,key=lambda g:score[g].sum())
        errors.append(sill.mean()/scale-y)
    print('Sill offsets in source pixels', np.round(errors,1))
    print('Mean absolute vertical offset', round(np.abs(errors).mean(),2))
    return np.abs(errors)


def ironwork():
    from PIL import Image

    # The board is dark with a pale swan. The flag below it has a navy
    # ground and red cross. Sample well away from sky and brick surrounds.
    with Image.open('build/swan-iron.png') as im:
        assert im.size == (1200,800)
        photo = np.asarray(im.convert('RGB')).astype(float)
    board = photo[287:423,375:430]
    flag = photo[488:647,320:503]
    assert (board.max(2)<60).mean()>.48
    assert ((board.min(2)>73) & (np.ptp(board,axis=2)<25)).mean()>.15
    red = (flag[:,:,0]-flag[:,:,2]>45).mean()
    blue = (flag[:,:,2]-flag[:,:,0]>35).mean()
    print('Flag red and blue fractions', round(red,3), round(blue,3))
    assert red>.10 and blue>.045


if __name__ == '__main__':
    old,new = compare()
    assert new.mean()<old.mean()
    error = facade()
    assert error.mean()<10 and error.max()<20
    ironwork()
