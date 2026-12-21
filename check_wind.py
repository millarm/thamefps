"""Verify the two flags move in the actual game render at fixed viewpoints."""
import numpy as np
from PIL import Image


def check(place):
    def read(i):
        with Image.open(f'build/wind-{place}-{i}.png') as image:
            assert image.size == (960,540)
            return np.array(image.convert('RGB'),dtype=np.int16)

    # In both close-ups the hoist and free edge are inside this rectangle.
    # A same-time repeat checks that the pose does not depend on frame order.
    window = np.s_[100:460,245:715]
    first = read(0)
    assert np.abs(read(4)-first).mean()<0.1
    motion = []
    for i in range(4):
        frame = read(i)
        r,g,b = frame[window].transpose(2,0,1)
        assert np.count_nonzero((r-g>44) & (g<80) & (b<90))>9000
        assert np.count_nonzero((b-r>30) & (r<80) & (g<100))>7000
        if i:
            delta = np.max(np.abs(frame-first),axis=2)>30
            moved = int(delta[window].sum())
            assert moved>9000 and moved>0.95*delta.sum(), (place,i,moved,delta.sum())
            motion.append(moved)
    print(f'{place} flag, {min(motion)} to {max(motion)} changed pixels in three poses')


if __name__ == '__main__':
    check('hotel')
    check('garden')
