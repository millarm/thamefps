"""Fit roadside scrub from EA one-metre lidar along the mapped bypass."""
import json
from pathlib import Path

import numpy as np
from pyproj import Transformer
import rasterio
from scipy.ndimage import uniform_filter
from scipy.spatial import cKDTree
import shapely as sh


def read(name):
    return json.loads(Path(name+'.json').read_text())


def corridor(town):
    start, end = town['closure']
    ring = town['boundary']
    return sh.LineString(ring[end:] + ring[:start+1])


def samples(town, start=1.0):
    line = corridor(town)
    stations = np.arange(start, line.length, 2.2)
    def xy(d):
        return sh.get_coordinates(sh.line_interpolate_point(line, d))
    u = xy(stations+0.9)-xy(stations-0.9)
    u /= np.linalg.norm(u, axis=1)[:, None]
    normal = u[:, ::-1]*[-1, 1]
    # Sample both verges, including the narrow strip visible outside play.
    centres = xy(stations)[:, None, None, None, :]
    offsets = np.array([-1, 1])[:, None, None, None]*np.arange(6, 17)[:, None, None]
    points = centres + normal[:, None, None, None, :]*offsets
    points = points + u[:, None, None, None, :]*np.array([-.8, 0, .8])[:, None]
    lon, lat = town['origin']
    to_os = Transformer.from_crs(4326, 27700, always_xy=True)
    x, y = to_os.transform(lon+points[..., 0]/69060, lat-points[..., 1]/111260)
    arrays = []
    for name in ('ground', 'first', 'surface'):
        with rasterio.open('build/'+name+'.tif') as ds:
            assert tuple(ds.bounds) == (469000, 204700, 472300, 207100)
            assert ds.res == (1, 1) and ds.crs.to_epsg() == 27700
            arrays.append(ds.read(1))
    ground, first, last = arrays
    i, j = (207100-y).astype(int), (x-469000).astype(int)
    assert i.min() >= 0 and j.min() >= 0
    gap = uniform_filter((first-last > .55).astype('f'), 5)
    heights = (first-ground)[i, j]
    live = (heights > .85) & (gap[i, j] >= .115)
    return points, u, heights, live


def exclusions(town):
    survey = read('survey')
    objects = [sh.LineString(r['points']).buffer(r['width']/2+.25) for r in town['roads']]
    objects += [sh.Polygon(b['points']).buffer(.8) for b in town['buildings']+survey['buildings']]
    objects += [sh.Polygon(p).buffer(.25) for p in town['lots']+town['bays']]
    return sh.STRtree(objects)


def existing(town):
    survey = read('survey')
    trees = [(*p, 9, 3.24) for p in town['trees']]
    trees += [(*p, r) for p, r in zip(survey['trees'], survey['radii'])]
    return np.array(trees + read('woodland'))


def fit(town):
    points, axes, height, live = samples(town)
    mask = exclusions(town)
    trees = existing(town)
    index = cKDTree(trees[:, :2])
    roots = []
    for i, side in np.argwhere(live.sum(axis=(2, 3)) >= 3):
        row = live[i, side]
        cols = np.flatnonzero(row.sum(axis=1) >= 2)
        for group in np.split(cols, np.flatnonzero(np.diff(cols) > 1)+1):
            if not len(group):
                continue
            if row[group].sum() < 4:
                # Single-cell hedges need supporting returns along the road.
                zone = slice(max(0, group[0]-1), group[-1]+2)
                if i == 0 or i+1 == len(live) or min(live[k, side, zone].sum() for k in (i-1,i+1)) < 2:
                    continue
            # Keep compact hedge sections aligned to the road. Wider groups
            # represent banks of scrub and may need a second row.
            for band in np.array_split(group, (len(group)+4)//5):
                h = height[i, side, band][row[band]]
                top = float(np.quantile(h, .85))
                if not 1.05 <= top <= 7.5:
                    continue
                p = points[i, side, band, 1].mean(axis=0)
                nearby = trees[index.query_ball_point(p, 12)]
                if np.any(np.linalg.norm(nearby[:, :2]-p, axis=1) < .84*nearby[:, 3]+.45):
                    continue
                if any(np.linalg.norm(p-q[:2]) < 1.7 for q in roots[-20:]):
                    continue
                radius = min(2.35, .5*len(band)+.12)
                if mask.query(sh.Point(p), predicate='dwithin', distance=max(1.48, radius)+.05).size:
                    continue
                roots.append(np.round([*p, top, radius, *axes[i]], 4))
    return np.array(roots)


if __name__ == '__main__':
    result = fit(read('town'))
    print(len(result), 'verge sections, height quantiles', np.quantile(result[:, 2], [.1,.5,.9]))
    Path('verges.json').write_text(json.dumps(result.tolist(), separators=(',', ':'))+'\n')
