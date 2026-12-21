"""Measure plan coverage between fitted stations, using the same EA survey."""
import numpy as np
from scipy.spatial import cKDTree
import shapely as sh

from verges import corridor, existing, exclusions, fit, read, samples


def compare_photos():
    # Normalised positions of the left stripe on rows BETWEEN those used
    # to fit the camera. Omit the obscured or broken stretches of paint.
    from check_map import read as pixels
    cases = {
        '4097009': ([.625, .675, .725, .775, .825, .875],
                    [.491, .461, .417, .368, .309, .273]),
        '3021386': ([.575, .675, .725, .775, .825, .875],
                    [.239, .183, .139, .095, .055, .012]),
    }
    for key, (rows, expected) in cases.items():
        rgb = pixels('bypass-'+key)
        _, height, width = rgb.shape
        positions = []
        for y in rows:
            row = rgb[:, round(height*y), :].mean(axis=0)
            line = np.flatnonzero(row > 194)
            assert len(line), (key, y)
            first = np.split(line, np.flatnonzero(np.diff(line) > 1)+1)[0]
            positions.append(first.mean()/width)
        residual = np.abs(np.array(positions)-expected)
        print(key, 'left stripe median and maximum error as fractions of width',
              round(np.median(residual), 4), round(residual.max(), 4))
        assert np.median(residual) < .025 and residual.max() < .05


def audit():
    town = read('town')
    sections = np.array(read('verges'))
    assert np.array_equal(sections, fit(town))
    p, h, radius, axis = sections[:, :2], sections[:, 2], sections[:, 3], sections[:, 4:]
    assert np.allclose(np.linalg.norm(axis, axis=1), 1, atol=.0001)
    assert h.min() >= 1.05 and h.max() <= 7.5
    assert not cKDTree(p).query_pairs(1.69)
    assert not exclusions(town).query(sh.points(p), predicate='dwithin',
                                      distance=np.maximum(radius, 1.48)).size
    gap = sh.distance(sh.points(p), corridor(town))
    assert gap.max() < 16.1 and gap.min() > 5.5, (gap.min(), gap.max())
    inside = sh.contains_xy(sh.Polygon(town['boundary']), *p.T)
    print(len(p), 'sections,', inside.sum(), 'inside, height deciles', np.quantile(h, [.1,.5,.9]))

    points, _, heights, live = samples(town, start=2.1)
    q = points[:, :, :, 1].reshape(-1, 2)
    target = live[:, :, :, 1].ravel()
    low = target & (heights[:, :, :, 1].ravel() < 3)
    trees = existing(town)
    a, b = cKDTree(q).sparse_distance_matrix(cKDTree(trees[:, :2]), trees[:, 3].max(),
                                             output_type='coo_matrix').nonzero()
    before = np.zeros(len(q), dtype=bool)
    before[a[np.linalg.norm(q[a]-trees[b, :2], axis=1) <= trees[b, 3]]] = True
    pairs = cKDTree(q).sparse_distance_matrix(cKDTree(p), 2.4, output_type='coo_matrix')
    i, j = pairs.row, pairs.col
    delta = q[i]-p[j]
    along = np.sum(delta*axis[j], axis=1)
    cross = np.sum(delta*axis[j, ::-1]*[-1, 1], axis=1)
    added = np.zeros(len(q), dtype=bool)
    added[i[(along/1.48)**2+(cross/radius[j])**2 <= 1]] = True
    for name, mask in [('all',target), ('low',low), ('western',target & (q[:, 0] < -1250))]:
        old = before[mask].mean()
        new = (before | added)[mask].mean()
        print(name, mask.sum(), f'{old:.1%} to {new:.1%}')
        assert new > old+.1
    print('Vegetation evidence at newly covered samples', target[added & ~before].mean())


if __name__ == '__main__':
    audit()
    compare_photos()
