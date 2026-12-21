"""Measure the Black Horse roof and pavement in the exported game geometry."""
import json
from pathlib import Path

import numpy as np
from PIL import Image
from pyproj import Transformer
import rasterio
import shapely as sh

from check_windows import height
from roofs import mesh_height


def read(name):
    return json.loads(Path(name + '.json').read_text())


def check():
    town = read('town')
    plan = np.array(next(b['points'] for b in town['buildings'] if b['id'] == 587863718))
    footprint = sh.Polygon(plan)
    assert sh.Polygon(town['boundary']).buffer(0).contains(footprint)
    a, b = plan[0], plan[-1]
    u = (b-a) / np.linalg.norm(b-a)
    n = np.array([-u[1], u[0]])
    streets = read('streets')
    def local_mesh(key):
        triangles = sh.polygons(np.array(streets[key]))
        return sh.union_all(triangles[sh.intersects(triangles, footprint.buffer(4))])
    asphalt = local_mesh('road')
    walk = local_mesh('walk')
    assert footprint.intersection(asphalt).area < .001
    edge = sh.LineString([plan[1], a, b])
    path = edge.offset_curve(.46, join_style='mitre')
    assert path.difference(walk.buffer(.001)).is_empty
    print('Pavement coverage', path.intersection(walk).length, 'of', path.length)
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
        samples = samples[mask]
        returns = dsm.read(1,window=((i-40,i+40),(j-40,j+40))).ravel()[mask]
    old = mesh_height(samples, read('roofs')['587863718']) + height(plan.mean(axis=0),grid)
    model = read('build/horse-roof')
    current = mesh_height(samples,model)
    assert np.isfinite(current).all()
    errors = abs(np.column_stack([old,current])-returns[:,None])
    depth = (a-samples)@n
    for name, mask in [('Cornmarket',depth<6.7),('Rooks Lane',(depth>=6.7)&(depth<23.5)),
                       ('Rear range',depth>=23.5),('All',depth>0)]:
        before,after = errors[mask].mean(axis=0)
        assert after < before and after < .9
        print(f'{name}: {sum(mask)} samples, mean absolute error {before:.3f} to {after:.3f} m')



def check_front():
    # Rectify horizontal distances with the end heights of the front
    # wall. The two vertical edges subtend 352 and 273 pixels in the
    # operator's photograph scaled to 1000 px wide.
    r = (np.array([521,653,773,877]) - 399) / (924-399)
    relative = r/(352/273 - (352/273-1)*r)
    with Image.open('build/horse.png') as image:
        assert image.size == (1200,800)
        im = np.array(image.convert('RGB'),dtype=float)
    red,_,blue = im[307:360].mean(axis=0).T
    # The projecting sign obscures part of the third bay. Group the
    # visible lights across this interruption before finding the centre.
    mask = np.convolve(blue-red,np.ones(10)/10,mode='same') > 5
    spans = np.flatnonzero(np.diff(np.r_[False,mask,False])).reshape(-1,2)
    bays = []
    for left,right in spans:
        if right-left<15:
            continue
        if bays and left-bays[-1][1]<30:
            bays[-1][1]=right
        else:
            bays.append([left,right])
    centres = np.array([(l+h)*.5 for l,h in bays if 60<h-l<100])
    assert len(centres)==4, bays
    # Project the mapped span at sash height with the street camera.
    focal = 400/np.tan(np.deg2rad(41)/2)
    depth = (13.4-.07)*np.cos(.158)+(4.42-1.67)*np.sin(.158)
    projected = 600+(relative-.5)*11.42*focal/depth
    delta = abs(projected-centres)
    print('Sash centres', centres, 'absolute photo offsets in game pixels',delta.round(1))
    assert delta.max()<9


if __name__ == '__main__':
    check()
    check_front()
