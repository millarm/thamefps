"""Re-register design code figure 55 using the wall as well as the church.

The marks use the same 670 x 652 crop as church_camera.py. The two brick
edges are soft, so they receive less weight than the architectural anchors.
"""
import numpy as np
from scipy.optimize import least_squares

from bank_camera import error
from check_windows import height, load, read
from church_camera import anchors, review

town = load('town')
grid = np.array(load('survey')['elevation']).reshape(225, 311)/100
centre = np.array([-236.8, -391.9])
basis = np.array([[.9917, .129], [-.129, .9917]])
basis /= np.linalg.norm(basis[0])
church = next(b for b in town['buildings'] if b['id'] == 97558663)
datum = height(np.mean(church['points'], axis=0), grid)
a, b = (np.array(town['churchyard'])[[-1, 0]]-centre)@basis.T
u = (b-a)/np.linalg.norm(b-a)
n = u[::-1]*[-1, 1]
rows = [510, 575, 648]
edges = [(1, [51, 98, 166]), (-1, [106, 208, 322])]


def ground(p):
    return height(centre+p@basis, grid)-datum


def project(cam, pts):
    x, z, h, yaw, pitch, vfov, roll = cam
    y = ground(np.array([x, z]))+h
    raw = error((x, z, y, yaw, pitch, vfov), np.c_[pts, np.zeros((len(pts), 2))], (0, 0), 326)
    c, s = np.cos(np.deg2rad(roll)), np.sin(np.deg2rad(roll))
    return raw@[[c, s], [-s, c]]+[335, 326]


def residual(cam, data):
    return project(cam, data[:, :3])-((data[:, 3:]-[550, 389])*326/389+[335, 326])


def wall(cam, side):
    pts = [a+t*u+.21*side*n for t in np.linspace(0, cam[1]-a[1]-1, 40)]
    return project(cam, [[p[0], ground(p)+.95, p[1]] for p in pts])


def fit(cam):
    out = list(residual(cam, anchors).ravel())
    for side, x in edges:
        pts = wall(cam, side)
        out.extend((np.interp(rows, pts[:, 1], pts[:, 0])-x)*.6)
        out.extend((pts[0]-[44-10*side, 468])*.65)
    return out


def register():
    cam = least_squares(fit, [-13, 65, 1.67, 16, 9, 50, 4], bounds=(
        [-17, 58, 1.35, 0, 3, 36, -10], [-8, 71, 2.1, 35, 18, 65, 10])).x
    print('East, south, above ground, yaw, pitch, vertical FOV, roll', cam)
    print('Above church datum', ground(cam[:2])+cam[2])
    for name, data in [('architecture', anchors), ('review', review)]:
        dist = np.linalg.norm(residual(cam, data), axis=1)
        print(name, 'median and maximum error in pixels', np.median(dist), max(dist))
        assert np.median(dist) < 10 and max(dist) < 23
    for side, x in edges:
        pts = wall(cam, side)
        dx = np.interp(rows, pts[:, 1], pts[:, 0])-x
        print('Coping edge', side, 'offsets in pixels', dx.round(1))
        assert max(abs(dx)) < 12
    return cam


def foliage(rgb):
    # A colour proxy for visual obstruction, sensitive to lighting and season.
    r, g, b = rgb
    green = (g-r > 5) & (g-b > 8)
    return np.array([green[360:450, :155].mean(), green[360:436, 150:326].mean(),
                     green[360:440, 310:542].mean(), green[355:445, :542].mean()])


def crown_rows(rgb):
    """Median row of green pixels on either side of the tall central trees."""
    r, g, b = rgb
    green = (g-r > 5) & (g-b > 8)
    return np.array([330 + np.median(np.nonzero(green[330:440, x:end])[0])
                     for x, end in [(44, 124), (316, 511)]])


def rendered():
    # Compare the real Metal frame with the photograph at the latter's scale.
    rgb = read('build/church-road.png')
    assert rgb.shape == (3, 1304, 1340)
    r, g, b = rgb.reshape(3, 652, 2, 670, 2).mean(axis=(2, 4))
    # Fractions measured from the unmodified figure 55 crop using foliage().
    reference = np.array([.268, .581, .357, .370])
    measured = foliage((r, g, b))
    print('Green fraction at porch, transept, chancel and across path', measured.round(3))
    assert np.max(abs(measured-reference)) < .12
    # The same foliage fraction can hide a different row of windows.
    crowns = crown_rows((r, g, b))
    print('Median pollard rows at porch and chancel', crowns)
    assert np.max(abs(crowns-[391, 410])) < 12
    # The wall face itself is warm rubble, about 20 levels redder than
    # green. Separate the stronger brick colour from the masonry beneath.
    face = np.array([r, g, b])[:, 589:620, 49:90].mean(axis=(1, 2))
    print('Wall face RGB', face.round(1))
    assert np.max(abs(face-[146, 126, 114])) < 16
    clay = (r-g > 30) & (r-b > 32) & (r > 65)
    left, right = np.array([x for side, x in edges])
    for y, lo, hi in zip(rows, left, right):
        xs = np.flatnonzero(clay[y, :hi+30])
        bounds = np.percentile(xs, [4, 96])
        print('Brick band at', y, bounds.round(1), 'reference', lo, hi)
        assert np.max(abs(bounds-[lo, hi])) < 22
        assert clay[y, lo:hi].mean() > .66
    # Trace the post up through the sky to the open bracket and lamp.
    iron = (r < 76) & (g < 83) & (b < 87)
    for y in range(250, 311, 10):
        shaft = np.flatnonzero(iron[y, :40])
        assert 3 <= len(shaft) <= 9
        assert abs(shaft.mean()-(44-(y-231)*.086)) < 27
    assert iron[202:215, 30:40].sum() > 5
    assert b[201:208, 23:28].mean() > 145
    assert (r[205:215, 7:20]-b[205:215, 7:20] > 4).sum() > 30
    # Three low, weathered foreground silhouettes against the grass.
    for x, y in [(337, 580), (385, 571), (473, 606)]:
        stone = np.s_[y-8:y+8, x-6:x+6]
        assert (r[stone] >= g[stone]-5).mean() > .8
        assert g[stone].std() > 6
    print('Church Road lamp, coping and three foreground markers verified')


if __name__ == '__main__':
    register()
    rendered()
