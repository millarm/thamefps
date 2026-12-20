"""Measure the blade pass independently of ground colour and other props."""
from pathlib import Path
import warnings

import numpy as np
import rasterio
from rasterio.errors import NotGeoreferencedWarning


def read(name):
    with warnings.catch_warnings():
        warnings.simplefilter('ignore', NotGeoreferencedWarning)
        with rasterio.open(Path('build') / (name + '.png')) as src:
            assert (src.width, src.height) == (1200, 800)
            return src.read([1, 2, 3]).astype(np.int16)


def difference(before, after):
    return np.abs(before - after).max(axis=0)


def check():
    meadow = read('meadow')
    blade = difference(meadow, read('meadow-bare'))
    wind = difference(meadow, read('meadow-wind'))
    step = difference(meadow, read('meadow-step'))
    # A 0.1 mm eastward camera movement crosses both vertex grid seams.
    # Persistent blades should move only by the change in perspective.
    assert (blade[400:] > 5).sum() > 50000
    assert (wind[400:] > 5).sum() > 10000
    assert (wind[:100] > 5).sum() < 30
    assert step.mean() < 0.25 * blade.mean(), 'tufts moved with the camera'
    print('Meadow pixels over five levels, blades / wind / seam',
          *((image > 5).sum() for image in (blade, wind, step)))

    verge = difference(read('verge'), read('verge-bare'))
    # Elms Park footway lies to the left of the grass in this camera.
    path = verge[500:, 120:370]
    lawn = verge[500:, 750:1100]
    assert (path > 5).sum() < 10 and (lawn > 5).sum() > 1000
    road = difference(read('street-blades'), read('street-bare'))
    assert (road > 5).sum() < 10
    print('Changed pixels on path / lawn / road',
          *((image > 5).sum() for image in (path, lawn, road)))


if __name__ == '__main__':
    check()
