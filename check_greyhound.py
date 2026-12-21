"""Compare Greyhound Inn and the two inner court frontages with street photographs."""
from pathlib import Path
import sys
import warnings

import numpy as np
import rasterio
from scipy.signal import find_peaks
from rasterio.errors import NotGeoreferencedWarning


def rectify(corners, points):
    """Project the four corners of the upper facade onto the unit square."""
    system, rhs = [], []
    for (x, y), (a, b) in zip(corners, [(0, 0), (1, 0), (1, 1), (0, 1)]):
        system.extend([[x, y, 1, 0, 0, 0, -x*a, -y*a],
                       [0, 0, 0, x, y, 1, -x*b, -y*b]])
        rhs.extend([a, b])
    matrix = np.append(np.linalg.solve(system, rhs), 1).reshape(3, 3)
    p = np.einsum("ni,ji->nj", np.column_stack((points, np.ones(len(points)))), matrix)
    return p[:, :2]/p[:, 2:]


def court(directory):
    # Denton's 227 x 170 Gloria's image, viewed approximately square on.
    # Normalise with the distance between bay centres, not the crop edges.
    with rasterio.open(directory / "glorias.png") as src:
        assert src.shape == (800, 1200)
        r, g, b = src.read([1, 2, 3]).astype(float)
    frame = (r > 108) & (abs(r-g) < 16) & (abs(g-b) < 18)

    def extent(mask, lo, hi):
        pixels = np.flatnonzero(mask[lo:hi]) + lo
        assert len(pixels) >= 5
        return pixels[0], pixels[-1]

    # Sample the pale jambs below the notices, clear of the chairs.
    line = frame[615:665].mean(axis=0) > .75
    jambs = [extent(line, lo, hi) for lo, hi in [(91, 178), (311, 391), (809, 889), (1022, 1109)]]
    left, right = [(a[1], b[0]) for a, b in [jambs[:2], jambs[2:]]]
    centres = np.mean([left, right], axis=1)
    pitch = centres[1] - centres[0]
    assert 655 < pitch < 750
    sizes = []
    for (x0, x1), cx in zip([left, right], centres):
        stripe = frame[:, int(cx)-66:int(cx)+66].mean(axis=1) > .8
        _, head = extent(stripe, 364, 454)
        sill, _ = extent(stripe, 664, 715)
        sizes.append([x1-x0, sill-head])
    frame_ratios = np.array(sizes)/pitch
    reference = np.array([[47-12, 134-74], [205-169, 135-74]]) / 157.5
    print('Clear opening widths and heights relative to bay spacing', frame_ratios.round(3))
    print('Gloria’s photograph', reference.round(3))
    assert np.abs(frame_ratios-reference).max() < .022
    green = (g > r+4) & (g > b+7)
    assert green[419:655, 460:537].sum() > 900
    assert green[385:453, 504:680].sum() > 400

    # Denton's oblique optician photograph shows the lettering on two
    # lines above the left doorway. The frames on display are illustrative.
    with rasterio.open(directory / "cammack.png") as src:
        assert src.shape == (800, 1200)
        rgb = src.read([1, 2, 3]).astype(float)
    letters = rgb[0, :, 157:395] - rgb[1, :, 157:395] > 22
    assert letters[383:420].sum() > 900 and letters[434:458].sum() > 300
    assert letters[420:432].sum() < 90
    for x, width in [(644, 44), (718, 40), (886, 33)]:
        levels = rgb[:, 528:673, x:x+width].mean(axis=(0, 2))
        peaks, _ = find_peaks(levels, distance=18, prominence=20)
        print('Optician shelf edges', peaks+528)
        assert len(peaks) == 6 and np.all((np.diff(peaks) >= 20) & (np.diff(peaks) <= 27))


def check(directory):
    # British Listed Buildings photograph 101194272-116139-800.jpg, 800 x 600.
    # Hand-picked top corners and fascia ends, then the centres of each sash
    # group. The projecting bay sits forward of the plane used here.
    reference = rectify([(95, 27), (690, 92), (700, 359), (45, 342)],
                        [(216, 117), (427, 133), (605, 158),
                         (204, 255), (426, 265), (615, 273)])
    warnings.filterwarnings("ignore", category=NotGeoreferencedWarning)
    court(directory)
    with rasterio.open(directory / "greyhound.png") as src:
        assert src.shape == (800, 1200)
        red, green, blue = src.read([1, 2, 3]).astype(float)
    # The axes below are measured at 760 px display width. Search across
    # entire storeys for glass, excluding the sky and adjacent buildings.
    row, col = np.where((blue >= red) & (red < 137) & (blue > 48))
    xy = rectify([(120, 79), (647, 79), (681, 282), (80, 282)],
                 np.column_stack((col, row))*760/1200)
    x, y = xy.T
    centres = []
    for top, bottom in [(0.11, 0.46), (0.50, 0.94)]:
        for left, right in [(0.03, 0.36), (0.36, 0.68), (0.68, 0.99)]:
            region = xy[(x > left) & (x < right) & (y > top) & (y < bottom)]
            assert len(region) > 2000, (top, left, len(region))
            centres.append(region.mean(axis=0))
    offsets = np.array(centres) - reference
    print("Sash offsets as percentages of facade width and upper wall height")
    print(np.round(offsets*100, 2))
    print("Mean absolute offsets", np.round(np.abs(offsets).mean(axis=0)*100, 2))
    assert np.abs(offsets[:, 0]).max() < 0.018
    assert np.abs(offsets[:, 1]).max() < 0.048

    # Check that the passage hasn't reverted to black at ground level.
    with rasterio.open(directory / "walk-north.png") as src:
        floor = src.read([1, 2, 3])[:, 590:750, 404:796].mean(axis=0)
        print(f"Passage floor mean {floor.mean():.1f}, standard deviation {floor.std():.1f}")
        assert floor.mean() > 25 and floor.std() > 3


if __name__ == "__main__":
    check(Path(sys.argv[1] if len(sys.argv) > 1 else "build"))
