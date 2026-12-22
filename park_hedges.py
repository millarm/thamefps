"""Fit hedge sections beside three mapped fence lines around the park.

OSM ways 585167936, 585167937 and 585167939 are tagged only as fences. The
lines come from OpenStreetMap; heights and widths come from the 1 m EA lidar.
Stretches under tall trees are left out because a hedge cannot be told apart.
"""
import json
from pathlib import Path

import numpy as np
from pyproj import Transformer
import rasterio
from scipy.ndimage import map_coordinates
from scipy.spatial import cKDTree
import shapely as sh

from verges import exclusions, read

LINES = [
    [(51.7440674, -0.9722216), (51.7439312, -0.9724443), (51.7442152, -0.9728895), (51.7444411, -0.9732972),
     (51.7445565, -0.9735131), (51.7444859, -0.9736043), (51.7432726, -0.9751387), (51.7424835, -0.9736855)],
    [(51.7424706, -0.9736617), (51.7422932, -0.973335), (51.7426314, -0.9730491), (51.7428681, -0.9728717),
     (51.7436506, -0.9723937), (51.7437796, -0.9724258), (51.7438743, -0.9723453), (51.7440027, -0.9721264)]]
SPACING = 2.2


def fit(town):
    lon, lat = town['origin']
    grid = Transformer.from_crs(4326, 27700, always_xy=True)
    rasters = {}
    for name in ('ground', 'first'):
        with rasterio.open(f'build/{name}.tif') as ds:
            rasters[name] = ds.read(1).astype(float)
            to_cell = ~ds.transform

    def height(q):
        c, r = to_cell*grid.transform(lon+q[..., 0]/69060, lat-q[..., 1]/111260)
        at = [np.asarray(r)-.5, np.asarray(c)-.5]
        return map_coordinates(rasters['first'], at, order=0)-map_coordinates(rasters['ground'], at, order=0)

    survey = read('survey')
    crowns = np.array([(p[0], p[1], 3.24) for p in town['trees']] +
                      [(p[0], p[1], r) for p, r in zip(survey['trees'], survey['radii'])] +
                      [(p[0], p[1], p[3]) for p in read('woodland')])
    index = cKDTree(crowns[:, :2])
    mask = exclusions(town)
    rows, total = [], 0
    offsets = np.arange(-6, 6.01, .5)
    for line in LINES:
        P = np.array([((b-lon)*69060, (lat-a)*111260) for a, b in line])
        for a, b in zip(P, P[1:]):
            length = np.linalg.norm(b-a)
            u = (b-a)/length
            w = np.array([-u[1], u[0]])
            for s in np.arange(SPACING/2, length, SPACING):
                total += 1
                q = a+u*(s+np.array([-.8, 0, .8]))[:, None, None]+w*offsets[None, :, None]
                h = height(q)
                live = np.median((h > .85) & (h < 5.2), axis=0) > .5
                runs = np.split(np.flatnonzero(live), np.flatnonzero(np.diff(np.flatnonzero(live)) > 1)+1)
                runs = [r for r in runs if len(r) >= 2]
                if not runs:
                    continue
                # The run closest to the mapped line belongs to the boundary.
                run = min(runs, key=lambda r: abs(offsets[r]).min())
                top = float(np.quantile(h[:, run], .8))
                p = a+u*s+w*offsets[run].mean()
                if top < 1.05 or abs(offsets[run]).min() > 3.5:
                    continue
                near = crowns[index.query_ball_point(p, 14)]
                if np.any(np.linalg.norm(near[:, :2]-p, axis=1) < .75*near[:, 2]):
                    continue
                # A 1 m grid widens a hedge by about one cell.
                radius = float(np.clip((len(run)*.5-.8)/2, .55, 1.5))
                if mask.query(sh.Point(p), predicate='dwithin', distance=radius+.3).size:
                    continue
                if any(np.linalg.norm(p-r[:2]) < 1.5 for r in rows):
                    continue
                rows.append(np.round([*p, top, radius, *u], 4))
    return np.array(rows), total


if __name__ == '__main__':
    result, total = fit(read('town'))
    print(len(result), 'hedge sections from', total, 'samples; height quantiles', np.quantile(result[:, 2], [.1, .5, .9]),
          'radius', np.quantile(result[:, 3], [.1, .5, .9]))
    Path('park_hedges.json').write_text(json.dumps(result.tolist(), separators=(',', ':'))+'\n')
