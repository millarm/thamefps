"""Compare paired Metal captures after --test --render."""
from check_windows import read
import numpy as np


def frame(name):
    image = read(f'build/mark-{name}.png')
    assert image.shape == (3, 576, 1024)
    return image


def change(name, base):
    return np.max(np.abs(frame(name)-frame('base-'+base)), axis=0)


centres = {}
for name in ['wood', 'metal', 'glass', 'setts', 'moved']:
    delta = change(name, name)
    y, x = np.where(delta > 6)
    assert len(x) > (100 if name == 'glass' else 30), name
    cx, cy = np.average([x+.5, y+.5], weights=delta[y, x], axis=1)
    centres[name] = cx
    print(f'{name} changed {len(x)} pixels around ({cx:.2f}, {cy:.2f})')
    assert abs(cy-288) < 3 and np.hypot(x-cx, y-cy).max() < 30
    if name != 'moved':
        assert abs(cx-512) < 3

shift = centres['setts']-centres['moved']
print(f'Side step displaced the mark by {shift:.2f} pixels')
# 2.85 m along the ray at a 67 degree vertical field of view.
assert abs(shift - .36*288/np.tan(np.deg2rad(33.5))/2.85) < 1
assert change('hidden', 'setts').max() < 3
ratio = change('fading', 'setts').sum()/change('setts', 'setts').sum()
print(f'Remaining contrast at 4.2 seconds {ratio:.1%}')
assert .01 < ratio < .35
hot = frame('amber')-frame('cyan')
assert hot[0].max() > 40 and hot[2].min() < -40
