"""Town Hall southeast view, 768 by 576 pixels on Komoot highlight 4444510.

Only the viewpoint and lens are fitted. The construction dimensions come
from Hall in TownHall.swift. Approximate clicks are recorded here so the
comparison can be repeated without distributing the photograph.
"""
import numpy as np
from scipy.optimize import least_squares

# Across, along, height, image column, image row. The anchors follow the
# eaves, base, parapet and upper trim. Coordinates are in metres and pixels.
anchors = np.array([
    [-5.05, 8.47, 8.45, 422, 125], [5.05, 8.47, 8.45, 616, 191],
    [0, 8.47, 12.7, 531, 68], [-5.05, -11.35, 8.45, 104, 235],
    [-4.85, -11.215, .16, 110, 442], [-4.85, 8.34, .16, 432, 461],
    [-4.85, 11.215, .16, 547, 463], [-4.85, 11.215, 3.12, 542, 332],
    [4.85, 11.215, 3.12, 691, 347], [-4.85, 8.34, 4.93, 427, 265],
    [0, 8.5, 6.32, 528, 232], [0, 8.5, 9.65, 528, 137],
])
# Independent of the camera fit. Three arch crowns, the original vent and
# cap, two door heads and a window sill. Several edges are partly obscured.
review = np.array([
    [-4.85, 6.382, 7.68, 376, 178], [-4.85, 2.47, 7.68, 297, 200],
    [-4.85, -1.44, 7.68, 238, 216], [-4.38, 4.36, 9.48, 330, 132],
    [-4.38, 4.36, 12.33, 335, 54], [-3.72, 11.215, 2.30, 561, 371],
    [0, 11.215, 2.30, 638, 366], [-1.86, 11.215, 1.32, 598, 409],
])


# The two chimney clicks subsequently informed this revision. Compare them
# separately, keeping both the camera and the original residuals reproducible.
stack = np.array([
    [-4.75-.063, 4.36, 9.54, 330, 132],
    [-4.75-.115, 4.36, 12.10, 335, 54],
])


def residuals(t, data):
    x, z, y, yaw, pitch, fov = t
    u, v, w = (data[:, :3] - [x, z, y]).T
    f = 288 / np.tan(fov / 2)
    r = np.cos(yaw) * u + np.sin(yaw) * v
    a = np.sin(yaw) * u - np.cos(yaw) * v
    depth = a * np.cos(pitch) + w * np.sin(pitch)
    image = np.c_[384 + f * r / depth,
                  288 - f * (w * np.cos(pitch) - a * np.sin(pitch)) / depth]
    return image - data[:, 3:]


if __name__ == '__main__':
    fit = least_squares(lambda t: residuals(t, anchors).ravel(),
                        [-15, 18, 1.65, .85, .2, .96],
                        bounds=([-40, 12, 1.35, .2, .03, .35],
                                [-9, 40, 2.1, 1.5, .4, 1.4]),
                        loss='soft_l1', f_scale=4)
    print('Local across, along, height, yaw, pitch and field of view (radians)', fit.x)
    print('Angles in degrees', np.degrees(fit.x[3:]))
    for name, points in [('fit', anchors), ('original review', review), ('revised chimney', stack)]:
        diff = residuals(fit.x, points)
        dist = np.linalg.norm(diff, axis=1)
        print(name, 'median and maximum error in pixels', np.median(dist), max(dist))
        print(diff.round(1))

# Approximate kerb-relative registration of the furniture using the same view.
# The bus-stop marker lies on the kerb, not in the middle of the shelter.
def shelter_landmarks(along, setback, fascia, sign):
    axis = np.array([.68, .73])
    axis /= np.linalg.norm(axis)
    normal = np.array([-axis[1], axis[0]])
    ridge = np.array([16.06, 15.66])
    ridge /= np.linalg.norm(ridge)
    across = np.array([ridge[1], -ridge[0]])

    def local(x, z, y):
        d = np.array([-5.15, 7.75]) + x*axis + z*normal - [-1.99, -1.94]
        return [across @ d, ridge @ d, y]

    return np.array([
        local(along-2.24, setback+.62, .16), local(along+2.24, setback+.62, .16),
        local(along+2.24, setback-.68, .16), local(along-2.24, setback+.62, fascia),
        local(along+2.24, setback+.62, fascia), local(along+2.86, setback+.46, .16),
        local(sign, setback-.41, .16), local(sign, setback-.41, 2.72),
    ])


if __name__ == '__main__':
    photo = np.array([[285, 461], [443, 469], [461, 469], [292, 360],
                      [445, 347], [502, 473], [590, 484], [581, 338]])

    def stop_error(p):
        return residuals(fit.x, np.c_[shelter_landmarks(*p), photo]).ravel()

    # Limit the setback to leave a passage behind the glass. The flag is
    # adjusted independently after this initial fit to the physical posts.
    stop = least_squares(stop_error, [3.06, -1.14, 2.47, 8.52],
                         bounds=([2.94, -2.05, 2.25, 8], [5.3, -1.1, 2.67, 11]))
    print('Shelter along kerb, lateral offset, fascia height, sign along kerb', stop.x)


def check_stack_render(path):
    """Measure red masonry edges in the actual southeast render.

    The first five scanlines cross the shaft, the rest its widening
    shoulders. Omit lower rows where the main gable meets the right edge.
    These photo measurements were excluded from the geometry adjustment.
    """
    import warnings
    import rasterio
    from rasterio.errors import NotGeoreferencedWarning

    rows = [65, 75, 85, 95, 105, 110, 115, 120]
    photo_edges = np.array([[323, 353]]*5 + [[322, 353], [317, 352], [316, 361]])
    with warnings.catch_warnings():
        warnings.simplefilter('ignore', NotGeoreferencedWarning)
        with rasterio.open(path) as src:
            assert (src.width, src.height) == (768, 576)
            r, g, b = src.read([1, 2, 3]).astype(float)
    brick = (r > b+8) & (r > g+6) & (r > 65)
    edges = []
    for y in rows:
        x = np.flatnonzero(brick[y, 286:380]) + 286
        assert x.size > 15, f'Missing stack in row {y}'
        edges.append([x.min(), x.max()])
    error = np.abs(np.array(edges) - photo_edges)
    print('Rendered shaft and shoulder edges', np.array(edges).tolist())
    print('Mean and maximum error in pixels', error.mean(), error.max())
    return error


if __name__ == '__main__':
    import sys
    if '--render' in sys.argv:
        error = check_stack_render('build/hall-photo.png')
        assert error.mean() < 7 and error.max() <= 19, 'Check the southeast stack registration'
