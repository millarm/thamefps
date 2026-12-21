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
