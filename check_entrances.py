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


def check_north_step():
    """Project the North Street threshold independently from the terrain mesh."""
    from check_windows import height, load

    ground = np.array(load('survey')['elevation']).reshape(-1, 311)/100
    wall = next(b for b in load('town')['buildings'] if b['id'] == 1038748875)
    pts = np.array(wall['points'])
    a, b = pts[2:4]
    tangent = (a-b)/np.linalg.norm(a-b)
    outward = tangent[::-1]*[-1, 1]
    door = (a+b)/2
    eye = np.array([30.1, -242.3])
    toe = door + .28*outward
    base = height(toe, ground)
    # This step lies on a single sloping grass surface. Its highest
    # corner supports a 60 mm threshold and a 19 mm projecting lip.
    high = max(height(door + outward*z + tangent*x, ground)
               for x in [-.635, .635] for z in [.035, .28])
    assert height(pts.mean(0), ground) - base > 1.4
    focal = 400/np.tan(np.deg2rad(28.5))

    def project(h):
        angle = np.arctan((h-height(eye, ground)-1.67)/np.linalg.norm(toe-eye))
        return round(400-focal*np.tan(angle+.109))

    top, foot = project(high+.079), project(base)
    assert 15 < foot-top < 30
    r, g, b = read('build/north-threshold.png')[:, :, 565:635]
    stone = (r > 60) & (r-b < 21) & (r >= g)
    grass = (g > r+4) & (g > b+7)
    brick = (r > g+19) & (r > b+24)
    assert stone[top+2:foot-3].mean() > .94
    assert grass[foot+4:foot+22].mean() > .94
    assert brick[top:foot+3].mean() < .02
    edge = top + np.argmax(grass[top:foot+15].mean(axis=1) > .5)
    assert abs(edge-foot) <= 2
    print('North Street step meets grass at row', edge, 'survey projection', foot)


check_north_step()
