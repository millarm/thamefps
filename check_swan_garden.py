"""Reproduce the reverse garden camera fit and check the rendered vegetation."""
import json
import numpy as np
from scipy.optimize import least_squares
from check_windows import height, read


# Local metres along the lane, into the plot and up. Use architectural
# points only. Leave movable objects out of the camera fit.
structure = np.array([
    [10.14, 17.92, .14], [10.14, 17.92, 2.24],
    [12.68, 18.55, .14], [12.68, 18.55, 1.78],
    [10.14, 14.30, .14], [10.14, 14.30, 1.78],
    [10.95, 18.44, .95], [12.29, 18.44, .95],
    [10.95, 18.44, 2.14], [12.29, 18.44, 2.14],
])
# Measurements from the reverse property view linked in README at 640 x 426.
photo = np.array([[69, 385], [69, 123], [211, 286], [211, 195], [554, 395],
                  [554, 162], [143, 248], [207, 232], [143, 153], [207, 166]])


def project(camera, points):
    x, y, h, yaw, pitch, fov = camera
    a, b, c = points.T
    f = 213 / np.tan(np.deg2rad(fov / 2))
    d = (a-x)*np.sin(yaw) + (b-y)*np.cos(yaw)
    u = (a-x)*np.cos(yaw) - (b-y)*np.sin(yaw)
    z = d*np.cos(pitch) + (c-h)*np.sin(pitch)
    return np.column_stack((320+u*f/z, 213-((c-h)*np.cos(pitch)-d*np.sin(pitch))*f/z))


with open('survey.json') as source:
    grid = np.array(json.load(source)['elevation']).reshape(-1, 311)/100
axis = np.array([.909, .418])
axis /= np.linalg.norm(axis)


def ground(x, d):
    return height([177.54, 63.46] + axis*x + axis[::-1]*[d, -d], grid)


def view(camera, points):
    q = points.copy()
    q[:, 2] += [ground(x, d)-ground(*camera[:2]) for x, d, _ in q]
    return project(camera, q)


fit = least_squares(lambda v: (view(v, structure)-photo).ravel(),
                    [7, 16, 1.5, 1.58, -.12, 56],
                    bounds=([4, 14, 1.1, 1, -.4, 32], [9.8, 18.2, 2, 2.1, .2, 89]))
camera = [8.528, 15.704, 1.434, np.arctan2(4, .459), -.0083, 89]
assert np.max(np.abs(fit.x-camera)) < .02
errors = np.linalg.norm(view(camera, structure)-photo, axis=1)
print('Architectural fit, median and maximum pixels', np.median(errors), errors.max())
assert np.median(errors) < 14 and errors.max() < 26
pots = np.array([[10.00, 17.675, .316], [12.07, 18.16, .334], [12.27, 17.01, .258]])
offset = view(camera, pots) - [[78, 380], [205, 295], [290, 290]]
print('Planter centre offsets in pixels, surveyed ground', offset.round(1))
assert np.linalg.norm(offset, axis=1).max() < 26

# Test the actual render separately. Dark leaves against a bright sky
# and slender trellis foliage require different coverage thresholds.
image = read('build/lane-garden.png').reshape(3, 426, 2, 640, 2).mean(axis=(2, 4))
for name, x, y, x2, y2, minimum in [
        ('Climber', 30, 74, 201, 146, .10), ('Shrub', 242, 137, 348, 196, .12),
        ('Ivy', 450, 174, 562, 344, .26), ('Potted tree', 241, 231, 324, 281, .025)]:
    r, g, b = image[:, y:y2, x:x2]
    fraction = np.mean((g > r*1.02) & (g > b*1.15))
    print(name, round(fraction, 3))
    assert fraction > minimum, name

# Sample the actual container bodies separately from the point projection.
# At this angle the near rim hides the centre of the long flower box.
def swatch(x, y):
    return image[:, y-4:y+4, x-5:x+5].mean(axis=(1, 2))


box, tub, urn = swatch(78, 380), swatch(202, 280), swatch(272, 281)
assert box.max()-box.min() < 22 and box.mean() < swatch(142, 369).mean()-20
assert tub.max()-tub.min() < 12 and tub.mean() < swatch(235, 282).mean()-39
assert urn[0]-urn[2] > 44 and urn.mean() < swatch(267, 308).mean()-26
print('Three planter finishes visible against the paving')
