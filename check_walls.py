"""Check wall texture registration and apparent tile spacing at Croft Cottage."""
from pathlib import Path
import warnings

import numpy as np
import rasterio
from rasterio.errors import NotGeoreferencedWarning


def read(name):
    with warnings.catch_warnings():
        warnings.simplefilter('ignore', NotGeoreferencedWarning)
        with rasterio.open(Path('build') / (name+'.png')) as src:
            return src.read([1, 2, 3]).mean(axis=0)


def registration(material):
    images = [read(f'wall-{material}-{i}') for i in range(2)]
    assert all(v.shape == (800, 1200) for v in images)
    # Restrict to the unobstructed face between the door and window
    # surrounds. Remove the low frequencies of light and shadow.
    a, b = [v[240:560] - np.roll(v[240:560], 3, axis=1) for v in images]
    target = b[:, 440:760]
    matches = [np.corrcoef(a[:, 440+i:760+i].ravel(), target.ravel())[0, 1]
               for i in range(41)]
    shift = np.argmax(matches)
    print(f'{material}: {shift} px, correlation {matches[shift]:.4f}, contrast {target.std():.2f}')
    assert shift == 32 and matches[shift] > .94 and abs(matches[0]) < .16
    assert 2 < target.std() < 45


def courses(name):
    # Same normalised 143 px swath of the roof as in the fitted
    # 760 x 697 view. Average 15 px across each strip to suppress
    # vertical joints. Zero padding refines the sampled peak location.
    image = read(name)
    scale = image.shape[1]/760
    peaks = []
    contrast = []
    for x in [263, 356, 455, 530, 648]:
        strip = image[int(136*scale):int(279*scale), round(x*scale):round((x+15)*scale)].mean(axis=1)
        spectrum = abs(np.fft.rfft((strip-strip.mean())*np.hanning(len(strip)), n=4*len(strip)))
        peak = spectrum[80:201].argmax()+80
        peaks.append(float(peak/4))
        contrast.append(round(float(4*spectrum[peak]/len(strip)), 1))
    print(name, 'courses', peaks, 'peak amplitudes', contrast)
    return np.array(peaks), np.array(contrast)


for kind in ['old', 'house', 'render']:
    registration(kind)

# Measured from the local 1210 x 1110 crop described in bell_camera.py.
# These frequencies informed the tile count, so this is a fit check.
reference = np.array([31.75, 31.75, 30.25, 29.0, 27.75])
if Path('build/bell-frames.png').exists():
    measured, _ = courses('bell-frames')
    assert np.max(abs(measured-reference)) < 1.0, 'Check figure 33 crop and scale'
actual, response = courses('croft-photo')
error = abs(actual-reference)
print('Mean absolute course error', error.mean())
assert np.max(error) < 2 and error.mean() < 1 and np.min(response) > 12
