"""Check the Church Road junction on the exported game meshes and EA survey."""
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
    town, survey, old = read('town'), read('survey'), read('roofs')
    ids = [9000000173, 9000000174]
    plans = {b['id']: np.array(b['points']) for b in survey['buildings']}
    grid = np.array(survey['elevation']).reshape(-1,311)/100
    origin, scale = np.array(town['origin']), np.array([69060, -111260])
    with rasterio.open('build/surface.tif') as dsm:
        assert dsm.crs.to_epsg() == 27700
        centre = origin+plans[ids[0]][0]/scale
        i,j = dsm.index(*Transformer.from_crs(4326,27700,always_xy=True).transform(*centre))
        rows,cols = np.mgrid[i-70:i+70,j-70:j+70]
        east,north = dsm.transform*(cols.ravel()+.5,rows.ravel()+.5)
        geo = Transformer.from_crs(27700,4326,always_xy=True).transform(east,north)
        samples = (np.column_stack(geo)-origin)*scale
        z = dsm.read(1,window=((i-70,i+70),(j-70,j+70))).ravel()
    for key in ids:
        plan = plans[key]
        footprint = sh.Polygon(plan)
        assert sh.Polygon(town['boundary']).buffer(0).contains(footprint)
        mask = sh.contains_xy(footprint.buffer(-.74), *samples.T)
        before = mesh_height(samples[mask],old[str(key)]) + height(plan.mean(axis=0),grid)
        after = mesh_height(samples[mask],read(f'build/corner-{key}'))
        err = abs(np.column_stack([before,after])-z[mask,None])
        a,b = err.mean(axis=0)
        assert len(err) >= 90 and b<a and b < (.81 if key==ids[0] else .38)
        print(f'{key} ({len(err)}) mean absolute roof error {a:.3f} to {b:.3f} m')
    walk = sh.polygons(np.asarray(read('streets')['walk']))
    road = sh.polygons(np.asarray(read('streets')['road']))
    near = sh.Point(plans[ids[0]][0]).buffer(55)
    local = sh.union_all(walk[sh.intersects(walk,near)])
    sealed = local.union(sh.union_all(road[sh.intersects(road,near)]))
    for edge in [plans[ids[0]][:3], [*plans[ids[1]][1:],plans[9000000259][2]]]:
        line = sh.LineString(edge).offset_curve(.84)
        assert line.difference(sealed.buffer(.001)).length < .01
        # The carriageway tapers against the northern end of the brick range.
        assert line.intersection(local).length > min(line.length-.01,39)
        print(f'Footway {line.intersection(local).length:.2f} of {line.length:.2f} m')


def check_gable():
    # British Listed Buildings photo 116062 at 800 x 600. Estimate the
    # position of the two lower uprights from their fractional distance
    # across the face. The near post is taller due to perspective.
    x = np.array([413,573])
    fraction = (x-356)*140 / ((615-x)*160 + (x-356)*140)
    image = np.array(Image.open('build/north-gable.png').convert('RGB'))
    assert image.shape == (800,1200,3)
    grey = image.mean(axis=2)
    # Restrict the search to the two white panels flanking the lower light.
    found = []
    for lo,hi in [(420,507),(693,780)]:
        dark = np.where((grey[550:637,lo:hi]<84).mean(axis=0)>.83)[0]+lo
        assert 7<=len(dark)<=23, dark
        found.append(dark.mean())
    # Project the 4.5 m OS street wall at the approximate depth of the posts.
    focal = 400 / np.tan(np.deg2rad(48/2))
    span = 4.5*focal/(9.03*np.cos(.21)-.37*np.sin(.21))
    error = np.abs((np.array(found)-600)/span+.5-fraction)
    print('Lower timber offsets as fractions of gable width', np.round(error,3))
    assert error.max()<.06


if __name__ == '__main__':
    check()
    check_gable()
