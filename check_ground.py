"""Check the native renderer's overhead road and flagstone camera translations."""
from pathlib import Path
import warnings

import numpy as np
import rasterio
from rasterio.errors import NotGeoreferencedWarning


def view(material, index):
    with warnings.catch_warnings():
        warnings.simplefilter('ignore', NotGeoreferencedWarning)
        path = Path('build') / f'registration-{material}-{index}.png'
        with rasterio.open(path) as src:
            assert (src.width, src.height) == (1200, 800)
            return src.read([1, 2, 3]).mean(axis=0)


for material in ('road', 'stone'):
    a, b = [view(material, i) for i in range(2)]
    # Compare local contrast so slab colours and broad lighting gradients
    # cannot mask sliding or missing high-frequency detail.
    a, b = [v[240:560] - np.roll(v[240:560], 3, axis=1) for v in (a, b)]
    target = b[:, 440:760]
    matches = [np.corrcoef(a[:, 440+i:760+i].ravel(), target.ravel())[0, 1]
               for i in range(41)]
    shift = np.argmax(matches)
    print(f'{material}: {shift} px, correlation {matches[shift]:.3f}, contrast {target.std():.2f}')
    assert shift == 32 and matches[shift] > 0.9 and abs(matches[0]) < 0.15
    assert 3 < target.std() < 45
