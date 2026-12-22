"""Check the native renderer's overhead road, car park, flagstone and sett camera translations."""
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


for material in ('road', 'lot', 'path', 'yard', 'stone', 'setts'):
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

# Detect the spacing in the rendered image independently of the shader.
# Project the overhead pixels onto the frontage axis and compare with
# the perpendicular direction, where block lengths deliberately vary.
v = view('setts', 0)
step = 3.2*np.tan(np.deg2rad(28.5))/800
y, x = np.indices(v.shape)
axis = np.array([8.68, 6.85])/np.hypot(8.68, 6.85)


def spacing(direction):
    metres = ((x-600)*direction[0]+(y-400)*direction[1])*step
    bins = np.round((metres+2)*1000).astype(int).ravel()
    histogram = np.bincount(bins, weights=(v-v.mean()).ravel())
    power = np.abs(np.fft.rfft(histogram, n=200000))/v.size
    peak = power[1200:2201].argmax()+1200
    return 200/peak, power[peak]


pitch, amplitude = spacing(axis)
_, across = spacing(axis[::-1]*[-1, 1])
print(f'Sett courses {pitch*1000:.1f} mm, peak amplitude {amplitude:.2f} vs {across:.2f} across')
assert abs(pitch-0.119) < 0.002 and amplitude > max(2, 3*across)
