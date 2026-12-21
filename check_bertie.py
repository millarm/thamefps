"""Measure the two fitted Bertie Road ranges against OS and EA data."""
import json
from pathlib import Path

import numpy as np
from PIL import Image
import rasterio
import shapefile
import shapely as sh

from check_windows import height
from national_grid import registration
from roofs import mesh_height


def read(name):
    return json.loads(Path(name+'.json').read_text())


def check():
    town, roofs = read('town'), read('roofs')
    grid = np.array(read('survey')['elevation']).reshape(-1,311)/100
    transform = registration()
    origin, scale = np.array(town['origin']), np.array([69060,-111260])
    boundary = sh.Polygon(town['boundary']).buffer(0)
    layer = 'build/os.zip/OS OpenMap Local (ESRI Shape File) SP/data/SP_Building.shp'
    with shapefile.Reader(layer) as src, rasterio.open('build/surface.tif') as dsm:
        assert dsm.crs.to_epsg() == 27700
        for key,count in [(220455259,3773),(220455258,4057)]:
            old = np.array(next(b['points'] for b in town['buildings'] if b['id']==key))
            model = read(f'build/bertie-{key}')
            p = np.array(model['points'])
            footprint = sh.Polygon(p)
            assert footprint.is_valid and boundary.contains(footprint)
            for other in town['buildings']:
                if other['id'] != key:
                    assert footprint.intersection(sh.Polygon(other['points']).buffer(0)).area < .001, other['id']
            e,n = transform.transform(*(origin+p.mean(axis=0)/scale))
            outline, = [s for s in src.iterShapes(bbox=[e-1,n-1,e+1,n+1])
                        if sh.Polygon(s.points).contains(sh.Point(e,n))]
            lonlat = np.array(transform.transform(*np.array(outline.points).T,direction='INVERSE')).T
            reference = sh.Polygon((lonlat-origin)*scale)
            offset = footprint.hausdorff_distance(reference)
            assert offset < .01, offset
            i,j = dsm.index(e,n)
            row,col = np.mgrid[i-110:i+110,j-110:j+110]
            east,north = dsm.transform*(col.ravel()+.5,row.ravel()+.5)
            geo = np.array(transform.transform(east,north,direction='INVERSE')).T
            points = (geo-origin)*scale
            use = sh.contains_xy(footprint.buffer(-1),*points.T)
            actual = dsm.read(1,window=((i-110,i+110),(j-110,j+110))).ravel()[use]
            xy = points[use]
            predicted = mesh_height(xy,model)
            err = abs(predicted-actual)
            assert len(err)==count and np.isfinite(err).all()
            assert err.mean()<.06 and np.quantile(err,.95)<.1
            same = sh.contains_xy(sh.Polygon(old).buffer(-1),*xy.T)
            before = mesh_height(xy[same],roofs[str(key)])+height(old.mean(axis=0),grid)
            previous = abs(before-actual[same]).mean()
            assert err[same].mean()<previous
            print(f'{key} OS offset {offset:.3f} m, {count} samples, MAE {err.mean():.3f} m, '
                  f'p95 {np.quantile(err,.95):.3f} m, {same.sum()} common {previous:.3f} to {err[same].mean():.3f} m')


def shutters():
    # The tree over unit 10 hides part of its lintel. Measure the clear
    # lower portion of both shutters in the same row of the game image.
    image = np.array(Image.open('build/bertie-unit.png').convert('RGB'),float)
    assert image.shape == (800,1280,3)
    r,g,b = image.transpose(2,0,1)
    blue = (b>r*1.65) & (g>r*1.35) & (b>77)
    focal = 400/np.tan(np.deg2rad(51/2))
    for y in [555,585,610]:
        mask = blue[y-5:y+5].mean(axis=0)>.8
        runs = np.flatnonzero(np.diff(np.r_[False,mask,False])).reshape(-1,2)
        pair = runs[runs[:,1]-runs[:,0]>50]
        assert len(pair)==2, pair
        depth = (10.6-.142)/(np.cos(.158)-(400-y)/focal*np.sin(.158))
        x = 14.6+(pair-640)*depth/focal
        widths = x[:,1]-x[:,0]
        centres = x.mean(axis=1)
        assert np.allclose(widths,4.59,atol=.06), widths
        assert np.allclose(centres,[12.82,19.08],atol=.05), centres
    print('Visible blue shutter widths (m)',widths.round(2),'centres',centres.round(2))


if __name__ == '__main__':
    check()
    shutters()
