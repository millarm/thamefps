"""Read back the aiming panel produced by Thame --test --render."""
from check_windows import read
import numpy as np


def check_panel(name, width, height, values):
    rgb = read(f'build/{name}.png')
    assert rgb.shape == (3, height, width)
    x, y = (width-744)//2, (height-458)//2
    r, g, b = rgb[:, y:y+458, x:x+744]
    aqua = (g > 212) & (b > 200) & (r < 168)
    white = (r > 204) & (g > 202) & (b > 198)
    orange = (r > 239) & (g < 180) & (b < 123)
    # Check the thumb independently of the slider track.
    for i, (value, lo, hi) in enumerate(zip(values, (25,25,25,0), (200,200,150,35))):
        cy = 121 + 43*i
        cx = 214 + 178*(value-lo)/(hi-lo)
        indices = np.flatnonzero((aqua | white)[cy-5, 205:400]) + 205
        assert len(indices) >= 5 and abs(indices.mean()+.5-cx) < 1, (name, i, indices)
    for left, right in [(24,190), (367,534), (546,720)]:
        assert aqua[400:436, left:right].mean() > .83 if left == 546 else white[400:436, left:right].sum() > 90
    return orange[139:273, 540:674], aqua[139:273, 540:674]


def check():
    compact = check_panel('aim-compact', 800, 540, (100,100,100,13))
    assert not any(mask.any() for mask in compact)
    markers = check_panel('aim-stick', 1024, 576, (100,140,75,13))
    raw = np.array([.61, .48])
    radius = np.linalg.norm(raw)
    out = raw * [1,-1] * ((radius-.13)/.87)**1.65 / radius
    for mask, expected in zip(markers, (raw, out)):
        y, x = np.where(mask)
        assert len(x) > 25
        actual = np.array([x.mean()+.5-67, 67-y.mean()-.5])
        assert np.linalg.norm(actual-66*expected) < .8, actual
    print('Aiming panel verified at both sizes, including live input and inverted output')


if __name__ == '__main__':
    check()
