"""Check the Swan Hotel against street photography and 1 m EA surface returns."""
import json
from pathlib import Path

import numpy as np
from national_grid import registration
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
    transform = registration()
    with rasterio.open('build/surface.tif') as dsm:
        assert dsm.crs.to_epsg() == 27700
        centre = origin+points.mean(axis=0)/[69060,-111260]
        i,j = dsm.index(*transform.transform(*centre))
        rows,cols = np.mgrid[i-18:i+18,j-18:j+18]
        east,north = dsm.transform*(cols.ravel()+.5,rows.ravel()+.5)
        geo = transform.transform(east,north,direction="INVERSE")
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


def skyline(path='build/swan-photo.png'):
    """Compare the complete hotel silhouette in the Fields Commercial pose."""
    from PIL import Image

    # First roof, chimney or dark trim at 30 px intervals in the 1890 px
    # photograph. Keep the samples where the narrow stack enters the sky.
    reference = np.array([32,45,58,69,82,93,104,115,124,135,145,157,169,
                          180,192,205,218,232,222,212,193,185,175,181,202,222,
                          242,264,283,291,232,342,357,421,413,410,484,502,512])
    with Image.open(path) as im:
        rgb = np.asarray(im.convert('RGB'), dtype=float)
    scale = rgb.shape[1]/1890
    red, green, blue = rgb.transpose(2,0,1)
    solid = (red > blue+9) | ((red+green+blue < 350) & (blue-red < 25))
    columns = np.rint(np.arange(360,1510,30)*scale).astype(int)
    edge = np.argmax(solid, axis=0)/scale
    measured = [round(np.median(edge[x-2:x+3])) for x in columns]
    error = abs(reference-measured)
    print('Hotel skyline, mean and maximum absolute offset in source pixels',
          round(error.mean(),2), error.max())
    assert error.mean() < 15 and error.max() < 80

    # In the fixed 1200 px game view, the hip used to bury both upper
    # panes under orange tiles. Require blue glass and the pale mullion.
    assert rgb.shape == (800,1200,3)
    left, bar, right = [rgb[301:310,x:x+3].mean(axis=(0,1)) for x in (877,887,894)]
    for pane in (left,right):
        assert pane[2]-pane[0] > 15 and bar.mean()-pane.mean() > 35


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


def landing():
    """Project the actual service-road edge into the two opposing cameras."""
    from PIL import Image
    streets = json.loads(Path('streets.json').read_text())
    grid = np.array(json.loads(Path('survey.json').read_text())['elevation']).reshape(-1,311)/100
    a, b = [175.81365, 66.62029], [181.7493, 68.86232]
    assert sum(a in face and b in face for face in streets['road']) == 1
    a, b = np.array(a), np.array(b)
    axis = (b-a)/np.linalg.norm(b-a)
    for name, eye, aim, pitch, rise, sign in [
        ('rear', [181.2,65.5], [171.76,73.17], .07, .05, -1),
        ('exit', [175.85,69.85], [180.5,67.1], -.33, .132, 1)
    ]:
        eye = np.array(eye)
        forward = (aim-eye)/np.linalg.norm(aim-eye)
        right = np.array([-forward[1],forward[0]])
        c, s = np.cos(pitch), np.sin(pitch)
        with Image.open(f'build/swan-{name}.png') as im:
            assert im.size == (1200,800)
            rgb = np.asarray(im.convert('RGB'), dtype=int)
        if name == 'rear':
            # The former overlapping paths left a grey wedge just beyond
            # the threshold. Only stone and narrow joints should remain.
            patch = rgb[638:677,491:694]
            assert (patch[:,:,0] > patch[:,:,2]+6).mean() > .97
        errors = []
        for t in np.arange(2, 5.55, .05):
            p = a+t*axis
            x, z = (p-eye)@right, (p-eye)@forward
            y = height(p,grid)+.05-height(eye,grid)-1.67-rise
            scale = 400/np.tan(np.deg2rad(33.5))/(c*z+s*y)
            col, row = int(600+scale*x), 400-scale*(c*y-s*z)
            if row > 788:
                continue
            # Sample from asphalt towards the lighter stone header.
            offsets = np.arange(-8,9)
            stripe = rgb[int(row)+sign*offsets,col-2:col+3,0]
            levels = np.median(stripe,axis=1)
            assert levels[:4].max() < 82 and levels[-4:].min() > 90
            boundary = np.argmax(levels > 85)
            errors.append(abs(int(row)+.5+sign*(offsets[boundary]-.5)-row))
        print('Swan',name,'road edge samples',len(errors),'peak error px',round(max(errors),2))
        assert len(errors) >= 30 and max(errors) < 1.5


if __name__ == '__main__':
    landing()
    old,new = compare()
    assert new.mean()<old.mean() and new.mean()<.42 and np.percentile(new,90)<.90
    skyline()
    error = facade()
    assert error.mean()<10 and error.max()<20
    ironwork()
