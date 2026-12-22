"""Measure the moving power cell and receiver indicators in native Metal frames."""
import numpy as np
from scipy import ndimage

from check_lighting import read


def frame(name):
    image = read(name)
    r,g,b = image.transpose(2,0,1)
    # SceneKit can return a complete frame containing a failed material.
    assert not np.any((r>245)&(g<10)&(b>245)), name
    return (r<120)&(g>180)&(b>220)


def check():
    previous = None
    for remaining in range(13):
        cyan = frame(f'cell-{remaining}')
        cell = cyan[213:363,387:637]
        lamps,n = ndimage.label(cell)
        assert n==remaining, (remaining,n)
        if remaining:
            assert np.bincount(lamps.ravel())[1:].min()>400
        if previous is not None:
            # One new lamp in each successive image, filling the low row
            # first. Existing lights stay in place as the next one turns on.
            assert np.count_nonzero(previous & ~cell)<10
            y,x = np.where(cell & ~previous)
            assert len(y)>400
            row,col = divmod(remaining-1,4)
            assert abs(np.median(x)-(55+52*col-7*row))<7
            assert abs(np.median(y)-(121-9*col-33*row))<7
        previous = cell
        # The larger receiver strip groups pairs of shots.
        bars = cyan[45:105,195:555]
        assert ndimage.label(bars)[1]==(remaining+1)//2, remaining
    print('Verified 13 power levels, 12 cell lamps and six paired receiver bars')
    for tick in [0,14,34,52,79,103,133]:
        frame(f'charge-{tick}')
        count = frame(f'grip-{tick}')[200:360,380:495].sum()
        if tick<=52:
            assert count<10, (tick,count)
        else:
            assert count>350, (tick,count)
    for name in ['aim','weapon-day','weapon-shade','sprint','trigger-pull','trigger-index']:
        frame(name)
    print('Cell extinguishes on removal and relights during the return stroke')


def check_release():
    # The side camera stays fixed in weapon coordinates. The latch shifts
    # down and left with the extracted cell, then returns under the thumb.
    for tick in (14, 28, 31, 34, 52, 83, 90, 103):
        name = f'thumb-{tick}'
        frame(name)
        y, x = (315, 452) if tick == 52 else (220, 466)
        region = read(name)[y:y+60, x:x+55]
        r, g, b = region.transpose(2, 0, 1)
        amber = (r > 86) & (r > 1.5*g) & (g > 1.65*b) & (g > 42)
        centre = region[22:35, 20:33].mean(axis=(0, 1))
        if tick in (14, 103):
            assert amber.sum() > 970 and centre[0] > 140, name
        else:
            assert 300 < amber.sum() < 575 and centre.max() < 55, name
        yy, xx = np.where(amber)
        assert abs(yy.max() + y - (367 if tick == 52 else 273)) < 3, name
        assert abs(xx.min() + x - (461 if tick == 52 else 477)) < 3, name
    print('Release button visible, covered, displaced, reseated and exposed again')


if __name__ == '__main__':
    check()
    check_release()
