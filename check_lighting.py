"""Image-space checks for the fixed 1024 x 576 views in renderMovingLight."""
from pathlib import Path
import warnings

import numpy as np
import rasterio
from rasterio.errors import NotGeoreferencedWarning


def read(name):
    with warnings.catch_warnings():
        warnings.simplefilter('ignore', NotGeoreferencedWarning)
        with rasterio.open(Path('build') / (name + '.png')) as src:
            assert (src.width, src.height) == (1024, 576)
            return src.read([1, 2, 3]).transpose(1, 2, 0).astype(float)


def projected_shadow(name, empty):
    # The drone mesh is entirely above row 300 in this view. Only the
    # projected silhouette should change the road and pavement below it.
    delta = (empty[310:] - read(name)[310:]).mean(axis=2)
    y, x = np.where(delta > 7)
    assert 700 < len(x) < 4000, (name, len(x))
    assert np.count_nonzero(delta < -7) < 12, 'shadow brightened the road'
    centre = np.array([x.mean(), y.mean() + 310])
    print(name, 'shadow pixels', len(x), 'centre', centre.round(1))
    return centre


def pulse_spill(scene):
    # The recoil pose is frozen and luminous geometry hidden for these
    # four exposures. Only the local illumination should change.
    assert np.array_equal(read(scene), read(scene+'-restored'))
    for aim in [0, 1]:
        def sample(tick):
            return read(f'{scene}-spill-{aim}-{tick}')

        cold = sample(6)
        energy = []
        for tick in [0, 2, 4]:
            change = sample(tick)-cold
            r,g,b = change.sum(axis=(0,1))
            assert min(g,b)>3*r>0 and change.min()>=-1
            assert np.abs(change[:230]).max()<=1
            assert np.abs(change[:,750:]).max()<=1
            energy.append(b)
        assert .5<energy[1]/energy[0]<.8 and .2<energy[2]/energy[0]<.45
        blue = (sample(0)-cold)[:,:,2]
        if aim:
            assert (blue[340:485,350:455]>6).sum()>600
        else:
            assert (blue[340:398,535:610]>8).sum()>2000
            assert (blue[416:508,450:545]>8).sum()>1000
        # Include the actual luminous mesh and corona to check that the
        # aiming point remains clear even when the barrel is rising.
        burst = read(f'{scene}-burst-{aim}')
        assert abs(burst-cold)[283:294,507:518].max()<=2
        if not aim:
            assert ((burst-sample(0))[:,:,2]>10).sum()>2000
        print(scene,'aim',aim,'blue light at 0, 2 and 4 ticks',np.array(energy,dtype=int))


def check():
    empty = read('drone-empty')
    a = projected_shadow('drone-lit', empty)
    b = projected_shadow('drone-bank', empty)
    assert 45 < b[0] - a[0] < 95 and 8 < a[1] - b[1] < 30

    # Same camera orientation and pose in daylight and in the passage.
    # Measure the ivory receiver and two emissive finishes independently.
    day = read('weapon-day')[380:510, 560:760]
    shade = read('weapon-shade')[380:510, 560:760]
    r, g, b = day.transpose(2, 0, 1)
    ivory = (r > 190) & (r < 230) & (g > 175) & (b > 145) & (b < 195)
    assert ivory.sum() > 200
    loss = np.median((day - shade)[ivory], axis=0)
    assert loss[0] > 45 and loss[0] > loss[2] > 15, loss
    for glow in [(b > 210) & (r < 120) & (g > 170),
                 (r > 235) & (b < 105) & (g > 110)]:
        assert glow.sum() > 100
        assert np.median(abs(day - shade)[glow]) < 2
    for scene in ['weapon-day', 'weapon-shade']:
        pulse_spill(scene)
    print('Receiver RGB decrease in shade', loss, 'with cyan and amber lights stable')


if __name__ == '__main__':
    check()
