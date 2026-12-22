"""Town Hall southeast view, 768 by 576 pixels on Komoot highlight 4444510.

Only the viewpoint and lens are fitted. The construction dimensions come
from Hall in TownHall.swift. Approximate clicks are recorded here so the
comparison can be repeated without distributing the photograph.
"""
import numpy as np
from scipy.optimize import least_squares

# Across, along, height, image column, image row. The anchors follow the
# eaves, base, parapet and upper trim. Coordinates are in metres and pixels.
# Preserve the original registration across revisions. check_hall_roof.py
# projects the revised roof through this same camera.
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

def stop_posts(path):
    """Scan below the mid rail in the matched southeast view."""
    from check_windows import read
    from scipy.ndimage import find_objects, label

    r, g, b = read(path)
    assert r.shape == (576, 768)
    steel = (r < 49) & (g < 55) & (b < 67)
    # A rear support visible through the glass is interrupted by the
    # seat. Keep the partially shaded edges for the centroid, but
    # require the core to cover at least 90% of the scan.
    coverage = steel[420:455, 287:452].mean(axis=0)
    spans = [s[0] for s in find_objects(label(coverage > .74)[0])]
    return np.array([287+(s.start+s.stop-1)/2 for s in spans
                     if 2 <= s.stop-s.start <= 7 and coverage[s].max() >= .90])


def check_stop():
    # The outer pair set the span. Check the four intermediate uprights
    # separately to catch a changed pane count or a reversed glass wall.
    expected = np.array([290.5, 315.5, 342.5, 372.5, 405.5, 440.5])
    posts = stop_posts('build/hall-photo.png')
    assert len(posts) == 6, posts
    error = abs(posts-expected)
    print('Shelter uprights', posts, 'internal mean and maximum error', error[1:-1].mean(), max(error))
    assert max(error) < 5
    # Recover the printed scale and compare three map symbols to the
    # footprint centres, independently of the sign's drawing code.
    from check_windows import read, load
    board = read('build/hall-board.png')
    r, g, b = board
    assert board.shape == (3, 800, 1200)
    scale = ((g[493, 640:715] < 65).sum())/50
    assert 0.88 < scale < 1.03, scale
    y, x = np.where((r[275:296, 590:610] > 80) & (g[275:296, 590:610] < 70))
    assert len(x) > 60
    here = np.array([590+x.mean(), 275+y.mean()])
    u = np.array([.68, .73])
    u /= np.linalg.norm(u)
    stop = [-5.15, 7.75] + u*3.77 - np.array([-u[1], u[0]])*2.40
    town = load('town')
    for name in ['Waitrose', 'Thame Library', 'The Birdcage']:
        place = next(b for b in town['buildings'] if b['name'] == name)
        expected = here + (np.mean(place['points'], axis=0)-stop)*scale
        cx, cy = np.rint(expected).astype(int)
        yy, xx = np.where(g[cy-9:cy+10, cx-9:cx+10] < 65)
        assert len(xx) > 18, name
        error = np.linalg.norm([cx-9+xx.mean(), cy-9+yy.mean()]-expected)
        print(name, 'map symbol error in pixels', round(error, 2))
        assert error < 6


def upper_rails(path):
    """Trace the exposed bay above the bus stop in the fixed 768 × 576 view."""
    from scipy.signal import find_peaks
    from check_windows import read

    image = read(path)
    assert image.shape == (3, 576, 768)
    # Follow the course slope across the three lights. Averaging avoids
    # taking a vertical glazing bar or a reflection for a horizontal rail.
    y = np.arange(205, 263)
    rows = [np.interp(y-(x-376)*.207, np.arange(576), image[:, :, x].mean(axis=0))
            for x in range(354, 395)]
    peaks = find_peaks(np.mean(rows, axis=0), prominence=5, distance=10)[0]
    return y[peaks]


def check_sashes():
    from scipy.ndimage import find_objects, label
    from check_windows import read

    # Measured with upper_rails on the source photograph. The same bay
    # informed the heights, so this tests registration, not a held-out fit.
    rows = upper_rails('build/hall-photo.png')
    assert len(rows) == 3, rows
    error = abs(rows - [218, 237, 253])
    print('Upper rails', rows, 'mean and maximum row error', error.mean(), error.max())
    assert error.max() <= 3

    # Condition survey photograph 16, right lower sash. At 1800 px page
    # height in a crop starting at (115,625), rail centres at x=900 are
    # approximately 60, 135, 209, 291. Compare relative spacing because
    # the survey camera is oblique and the game camera faces the wall.
    sash = read('build/hall-sash.png')
    assert sash.shape == (3, 800, 1200)
    for x in [282, 529, 779]:
        column = sash[:, 300:716, x:x+32].mean(axis=(0, 2))
        spans = [s[0] for s in find_objects(label(column > 175)[0])]
        assert len(spans) == 4, (x, spans)
        centres = np.array([(s.start+s.stop-1)/2 for s in spans])
        fractions = (centres[1:3]-centres[0])/(centres[3]-centres[0])
        assert np.allclose(fractions, [75/231, 149/231], atol=.05), fractions
        print('Lower sash', x, 'bar positions as fraction of height', fractions.round(3))
    # Vertical blinds run behind the two clear rows. The obscured bottom
    # row should lose that repeated pattern and retain fine stippling.
    clear = sash[:, 483:552, 515:580].mean(axis=0)
    obscured = sash[:, 601:670, 515:580].mean(axis=0)
    from scipy.signal import find_peaks
    seams = find_peaks(-clear.mean(axis=0), prominence=9, distance=15)[0]
    assert len(seams) == 2 and 21 <= seams[1]-seams[0] <= 30, seams
    assert not len(find_peaks(-obscured.mean(axis=0), prominence=9)[0])
    assert np.std(np.diff(obscured, axis=0)) > 3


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
        check_sashes()
        check_stop()
        error = check_stack_render('build/hall-photo.png')
        assert error.mean() < 7 and error.max() <= 19, 'Check the southeast stack registration'
