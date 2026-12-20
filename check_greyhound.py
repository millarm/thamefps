"""Measure the two rows of Greyhound Inn windows in the native render."""
from pathlib import Path
import sys
import warnings

import numpy as np
import rasterio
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


def check(directory):
    # British Listed Buildings photograph 101194272-116139-800.jpg, 800 x 600.
    # Hand-picked top corners and fascia ends, then the centres of each sash
    # group. The projecting bay sits forward of the plane used here.
    reference = rectify([(95, 27), (690, 92), (700, 359), (45, 342)],
                        [(216, 117), (427, 133), (605, 158),
                         (204, 255), (426, 265), (615, 273)])
    warnings.filterwarnings("ignore", category=NotGeoreferencedWarning)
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
