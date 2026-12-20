"""Compare the two flower masses with the Fields Commercial street view."""
from pathlib import Path
import warnings

import numpy as np
import rasterio
from rasterio.errors import NotGeoreferencedWarning


def baskets(file, limits, top, bottom, pole):
    with warnings.catch_warnings():
        warnings.simplefilter("ignore", NotGeoreferencedWarning)
        with rasterio.open(file) as src:
            r, g, b = src.read([1, 2, 3]).astype(float)
    y, x = np.where((r > g+40) & (b > g+19) & (b > r*0.38) & (r > 87))
    points = []
    for left, right in zip(limits, limits[1:]):
        k = (x > left) & (x < right) & (y > top) & (y < bottom)
        assert k.sum() > 0.005*pole*pole
        low, middle, high = np.percentile(x[k], [2, 50, 98])
        points.append([middle, high-low, np.ptp(np.percentile(y[k], [2, 98]))])
    first, second = np.array(points)/pole
    return np.array([second[0]-first[0], *(first[1:]+second[1:])/2])


# img-8169.jpeg at 650 pixels wide. Use measured pixel spans when the
# optional reference is absent. Only compare proportions, as camera
# elevations, azimuths and flowering dates differ.
photo = Path('build/dyas5.png')
reference = np.array([63, 46.5, 41.5])/201
if photo.is_file():
    observed = baskets(photo, [386, 445, 512], 240, 310, 201)
    np.testing.assert_allclose(observed, reference, atol=0.01)
model = baskets('build/iron-seats.png', [467, 631, 805], 120, 301, 455)
print('Pink centre spacing, mean width and mean height relative to stand height')
print('Photo', reference.round(3), 'render', model.round(3))
assert np.max(np.abs(model-reference)) < 0.065

# From the mapped turn the sign should face the approaching player. Detect
# both red halves with a light bar between them, independent of the mesh.
with warnings.catch_warnings():
    warnings.simplefilter("ignore", NotGeoreferencedWarning)
    with rasterio.open("build/buttermarket-turn.png") as src:
        assert src.shape == (800, 1200)
        red, green, blue = src.read([1, 2, 3]).astype(float)
scarlet = (red > 150) & (red > 2*green) & (red > 1.65*blue)
pale = (green > 190) & (blue > 180) & (red > 200)
x, y = 597, 322
for shift in (-15, 15):
    assert scarlet[y+shift-4:y+shift+4, x-14:x+14].mean() > 0.9
assert pale[y-3:y+3, x-17:x+17].mean() > 0.9
print("Buttermarket sign and white bar visible from the bend")
