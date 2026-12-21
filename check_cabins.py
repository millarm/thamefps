"""Measure visible interiors through the actual glass in matched street views."""
import numpy as np
from check_windows import read


def compare(name, minimum, top, bottom):
    full = read(f'build/{name}.png')
    empty = read(f'build/empty-{name}.png')
    assert full.shape == empty.shape == (3, 800, 1200)
    delta = np.max(np.abs(full - empty), axis=0)
    changed = delta > 6
    y, x = np.where(changed)
    print(name, len(x), 'changed pixels, bounds', tuple(map(int, (x.min(), y.min(), x.max(), y.max()))))
    assert len(x) > minimum
    # The roof, sills, tarmac and buildings outside the window band must
    # remain unchanged when only the nearest interior is switched off.
    assert y.min() >= top and y.max() < bottom
    return full.mean(axis=0), changed


if __name__ == '__main__':
    front, visible = compare('windscreen', 85000, 255, 565)
    for x in [450, 690]:
        assert visible[310:375, x:x + 68].sum() > 2700, 'front headrest'
    # Seen from the bonnet the driver's wheel is on the left of the image.
    driver = front[370:395, 438:492].mean()
    passenger = front[370:395, 708:762].mean()
    print('Driver and passenger luminance', driver, passenger)
    assert driver + 5 < passenger
    _, side = compare('hatch-side', 7750, 266, 390)
    assert side[:, :355].sum() == side[:, 980:].sum() == 0
    compare('passenger-window', 72000, 212, 555)
    compare('driver-window', 270000, 118, 762)
