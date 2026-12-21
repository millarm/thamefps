"""Measure the bank's front range with the survey and fixed figure 8 camera."""
import argparse

import numpy as np
from scipy.interpolate import RegularGridInterpolator

from check_windows import read
from check_petcare import frontage_cells


def cells():
    depth, offset, z = frontage_cells([60.37, 100.70], [50.35, 91.80])
    # Stay inside the common sample grid and the mapped skew eastern edge.
    mask = (depth>.05)&(depth<6.45)&(offset>=-6.6)&(offset<6.6-.136*depth)
    assert mask.sum() == 81
    return depth[mask], offset[mask], z[mask]


def survey(path):
    depth, x, z = cells()
    data = np.loadtxt(path, delimiter=',', skiprows=1).reshape(65, 133, 3)
    sample = RegularGridInterpolator((data[:, 0, 1], data[0, :, 0]), data[:, :, 2])
    error = abs(sample((depth, x))-z)
    for name, mask in [('all', depth>0), ('front', depth<2.6), ('rear', depth>=2.6)]:
        print(name, mask.sum(), 'cells, mean / median / maximum difference (m)',
              np.round([error[mask].mean(), np.median(error[mask]), error[mask].max()], 3))
    return error.mean()


def skyline(path):
    rgb = read(path)
    assert rgb.shape == (3, 778, 1100)
    b = rgb[2]
    # Exclude the figure caption. The bright blue sky above the stacks
    # and ridge is separated from brick, pots and the pierced capping.
    solid = b<135
    tops = [np.flatnonzero(solid[90:164, 161:192].sum(axis=1)>=4)[0]+90,
            np.flatnonzero(solid[28:115, 705:738].sum(axis=1)>=4)[0]+28]
    ridge = np.argmax(solid[120:235, 365:436], axis=0)+120
    grey = rgb.mean(axis=0)
    slate = np.median(grey[190:235, 374:430])
    brick = np.median(grey[215:238, 266:302])
    print(path, 'pot tops', list(map(int, tops)), 'ridge median', np.median(ridge), 'slate / brick', slate, brick)
    return np.array(tops), ridge, slate/brick


def second_view(path, heights):
    from bank_camera import error
    # Figure 42 uses a different crop and a fit to sash and fascia positions.
    # Project actual roof contacts at 10 cm intervals. Very narrow features,
    # including the strip across the top of the cresting, may fall between rays.
    x, d, h = np.loadtxt(heights, delimiter=',', skiprows=1).T
    camera = (7.08481251, 16.92355904, 1.3, -11.93479365, 12.04509803, 39.71373341)
    projected = error(camera, np.column_stack((x, h, -d, x*0, x*0)), (299.5, 278), 278)
    ref = read(path)
    assert ref.shape == (3, 556, 600)
    profile = (ref[2]<135).argmax(axis=0)

    def highest(i):
        return projected[abs(projected[:, 0]-i)<2.5, 1].min()

    ridge = np.mean([abs(highest(i)-profile[i]) for i in range(125, 206)])
    pot = abs(profile[398:432].min()-min(highest(i) for i in range(398, 432)))
    print('Figure 42, mean ridge and right pot differences (px)', np.round([ridge, pot], 2))
    return ridge, pot


if __name__ == '__main__':
    parser = argparse.ArgumentParser()
    parser.add_argument('--figure42', help='600 × 556 photograph on design code page 51')
    args = parser.parse_args()
    heights = 'build/bank-heights.csv'
    assert survey(heights)<.64
    pots, ridge, contrast = skyline('build/bank-photo.png')
    target, line, relative = skyline('build/figure8.png')
    print('Figure 8, mean ridge difference (px)', round(abs(ridge-line).mean(), 2))
    assert abs(pots-target).max()<=3
    assert abs(ridge-line).mean()<2.5
    assert abs(contrast-relative)<.3
    if args.figure42:
        delta, top = second_view(args.figure42, heights)
        assert delta<4.8 and top<5
