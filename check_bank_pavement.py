"""Measure the small parking plate and bin against design code figure 8."""
import numpy as np
from check_windows import read


def measure(path):
    rgb = read(path)
    assert rgb.shape == (3, 778, 1100)
    light = rgb.mean(0)
    # The plate is light against both the arch and the blue fascia.
    bright = light[503:535, 763:802] > 127
    # Reject isolated highlights from the adjacent stone trim.
    y, x = np.where(bright & (bright.sum(axis=1)[:, None] >= 8))
    assert len(x) > 155
    left, right = np.percentile(x, [3, 97]) + 763
    top, bottom = np.percentile(y, [3, 97]) + 503
    # Compare the exposed right edge of the drum. The other side is
    # dark on dark and partly obscured by objects inside the passage.
    edges = []
    for row in light[638:654]:
        candidates = np.flatnonzero(row[771:785] > 64)
        if len(candidates):
            edges.append(771+candidates[0])
    assert len(edges) >= 12
    return np.array([left, right, top, bottom, np.median(edges)])


if __name__ == '__main__':
    photo = measure('build/figure8.png')
    game = measure('build/bank-photo.png')
    print('Plate left, right, top, bottom and bin edge in pixels')
    print('Figure 8', photo, 'render', game)
    assert np.max(abs(photo-game)) < 5
