"""Fit eight radial lobes around each substantial first-return peak."""
import numpy as np


def profiles(trees, radii, pixel, top, penetration):
    # The integer raster offsets below are relative to the peak pixel.
    # Measure their bearings in local game axes via the local grid Jacobian.
    x, y, h = np.asarray(trees).T
    px, py = pixel(x, y)
    east, south = pixel(x+1, y), pixel(x, y+1)
    result = []
    dy, dx = np.mgrid[-11:12, -11:12]
    for k, r in enumerate(radii):
        if h[k] < 6 or r < 2.2:
            result.append([])
            continue
        i, j = int(py[k]), int(px[k])
        sl = np.s_[i-11:i+12, j-11:j+12]
        height = top[sl]
        foliage = (height > 3) & (penetration[sl] > .17)
        basis = np.array([[east[0][k]-px[k], south[0][k]-px[k]],
                          [east[1][k]-py[k], south[1][k]-py[k]]])
        a, b = np.linalg.inv(basis)
        u, v = a[0]*dx+a[1]*dy, b[0]*dx+b[1]*dy
        dist = np.hypot(u, v)
        sector = np.rint(np.arctan2(v, u)*4/np.pi).astype(int) % 8
        # Discourage reaching across empty pixels into an adjacent tree.
        # Regularise the fit towards the round crown for sparse samples.
        sizes = np.arange(.52*r, min(10, 1.36*r)+1e-8, .25)
        row = []
        for n in range(8):
            use = (sector == n) & (dist > 0) & (dist <= sizes[-1])
            score = np.sum((dist[use] <= sizes[:, None]) * np.where(foliage[use], 1., -1.65), axis=1)
            radius = sizes[np.argmax(score-.48*(sizes-r)**2)]
            outer = use & foliage & (dist >= .40*radius) & (dist <= radius)
            high = np.percentile(height[outer], 65)/h[k] if outer.any() else .72
            # Centimetres of lateral reach, then percentage of peak height.
            row.extend([round(float(radius)*100), round(float(np.clip(high, .52, .99))*100)])
        result.append(row)
    return result
