"""Compare the two tower openings and steel slides with the Elms Park opening photo."""
from pathlib import Path
import numpy as np
from scipy.ndimage import zoom
from check_windows import read
from scipy.optimize import least_squares
from bank_camera import error


def camera():
    # The depth of the camera relative to the main tower is fixed at an
    # estimated 10 m. Keep original anchors so changes to the lower deck
    # cannot move the camera. Coordinates are along, height, towards path.
    anchors = np.array([
        [-.72, 4.402, .72, 417, 75], [.72, 4.402, .72, 528, 67],
        [.72, 4.402, -.72, 590, 96], [-.72, 0, .72, 425, 512],
        [.72, 0, .72, 537, 512], [.72, 0, -.72, 596, 496],
        [2.71, 0, .72, 765, 487], [4.15, 0, .72, 839, 483],
        [-3.56, .88, 3.52, 125, 443], [0, 2.38, .73, 476, 294],
        [0, 3.54, .73, 476, 174],
    ])

    def residual(v):
        return error([v[0], 10, *v[1:]], anchors, (525, 393.5), 393.5).ravel()

    fit = least_squares(residual, [-4, 1.3, 24, 4, 49], loss='soft_l1', f_scale=12,
                        bounds=([-10, 1, -10, -15, 25], [5, 1.7, 70, 30, 85]))
    print('Camera x, height, yaw, pitch and field of view', fit.x)
    assert np.allclose(fit.x, [-3.375, 1.284, 21.6103, -.68325, 44.00685], atol=.002)
    distances = np.linalg.norm(fit.fun.reshape(-1, 2), axis=1)
    print('Original anchor median and max error in pixels', np.median(distances), distances.max())


def tower_fit():
    # Keep the camera fixed. Fit only the horizontal position, orientation,
    # post radius from centre and height. The sixth corner is not observed.
    view = [-3.375, 10, 1.284, 21.610293, -.683255, 44.00685]
    caps = np.array([[590, 96], [528, 67], [417, 75], [388, 110], [455, 132]])
    feet = np.array([[596, 496], [537, 512], [425, 512], [397, 496]])

    def residual(parameters):
        x, z, radius, angle, height = parameters
        a = np.arange(5)*np.pi/3 + angle
        points = np.column_stack((x+radius*np.cos(a), np.full(5, height),
                                  z+radius*np.sin(a), caps))
        lower = points[:4].copy()
        lower[:, 1], lower[:, 3:] = .05, feet
        return error(view, np.vstack((points, lower)), (525, 393.5), 393.5).ravel()

    fit = least_squares(residual, [-.1, 0, 1.15, .22, 4.4])
    print('Tower centre, radius, angle and height', np.round(fit.x, 4))
    model = [.089, .284, 1.085, .498, 4.236]
    assert np.allclose(fit.x, model, atol=.001)
    delta = np.linalg.norm(residual(model).reshape(-1, 2), axis=1)
    print('Nine fitted tower landmarks, median and worst error', np.median(delta), delta.max())
    assert delta.max() < 7


def rail(rgb, threshold):
    # Independently read the cream fascia and both red rails, which
    # were not included in the nine-landmark fit above.
    r, g, b = rgb
    panel = (rgb.min(0) > threshold) & (np.ptp(rgb, axis=0) < 38)
    rows = np.flatnonzero(panel[274:370, 453:489].mean(1) > .85)+274
    y = int(np.median(rows))
    columns = np.flatnonzero(panel[y-4:y+4, 407:567].mean(0) > .5)+407
    red = (r > g*1.6) & (r > b*1.45) & (r > 85)
    levels = []
    for lo, hi in [(140, 200), (250, 305)]:
        counts = red[lo:hi, 438:519].sum(1)
        levels.append(int(lo+counts.argmax()))
        assert counts.max() > 45
    print('Fascia extent', columns[0], columns[-1], rows[0], rows[-1], 'rail rows', levels)
    return np.array([columns[0], columns[-1], rows[0], rows[-1], *levels])


def measure(image):
    assert image.shape == (3, 787, 1050)
    # The cream panels surround a narrow upper slot and wider lower hole.
    # Reject the wood and grass seen through them, even on the sunlit side.
    panel = (image.min(0) > 126) & (np.ptp(image, axis=0) < 34)
    spans = []
    for lo, hi in [(308, 326), (429, 440)]:
        holes = np.flatnonzero(panel[lo:hi, 780:824].mean(0) < .5) + 780
        groups = np.split(holes, np.where(np.diff(holes) > 1)[0]+1)
        gap = max(groups, key=len)
        spans.append([int(gap[0]), int(gap[-1])])
    steel = (image.min(0) > 120) & (np.ptp(image, axis=0) < 50)
    # Width of the portion of the chute facing the viewer and the
    # projected right edge of the newly folded skirt on the tube exit.
    slide = np.median(steel[389:431, 854:1020].sum(axis=1))
    apron = np.median(steel[600:628, :158].sum(axis=1))
    print('Slot and lower opening', spans, 'chute and apron widths', slide, apron)
    return np.array(spans), slide, apron


if __name__ == '__main__':
    camera()
    source = read(Path('build/play-ref.jpg'))
    assert source.shape == (3, 1920, 2560)
    ref = zoom(source, (1, 787/1920, 1050/2560), order=1)
    photo, chute, lip = measure(ref)
    tower_fit()
    image = read('build/play-photo.png')
    # Estimate the sensitivity of the panel span to the shaded edge.
    for threshold in [110, 130]:
        ref_edges = rail(ref, threshold)
        edges = rail(image, threshold)
        previous = np.array([436, 558, 291, 325 if threshold == 110 else 324, 156, 270])
        print('Absolute mean edge error, previous and current',
              abs(previous-ref_edges).mean(), abs(edges-ref_edges).mean())
        assert np.max(abs(edges[:2]-ref_edges[:2])) <= 4
        assert np.max(abs(edges[4:]-ref_edges[4:])) <= 4
        assert np.max(abs(edges[2:4]-ref_edges[2:4])) <= 11
        assert abs(edges-ref_edges).mean() < 4
    game, deck, apron = measure(image)
    print('Edge differences', game-photo)
    assert np.abs(game-photo).max() <= 5
    assert abs(chute-deck) <= 16 and abs(lip-apron) <= 12
    # In the gate-side view, sample the exposed metal and the dark cheeks
    # at successive heights, excluding the grass and hedge behind them.
    view = read('build/play-chute.png')
    assert view.shape == (3, 800, 1200)
    for y in [360, 435, 535]:
        bed = view[:, y-3:y+4, 420:860].mean(axis=(0, 1))
        spans = np.flatnonzero(bed > 159)
        strip = max(np.split(spans, np.where(np.diff(spans) > 1)[0]+1), key=len)
        print('Chute at row', y, 'steel width', len(strip))
        assert len(strip) > 90 and strip[0] >= 12 and strip[-1] < len(bed)-12
        # Sample inside each cheek, beyond the bevel and antialiased edge.
        for cheek in [bed[strip[0]-12:strip[0]-7], bed[strip[-1]+8:strip[-1]+13]]:
            assert np.median(cheek) < 90
