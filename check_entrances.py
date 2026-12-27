"""Measure the door glass, brick reveals and front step in the 1024 x 768 renders."""
import numpy as np

from check_windows import read


def frame(name):
    image = read('build/' + name + '.png')
    assert image.shape == (3, 768, 1024)
    return image.mean(axis=0)


lea = frame('lea-door')
# The 62 flutes per metre project to roughly 39 cycles across these
# 174 pixels. The projected pitch changes with height in the tilted view.
for y in [160, 200, 270, 330]:
    row = lea[y, 425:599]
    amplitudes = abs(np.fft.rfft(row-row.mean()))/len(row)
    peak = np.argmax(amplitudes)
    assert 36 <= peak <= 42 and amplitudes[peak] > 1, (y, peak, amplitudes[peak])
    print('Fluted glass, row', y, 'cycles', peak, 'amplitude', round(amplitudes[peak], 2))
# Direct sunlight falls on the outer brick. The right-hand return is in shade.
outer = lea[150:490, 920:985].mean()
jamb = lea[150:490, 740:776].mean()
print('Brick and inner return luminance', round(outer, 1), round(jamb, 1))
assert outer > 1.15*jamb

# The nosing of the stone step should be visible between the door and
# the asphalt. Allow its projected height to vary across the oblique view.
terrace = frame('chinnor-door')
y = np.arange(600, 700)
x = np.arange(432, 596)
values = terrace[y[:,None], x]
edge = np.argmax(values[30:78], axis=0)+30
crest = values[edge, np.arange(len(x))]
below = values[edge+14, np.arange(len(x))]
print('Nosing and pavement brightness difference', round(np.median(crest-below), 1))
assert np.median(crest-below) > 24


# The rebuilt front on North Street has no door where a step used to be measured.
