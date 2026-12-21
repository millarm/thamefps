"""Check the launch, near miss and recovery in renderIncoming's High Street views."""
import numpy as np

from check_lighting import read


def measure(stage):
    red, green, blue = read('incoming-' + stage).transpose(2, 0, 1)
    warm = (red > 244) & (green > 120) & (blue < 150) & (green > blue + 55)
    # The warning bar is centred above the sight. Exclude the drone itself
    # from the band where the shot moves left during a rightward sidestep.
    width = np.count_nonzero(warm[235:240, 446:578].any(axis=0))
    _, x = np.where(warm[260:350, 100:500])
    print(stage, 'bar width', width, 'pulse pixels', len(x))
    return width, x + 100


if __name__ == '__main__':
    warning, start = measure('warning')
    flight, distant = measure('flight')
    near, streak = measure('pass')
    end, clear = measure('clear')
    assert warning >= 128 and 62 <= flight <= 75 and 7 <= near <= 18 and end == 0
    assert len(start) < 10 and len(clear) < 10
    assert 20 < len(distant) < 125 and 475 < distant.mean() < 495
    assert 2000 < len(streak) < 4500 and np.ptp(streak) > 140 and streak.max() < 370

    # Compare matched frames after eliminating the drone with a pulse still
    # in flight. Its launch point must remain distinct from the next target.
    y, x = np.indices((576, 1024))
    x, y = x+0.5-512, 288-y-0.5
    radius = np.hypot(x, y)
    for name, dx, dy in [('front',0,1), ('right',1,0), ('rear',0,-1), ('left',-1,0)]:
        image = read('shield-'+name)
        control = read('shield-'+name+'-clear')
        changed = np.max(np.abs(image-control), axis=2) > 5
        red, green, blue = image.transpose(2, 0, 1)
        ring = changed & (radius>110) & (radius<122)
        paint = ring & (red>235) & (green<105) & (blue<95)
        along, across = x*dx+y*dy, x*dy-y*dx
        assert not changed[radius<110].any(), 'Shield arc obscures the sight'
        assert 210 < paint.sum() < 370 and along[paint].min() > 104
        assert abs(across[paint].mean()) < 2 and np.ptp(across[paint]) > 75
        stripe = ring & (np.abs(across)<5) & (along>113) & (green>213) & (blue>210)
        assert stripe.sum() >= 25
        print(name, 'shield arc pixels', paint.sum(), 'centre highlight', stripe.sum())
