"""Audit the Bertie Road hipped roofs and the Unit 4 review camera.

Use the 2022 one-metre ground and surface rasters prepared for survey.py.
Reference coordinates use the cover photo at pdftoppm -scale-to 1250,
cropped to 1224 x 716 starting at (13,13). No photographs are redistributed.
"""
import json
from pathlib import Path
import re
import warnings

import numpy as np
from pyproj import Transformer
import rasterio
from rasterio.errors import NotGeoreferencedWarning
from scipy.optimize import least_squares


def check_roofs():
    town = json.loads(Path('town.json').read_text())
    lon, lat = town['origin']
    to_local = Transformer.from_crs(27700, 4326, always_xy=True)
    with rasterio.open('build/ground.tif') as dtm, rasterio.open('build/surface.tif') as dsm:
        assert dsm.transform == dtm.transform and dsm.crs.to_epsg() == 27700
        top = dsm.read(1)
        row, col = np.where(top - dtm.read(1) > 5)
        east, north = dsm.transform * (col + 0.5, row + 0.5)
        a, b = to_local.transform(east, north)
        points = np.column_stack(((a-lon)*69060, (lat-b)*111260))
    models = re.findall(r'Office\(([135],[\d.,]+)\)', Path('Offices.swift').read_text())
    assert len(models) == 3
    for model in models:
        unit, x, z, angle, ridge, pitch = np.fromstring(model, sep=',')
        old = next(b for b in town['buildings'] if b['id'] == 220455262-int(unit)//2)
        original = np.array(old['points'])
        along = original[2]-original[3]
        along /= np.linalg.norm(along)
        i, j = (points-original[2:4].mean(0)).dot(np.column_stack((along, [-along[1], along[0]]))).T
        mask = (j > -21) & (j < 4) & (abs(i) < 19)
        sample = points[mask]
        measured = top[row[mask], col[mask]]

        # The four slopes determine the ridge ends. The eave overhang
        # and wall inset are estimates from the oblique photographs.
        def residual(v):
            cx, cz, theta, level, gradient = v
            u = np.array([np.cos(theta), np.sin(theta)])
            dx, dz = abs((sample-[cx, cz]).dot(np.column_stack((u, [-u[1], u[0]])))).T
            return level-gradient*np.maximum(dx-6.50, dz)-measured

        fit = least_squares(residual, [*sample.mean(0), 0.24, 84, 0.4],
                            loss='soft_l1', f_scale=0.1)
        game = np.array([x, z, angle, ridge, pitch])
        err = np.percentile(abs(residual(game)), [50, 90])
        print(f'Unit {unit:g}, {len(sample)} samples, fit {fit.x.round(5)}, game median / p90 {err.round(3)} m')
        assert len(sample) > 450 and np.all(err < [0.04, 0.10])
        assert np.all(abs(fit.x-game) < [0.03, 0.03, 0.003, 0.03, 0.003])


def check_photo():
    # The upper row starts on the adjoining half of the same building.
    # Measure the silhouettes in the render, without using the model parameters.
    with warnings.catch_warnings():
        warnings.simplefilter('ignore', NotGeoreferencedWarning)
        with rasterio.open('build/unit-4-photo.png') as src:
            assert src.shape == (716, 1224)
            red, green, blue = src.read([1, 2, 3]).astype(float)
    def openings(y, x0, x1, minimum):
        dark = green[y-12:y+12, x0:x1].mean(axis=0) < 155
        changes = np.diff(np.r_[0, dark, 0])
        left, right = np.where(changes==1)[0], np.where(changes==-1)[0]
        return x0 + ((left+right)/2)[right-left > minimum]
    upper = openings(155, 0, 1000, 80)
    lower = openings(391, 459, 1000, 40)
    assert upper.shape == lower.shape == (5,), (upper, lower)
    # Centre lines in the 1250 px wide cover page, less the 13 px left margin.
    reference = np.array([127,286,473,685,899,523,631,737,845,956])-13
    delta = np.r_[upper, lower]-reference
    print('Upper and lower opening offsets (px)', delta, 'median absolute', np.median(abs(delta)))
    assert max(abs(delta)) < 16
    # Number 4 occupies a separate strip of pale brick above the lintels.
    yy, xx = np.where((blue[236:321,620:730] - red[236:321,620:730]) > 50)
    assert len(xx) > 160
    centre = [(xx.max()+xx.min())/2+620, (yy.max()+yy.min())/2+236]
    print('Unit number centre (px)', np.array(centre))
    assert np.linalg.norm(np.array(centre)-[670,288]) < 22


if __name__ == '__main__':
    check_roofs()
    check_photo()
