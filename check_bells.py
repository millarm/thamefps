"""Measure the Six Bells roof and High Street frontage in the exported game geometry."""
import json
from pathlib import Path

import numpy as np
from PIL import Image
from pyproj import Transformer
import rasterio
from scipy import ndimage
import shapely as sh

from check_windows import height
from roofs import mesh_height


def read(name):
    return json.loads(Path(name + '.json').read_text())


def check():
    town = read('town')
    plan = np.array(next(b['points'] for b in town['buildings'] if b['id'] == 1120521237))
    footprint = sh.Polygon(plan)
    assert sh.Polygon(town['boundary']).buffer(0).contains(footprint)
    a, b = plan[2], plan[1]
    u = (b-a) / np.linalg.norm(b-a)
    n = np.array([-u[1], u[0]])
    # Use the actual positions of the EA pixel centres. Exclude boundary
    # returns that can include both roof and street in a single metre.
    grid = np.array(read('survey')['elevation']).reshape(-1,311)/100
    origin = np.array(town['origin'])
    scale = np.array([69060, -111260])
    with rasterio.open('build/surface.tif') as dsm:
        assert dsm.crs.to_epsg() == 27700
        centre = origin+plan.mean(axis=0)/scale
        i,j = dsm.index(*Transformer.from_crs(4326,27700,always_xy=True).transform(*centre))
        rows,cols = np.mgrid[i-40:i+40,j-40:j+40]
        east,north = dsm.transform*(cols.ravel()+.5,rows.ravel()+.5)
        geo = Transformer.from_crs(27700,4326,always_xy=True).transform(east,north)
        samples = (np.column_stack(geo)-origin)*scale
        mask = sh.contains_xy(footprint.buffer(-.74), *samples.T)
        row = read('build/bells-row')
        block = sh.Polygon(row['points'])
        assert sh.Polygon(town['boundary']).buffer(0).contains(block)
        for building in town['buildings']+read('survey')['buildings']:
            poly = sh.Polygon(building['points']).buffer(0)
            assert poly.intersection(block).area<.001
        streets = read('streets')
        path = sh.LineString([a,b,row['points'][1]]).offset_curve(.91)
        surfaces = []
        for layer in ('road','walk'):
            triangles = sh.polygons(np.asarray(streets[layer]))
            near = triangles[sh.intersects(triangles,block.union(footprint).buffer(3))]
            assert sh.area(sh.intersection(near,block)).sum()<.001
            surfaces.append(sh.union_all(near))
        # The first metre is the mouth of the lane at the east gable.
        crossing = path.intersection(surfaces[0])
        assert .85 < crossing.length < 1.05 and crossing.distance(sh.Point(path.coords[0]))<.01
        assert path.intersection(surfaces[1]).length>38.9
        assert path.difference(sh.union_all(surfaces).buffer(.001)).length<.01
        select = sh.contains_xy(block.buffer(-.74), *samples.T)
        actual = dsm.read(1,window=((i-40,i+40),(j-40,j+40))).ravel()[select]
        err = abs(mesh_height(samples[select],row)-actual)
        print(f'Terrace ({len(err)}) mean absolute height error {err.mean():.3f} m')
        assert len(err)>120 and err.mean()<.85
        samples = samples[mask]
        returns = dsm.read(1,window=((i-40,i+40),(j-40,j+40))).ravel()[mask]
    old = mesh_height(samples, read('roofs')['1120521237']) + height(plan.mean(axis=0),grid)
    model = read('build/bells-roof')
    current = mesh_height(samples,model)
    assert np.isfinite(current).all()
    errors = abs(np.column_stack([old,current])-returns[:,None])
    depth = np.sum((a-samples)*n,axis=1)
    for name, mask in [('Street',depth<6.6), ('Rear',depth>=6.6),('All',depth>0)]:
        before,after = errors[mask].mean(axis=0)
        print(f'{name} ({sum(mask)}) mean absolute height error {before:.3f} to {after:.3f} m')
        assert after < before and after < .9


def check_front():
    # Landmarks measured on the council's 2021 photograph at 437x328.
    # Undo horizontal perspective using apparent heights at both ends.
    x = np.array([109,238,318,381])
    ratio = (x-16)*103 / ((415-x)*180 + (x-16)*103)
    width = np.hypot(14.98,11.03)
    expected = width*ratio
    image = np.array(Image.open('build/bells-front.png').convert('RGB'))
    assert image.shape == (800,1200,3)
    dark = (image[335:373,:,0]<140).mean(axis=0)
    # A thin post cannot pass for a full opening. Locate the broadest
    # dark band in each bay and unproject to the plane of the sash.
    bands = np.convolve(dark,np.ones(9)/9,'same')>.72
    runs = np.flatnonzero(np.diff(np.r_[False,bands,False])).reshape(-1,2)
    centres = [np.mean([l,r]) for l,r in runs if r-l>42 and l>130 and r<1080]
    assert len(centres)==4, centres
    focal = 400 / np.tan(np.deg2rad(67/2))
    distance = 10.38-np.array([.05,.15,.15,.15])
    depth = distance/(np.cos(.181)-(400-354)/focal*np.sin(.181))
    model = 9.30+(np.array(centres)-600)*depth/focal
    error = abs(model-expected)
    print('Upper windows, rectified photo and game (m)', expected.round(2),model.round(2))
    assert error.max()<.27, error


def check_sign():
    # The six lit brass faces must read separately in the approach view.
    # Ignore tiny reflections on the clappers, flowers and hanging rails.
    image = np.array(Image.open('build/bells-sign.png').convert('RGB'),float)
    r,g,b = image[180:420,640:840].transpose(2,0,1)
    brass = (r>107) & (g>.68*r) & (b<.58*r) & (r>1.16*g)
    labels,_ = ndimage.label(brass)
    regions = np.flatnonzero(np.bincount(labels.ravel())[1:]>300)+1
    assert len(regions)==6, regions
    y,x = np.array(ndimage.center_of_mass(brass,labels,regions)).T
    # Undo the upward slope of the rack in perspective. Closer bells
    # occupy more pixels and the lower rows converge a little.
    level = y+.6*x
    assert np.allclose(np.sort(level),[135,135,135,197,197,264],atol=13), level
    print('Distinct projecting bells', len(regions), 'rectified rows', level.round(1))


if __name__ == '__main__':
    check()
    check_front()
    check_sign()
