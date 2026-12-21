"""Measure the Six Bells roof and High Street frontage in the exported game geometry."""
import json
from pathlib import Path

import numpy as np
from PIL import Image
from national_grid import registration
import rasterio
import shapefile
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
    transform = registration()
    with rasterio.open('build/surface.tif') as dsm:
        assert dsm.crs.to_epsg() == 27700
        centre = origin+plan.mean(axis=0)/scale
        i,j = dsm.index(*transform.transform(*centre))
        rows,cols = np.mgrid[i-40:i+40,j-40:j+40]
        east,north = dsm.transform*(cols.ravel()+.5,rows.ravel()+.5)
        geo = transform.transform(east,north,direction='INVERSE')
        samples = (np.column_stack(geo)-origin)*scale
        mask = sh.contains_xy(footprint.buffer(-.74), *samples.T)
        row = read('build/bells-row')
        block = sh.Polygon(row['points'])
        # OS groups the terrace and pub into one polygon. Only its far
        # corners are used directly. The shared wall follows the pub plan.
        layer = 'build/os.zip/OS OpenMap Local (ESRI Shape File) SP/data/SP_Building.shp'
        east0,north0 = transform.transform(*(origin+(a+u*5-n*3)/scale))
        with shapefile.Reader(layer) as src:
            bbox = [east0-1,north0-1,east0+1,north0+1]
            outline, = [s for s in src.iterShapes(bbox=bbox)
                        if sh.Polygon(s.points).contains(sh.Point(east0,north0))]
            geo = transform.transform(*np.array(outline.points).T,direction='INVERSE')
            corners = (np.column_stack(geo)-origin)*scale
            offsets = [np.linalg.norm(corners-p,axis=1).min() for p in row['points'][1:3]]
            print('Terrace end offsets from OS vertices (m)', np.round(offsets,3))
            assert max(offsets)<.01 and np.allclose(row['points'][0],b)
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
        pavement = path.intersection(surfaces[1]).length
        print(f'Frontage path {path.length:.3f} m, walk {pavement:.3f} m, lane {crossing.length:.3f} m')
        assert abs(path.length-38.984)<.01 and abs(pavement+crossing.length-path.length)<.01
        assert path.difference(sh.union_all(surfaces).buffer(.001)).length<.01
        select = sh.contains_xy(block.buffer(-.74), *samples.T)
        actual = dsm.read(1,window=((i-40,i+40),(j-40,j+40))).ravel()[select]
        err = abs(mesh_height(samples[select],row)-actual)
        print(f'Terrace ({len(err)}) mean absolute height error {err.mean():.3f} m')
        assert len(err)==130 and err.mean()<.4
        samples = samples[mask]
        returns = dsm.read(1,window=((i-40,i+40),(j-40,j+40))).ravel()[mask]
    old = mesh_height(samples, read('roofs')['1120521237']) + height(plan.mean(axis=0),grid)
    model = read('build/bells-roof')
    current = mesh_height(samples,model)
    assert np.isfinite(current).all()
    errors = abs(np.column_stack([old,current])-returns[:,None])
    depth = np.sum((a-samples)*n,axis=1)
    for name, mask, count in [('Street',depth<6.6,97), ('Rear',depth>=6.6,163), ('All',depth>0,260)]:
        assert mask.sum() == count, (name, mask.sum())
        before,after = errors[mask].mean(axis=0)
        print(f'{name} ({sum(mask)}) mean absolute height error {before:.3f} to {after:.3f} m')
        assert after < before and after < .35


def check_front():
    # Landmarks measured on a 437 × 328 copy of the council photograph.
    # Undo horizontal perspective using apparent heights at both ends.
    x = np.array([109,238,318,381])
    ratio = (x-16)*103 / ((415-x)*180 + (x-16)*103)
    width = np.hypot(14.98,11.03)
    expected = width*ratio
    image = np.array(Image.open('build/bells-front.png').convert('RGB'))
    assert image.shape == (800,1200,3)
    # Find the two dark jambs flanking each opening. Shaded stucco
    # between posts can be almost as dark as the brighter reflections.
    strip = image[335:373,130:1080,0]
    jamb = (strip < 55).mean(axis=0) > .83
    runs = np.flatnonzero(np.diff(np.r_[False,jamb,False])).reshape(-1,2)
    posts = [(l,r) for l,r in runs if r-l >= 3]
    centres = [130+(l+r)/2 for (l,a),(b,r) in zip(posts,posts[1:])
               if 40 <= b-a <= 70 and np.median(strip[:,a:b]) < 130]
    assert len(centres)==4, centres
    focal = 400 / np.tan(np.deg2rad(67/2))
    distance = 10.38-np.array([.05,.15,.15,.15])
    depth = distance/(np.cos(.181)-(400-354)/focal*np.sin(.181))
    model = 9.30+(np.array(centres)-600)*depth/focal
    error = abs(model-expected)
    print('Upper windows, rectified photo and game (m)', expected.round(2),model.round(2))
    assert error.max()<.27, error


def check_photo():
    # Disjoint crops in the council's 1000 × 750 street view. First seven
    # are baskets, last three are window boxes. Compare the median coloured
    # pixel rather than the bracket, which can disappear behind foliage.
    crops = [(90,484,62,70), (327,476,57,58), (562,391,54,32), (559,482,47,51),
             (709,465,40,36), (819,464,34,32), (865,403,41,26), (211,555,59,48),
             (657,539,50,37), (879,517,38,21)]
    reference = np.array([(80,504), (325,487), (579,404), (575,488), (712,475),
                          (831,481), (873,403), (222,527), (676,538), (882,512)])
    image = np.array(Image.open('build/bells-photo.png').convert('RGB'),float)
    assert image.shape == (750,1000,3)
    r,g,b = image.transpose(2,0,1)
    petals = (r>g+27) & (b>g+10) & (r>70)
    centres = []
    for x,y,w,h in crops:
        yy,xx = np.where(petals[y-h:y+h,x-w:x+w])
        assert len(xx)>65, (x,y,len(xx))
        centres.append((np.median(xx)+x-w, np.median(yy)+y-h))
    offsets = np.linalg.norm(centres-reference,axis=1)
    print('Basket and window box offsets from street photograph (px)', offsets.round(1))
    assert offsets.max()<50, offsets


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
    check_photo()
