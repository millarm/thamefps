"""Measure the windows opposite Town Hall against the Fields Commercial photo."""
from pathlib import Path
import sys
import warnings

import numpy as np
import rasterio
from rasterio.errors import NotGeoreferencedWarning

from check_greyhound import rectify


def windows(image, number, corners, photo, centres):
    # The upper wall extends from the coping to the top of the fascia.
    # Rectify each parcel separately because the rooflines are stepped.
    r, g, b = image
    row, col = np.where((b >= r) & (r < 138) & (b > 48))
    xy = rectify(corners, np.column_stack((col, row)))
    x, y = xy.T
    divisions = [0.07, 0.37, 0.66, 0.94] if number == 108 else [0.09, 0.5, 0.91]
    measured = []
    for lo, hi in [(0.12, 0.55), (0.57, 0.98)]:
        for left, right in zip(divisions, divisions[1:]):
            glass = xy[(x > left) & (x < right) & (y > lo) & (y < hi)]
            assert len(glass) > 950, (number, lo, left, len(glass))
            measured.append(glass.mean(axis=0))
    offsets = measured - rectify(photo, centres)
    print(f"No. {number} window offsets as percentages of upper wall width and height")
    print(np.round(offsets*100, 2))
    return offsets


def check(directory):
    warnings.filterwarnings("ignore", category=NotGeoreferencedWarning)
    with rasterio.open(directory / "east-row.png") as src:
        assert src.shape == (800, 1200)
        image = src.read([1, 2, 3]).astype(float)
    # Hand-picked points on img-8169.jpeg at 650 px wide. Four corners
    # per facade followed by the top and bottom rows from left to right.
    hardware = windows(image, 108,
                       [(490, 177), (842, 177), (867, 440), (477, 440)],
                       [(67, 123), (236, 80), (228, 253), (53, 262)],
                       [(96, 164), (140, 155), (193, 146), (91, 228), (137, 223), (189, 220)])
    optician = windows(image, 109,
                       [(847, 227), (1099, 227), (1140, 438), (867, 438)],
                       [(234, 124), (395, 87), (400, 267), (228, 267)],
                       [(276, 170), (339, 162), (276, 242), (339, 238)])
    delta = np.abs(np.vstack([hardware, optician]))
    print("Mean absolute offsets (%)", np.round(delta.mean(axis=0)*100, 2))
    assert delta[:, 0].max() < 0.03 and delta[:, 1].max() < 0.04


if __name__ == "__main__":
    check(Path(sys.argv[1] if len(sys.argv) > 1 else "build"))
