"""Check horizontal sash and dormer spacing against the listing photograph."""
import warnings

import numpy as np
import rasterio
from rasterio.errors import NotGeoreferencedWarning

from check_greyhound import rectify

# British Listed Buildings 101047987-356784-800.jpg. Mark the ends of the
# eaves and awning line, then glass centres. The pitched roof sits behind
# the frontage, so only compare horizontal positions on the wall plane.
photo = rectify([(45, 211), (701, 182), (706, 300), (20, 324)],
                [(160, 140), (359, 132), (525, 127),
                 (129, 271), (330, 265), (510, 260)])
with warnings.catch_warnings():
    warnings.filterwarnings("ignore", category=NotGeoreferencedWarning)
    with rasterio.open("build/bazaar-row.png") as src:
        assert src.shape == (800, 1200)
        r, g, b = src.read([1, 2, 3]).astype(float)
row, col = np.where((b >= r) & (r < 138) & (b > 48))
xy = rectify([(165, 316), (804, 316),
              (810, 452), (143, 452)], np.column_stack((col, row)))
x, y = xy.T
measured = []
for low, high in [(-0.74, -0.21), (0.25, 0.99)]:
    for left, right in [(0.08, 0.3), (0.31, 0.6), (0.62, 0.87)]:
        glass = x[(x > left) & (x < right) & (y > low) & (y < high)]
        assert len(glass) > 950
        measured.append(glass.mean())
delta = np.array(measured)-photo[:, 0]
print("Dormer and sash offsets as percentages of the frontage", np.round(delta*100, 2))
assert np.max(np.abs(delta)) < 0.045
