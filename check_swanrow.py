"""Check the game roof meshes against EA surface pixels near Upper High Street."""
import json
from pathlib import Path

import numpy as np
from PIL import Image
from pyproj import Transformer
import rasterio
import shapely as sh

from check_windows import height
from roofs import mesh_height


def compare():
    town = json.loads(Path('town.json').read_text())
    plans = {str(b['id']): np.array(b['points']) for b in town['buildings']}
    roofs = json.loads(Path('roofs.json').read_text())
    game = json.loads(Path('build/swanrow.json').read_text())
    assert set(game) == {'950078084', '1035876509', '1035876498', '1035876484',
                         '1035876505', '1035876490', '1035876437'}
    grid = np.array(json.loads(Path('survey.json').read_text())['elevation']).reshape(-1,311)/100
    origin = np.array(town['origin'])
    scale = np.array([69060, -111260])
    with rasterio.open('build/surface.tif') as dsm:
        assert dsm.crs.to_epsg() == 27700
        centre = origin+np.array([153, 102])/scale
        i,j = dsm.index(*Transformer.from_crs(4326,27700,always_xy=True).transform(*centre))
        rows,cols = np.mgrid[i-46:i+46,j-46:j+46]
        east,north = dsm.transform*(cols.ravel()+.5,rows.ravel()+.5)
        geo = Transformer.from_crs(27700,4326,always_xy=True).transform(east,north)
        samples = (np.column_stack(geo)-origin)*scale
        returns = dsm.read(1,window=((i-46,i+46),(j-46,j+46))).ravel()
    errors = []
    for key, model in game.items():
        a,b = np.array([model['a'],model['b']])
        u = (b-a)/np.linalg.norm(b-a)
        depth = np.einsum('ij,j->i', samples-a, [u[1],-u[0]])
        lateral = np.einsum('ij,j->i', samples-a, u)
        footprint = sh.Polygon(plans[key])
        assert sh.Polygon(town['boundary']).buffer(0).contains(footprint)
        assert footprint.boundary.covers(sh.LineString([a,b]))
        use = (depth <= 3.5) & (lateral > 0) & (lateral < np.linalg.norm(b-a))
        use &= sh.contains_xy(footprint.buffer(-.65),*samples.T)
        xy = samples[use]
        original = mesh_height(xy,roofs[key])+height(plans[key].mean(axis=0),grid)
        fitted = mesh_height(xy,model)
        delta = np.abs(np.column_stack([original,fitted])-returns[use,None])
        assert len(xy) >= 7 and np.isfinite(delta).all()
        before,after = delta.mean(axis=0)
        print(f'{key}: {len(xy)} samples, {before:.3f} to {after:.3f} m')
        assert after < before and after < .65
        errors.extend(delta)
    before,after = np.mean(errors,axis=0)
    print(f'{len(errors)} street roof returns, mean absolute error {before:.3f} to {after:.3f} m')
    assert len(errors)>120 and after < .35



def materials():
    # Fixed 1200 x 800 daylight shots. Each wall patch lies between sash
    # windows, away from trim and roof shadows. An untextured red wall
    # retains its colour but has a grey-level deviation of only about 4.
    def patch(name, x, y, w, h):
        with Image.open(f'build/swanrow-{name}.png') as image:
            assert image.size == (1200, 800)
            return np.array(image.crop((x,y,x+w,y+h)).convert('RGB'), dtype=float)

    for name, x, y, w, h in [('chocolate',425,233,90,183), ('office',501,168,39,243),
                             ('chippy',569,152,45,245)]:
        brick = patch(name,x,y,w,h)
        grey = brick.mean(axis=2)
        assert np.mean(brick[:,:,0]-brick[:,:,2]>11) > .9, name
        assert grey.std()>10 and np.mean(abs(np.diff(grey,axis=0)))>7, name
    # Warm fabric and gift boxes should be visible behind the street
    # reflections. Domestic curtains and an empty bay fail these checks.
    for name, area, minimum in [('mint',(182,517,221,160),.06),
                                ('chocolate',(530,648,120,67),.25)]:
        stock = patch(name,*area)
        assert np.mean(stock[:,:,0]-stock[:,:,2]>11)>minimum, name
    print('Checked three brick façades and both retail displays')


if __name__ == '__main__':
    compare()
    materials()
