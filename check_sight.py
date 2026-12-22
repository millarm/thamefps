"""Measure movement guidance in six rendered views of the hotel entrance."""
import numpy as np
from check_windows import read


def ink(side, pose):
    r, g, b = read(f'build/sight-{side}-{pose}.png')[:, 77:107, 434:590]
    return (g > 175) & (b > 170) & (g-r > 60) & (b-r > 53)


arrows = []
for side in ('west', 'east'):
    a, b = [ink(side, pose) for pose in ('approach', 'turn')]
    assert a[:, 36:].sum() > 150 and b[:, 36:].sum() > 150
    assert ink(side, 'open').sum() < 45
    arrow = a[:, 3:33]
    turned = b[:, 3:33]
    assert arrow.sum() > 60
    assert (arrow ^ turned[::-1, ::-1]).sum() < 25
    assert (arrow ^ turned).sum() > 50
    arrows.append(arrow)
    print(side, 'visible label, reversed arrow after turning, cleared in passage')
assert (arrows[0] ^ arrows[1]).sum() > 45
