"""Measure the High Street office from --test --render. Supply --before for comparison."""
import argparse
from pathlib import Path

import numpy as np
from check_windows import read


def spans(mask):
    return np.flatnonzero(np.diff(np.r_[False, mask, False])).reshape(-1, 2)


def openings(folder):
    image = read(folder / 'oriels.png')
    assert image.shape == (3, 800, 1200)
    # Above the transoms, keep the six broad, dark openings. Ignore narrow
    # bits of shadow on the trim around the arched heads.
    heads = [float(a+b-1)/2 for a, b in spans(image[:, 490].mean(0) < 86)
             if a >= 376 and b <= 820 and b-a >= 16]
    assert len(heads) == 6, heads
    # Bob Denton's 227 x 136 Lightfoots_W.jpg. Hand readings at the window
    # heads avoid the signpost across the middle of the display. Align to
    # the building edges on each image, without fitting individual lights.
    photo = (np.array([46, 67, 87.5, 108.5, 130.5, 172]) - 32) / (201-32)
    render = (np.array(heads) - 365) / (838-365)
    error = abs(photo - render) * 100
    print(folder, 'opening centres', heads, 'errors as % of frontage', error.round(2))
    print(f'Mean {error.mean():.2f}%, maximum {error.max():.2f}%')
    return error


def details():
    r, g, b = read('build/lightfoots.png')
    alarm = (b-r > 40) & (b-g > 24)
    rows, cols = np.where(alarm[:145, 790:930])
    assert 500 < len(rows) < 1700 and 848 < cols.mean()+790 < 869
    assert np.count_nonzero(rows < 100) < np.count_nonzero(rows > 100)
    tone = (r+g+b)/3
    # Five vertical bars between six dark slots. The blue alarm and the
    # recessed glass are separated horizontally by the projecting bay.
    grille = spans(tone[578, 524:601] < 48)
    assert len(grille) == 6 and min(np.diff(grille, axis=1)[:, 0]) >= 5
    assert tone[485:540, 190:485].std() > 5
    door = read('build/office-door.png').mean(0)
    # One tall pane over a short pane, a solid stile and an offset pull.
    assert door[205:395, 485:613].mean() < 98
    assert door[486:564, 489:611].mean() < 88
    assert door[449:480, 490:610].mean() > 117
    assert door[201:565, 661:750].mean() > 127
    assert door[410:489, 418:449].min() < 42
    print('Verified alarm, grille, stone variation, offset door and two panes')


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--before', type=Path)
    args = parser.parse_args()
    error = openings(Path('build'))
    assert error.mean() < 1 and error.max() < 1.6
    if args.before:
        old = openings(args.before)
        assert error.mean() < old.mean() and error.max() < old.max()
    details()
