"""Audit No. 15 in the figure 8 camera and sample the native roof collision mesh."""
import json
from pathlib import Path

import numpy as np
import rasterio
from scipy.interpolate import RegularGridInterpolator

from check_windows import read
from national_grid import registration


def frontage_cells(a, b):
    """EA surface above ground in local metres for a short Cornmarket frontage."""
    origin = json.loads(Path('town.json').read_text())['origin']
    a, b = np.array([a, b])
    centre = (a+b)/2
    along = (b-a)/np.linalg.norm(b-a)
    back = along[::-1]*[1, -1]
    tx = registration()
    with rasterio.open('build/ground.tif') as ground, rasterio.open('build/surface.tif') as top:
        assert top.transform == ground.transform and top.crs.to_epsg() == 27700
        e, n = tx.transform(*(centre/[69060, -111260]+origin))
        i, j = ground.index(e, n)
        y, x = np.mgrid[i-12:i+13, j-12:j+13]
        e, n = ground.transform*(x+.5, y+.5)
        lon, lat = tx.transform(e, n, direction='INVERSE')
        q = (np.stack([lon, lat], axis=-1)-origin)*[69060, -111260]-centre
        z = (top.read(1)-ground.read(1))[y, x]
    return q@back, q@along, z


def roofs():
    depth, offset, z = frontage_cells([50.35, 91.8], [45.46, 87.03])
    data = np.loadtxt('build/pet-roof.csv', delimiter=',', skiprows=1).reshape(57, 69, 3)
    sample = RegularGridInterpolator((data[:, 0, 1], data[0, :, 0]), data[:, :, 2])
    for name, left, right, count in [('upper', -3.4, 1.52, 28), ('lower', 1.52, 3.4, 12)]:
        mask = (depth > 0) & (depth < 5.7) & (offset >= left) & (offset < right)
        assert mask.sum() == count
        measured = z[mask]
        old = np.interp(depth[mask], [-.25, 3.22, 6.14], [8.05, 9.52, 7.36])
        current = sample((depth[mask], offset[mask]))
        errors = abs(np.array([old, current])-measured)
        print(name, count, 'cells, previous/current mean absolute differences (m)', errors.mean(1).round(3),
              'medians', np.median(errors, axis=1).round(3))
        assert errors[1].mean() < .58 and errors[1].mean() < .6*errors[0].mean()



def openings(path):
    im = read(path)
    assert im.shape == (3, 778, 1100)
    centres = []
    # Use red to distinguish the blue sky reflection from the pale frame.
    # Cut above the attic rails and below the lower transoms. Ignore the
    # next building beyond the second upper sash.
    for top, bottom, left, right, count in [(242, 248, 790, 1100, 2), (395, 415, 837, 1073, 3)]:
        dark = im[0, top:bottom, left:right].mean(axis=0) < 125
        edges = np.flatnonzero(np.diff(np.r_[False, dark, False])).reshape(-1, 2)
        spans = [(a+b-1)*.5+left for a, b in edges if b-a > 20]
        assert len(spans) >= count, (path, spans)
        centres.extend(spans[:count])
    return np.array(centres)


def photo():
    target = openings('build/figure8.png')
    # Identical strips in the render from 10d7f73.
    previous = np.array([863, 1062.5, 917.5, 974, 1032])
    actual = openings('build/bank-photo.png')
    errors = abs(actual-target)
    print('Window centre columns, photo / render', target, actual)
    print('Mean absolute horizontal difference (px), previous / current',
          abs(previous-target).mean(), errors.mean())
    assert errors.max() < 7 and errors.mean() < 4
    edges = []
    for path in ['build/figure8.png', 'build/bank-photo.png']:
        red = read(path)[0, 135:151, 980:1070].mean(axis=0)
        stack = np.flatnonzero(red < 126)+980
        assert 32 <= len(stack) <= 44 and np.max(np.diff(stack)) == 1
        edges.append([stack.min(), stack.max()])
    print('Chimney edges, photo / render', np.array(edges))
    assert np.max(abs(np.diff(edges, axis=0))) < 5


if __name__ == '__main__':
    roofs()
    photo()
