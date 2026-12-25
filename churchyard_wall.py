"""Fit the stone wall between Priest End and the churchyard.

The line starts from the mapped churchyard edge (OSM way 40521399). The 2022
ground survey steps up by about a metre there, because the churchyard stands
higher than the road. Each station moves to the top of that step, so the wall
holds back the higher ground. The top of the wall is the churchyard level plus
an estimated upstand. Street views show rubble stone, and a short flight of
steps where the footpath crosses. Nothing was measured from them.
"""
import json
from pathlib import Path

import numpy as np
import rasterio
import shapely as sh
from pyproj import Transformer

UPSTAND = .42
GAP = 1.05

load = lambda name: json.loads(Path(name+'.json').read_text())
town = load('town')
lon, lat = town['origin']
into = Transformer.from_crs(4326, 27700, always_xy=True)
ground = rasterio.open('build/ground.tif')


def level(p):
    p = np.atleast_2d(p)
    e, n = into.transform(lon+p[:, 0]/69060, lat-p[:, 1]/111260)
    return np.array([v[0] for v in ground.sample(zip(e, n))], float)


def steady(x, k):
    return np.convolve(np.pad(x, k, mode='edge'), np.ones(2*k+1)/(2*k+1), 'valid')


def find():
    edge = sh.LineString(town['churchyard'][9:15])
    path = min((r for r in town['roads'] if r['width'] < 3 and len(r['points']) > 4),
               key=lambda r: sh.LineString(r['points']).distance(sh.Point(-283, -409)))
    s = np.arange(1, edge.length, 1.)
    p = sh.get_coordinates(sh.line_interpolate_point(edge, s))
    u = sh.get_coordinates(sh.line_interpolate_point(edge, np.minimum(s+4, edge.length)))-sh.get_coordinates(sh.line_interpolate_point(edge, s-1))
    u /= np.linalg.norm(u, axis=1)[:, None]
    n = np.column_stack((-u[:, 1], u[:, 0]))
    n *= np.sign(((np.array([-262, -375])-p)*n).sum(axis=1))[:, None]
    d = np.arange(-2, 9.01, .5)
    z = np.column_stack([level(p+n*k) for k in d])
    low, high = z[:, :5].min(axis=1), np.column_stack([level(p+n*k) for k in (6, 8, 10)]).min(axis=1)
    high = steady(high, 4)
    # First place that has climbed most of the way to the churchyard level.
    at = np.array([d[np.argmax(row > a+.62*(b-a))] for row, a, b in zip(z, low, high)])
    wide = np.pad(at, 4, mode='edge')
    at = steady(np.median(np.lib.stride_tricks.sliding_window_view(wide, 9), axis=1), 4)
    q = p+n*at[:, None]
    way = sh.LineString(path['points'])
    print('footpath crosses at', sh.get_coordinates(sh.LineString(q).intersection(way)).round(2).tolist())
    out, run = [], []
    for spot, top, rise in zip(q, high+UPSTAND, high-low):
        if way.distance(sh.Point(spot)) < GAP:
            if run:
                out.append(run)
            run = []
        else:
            run.append([*spot.round(2).tolist(), round(float(top), 2)])
    out.append(run)
    print('step from road to churchyard (m)', np.percentile(high-low, [10, 50, 90]).round(2),
          'moved from the mapped edge (m)', np.percentile(at, [10, 50, 90]).round(1))
    return [r for r in out if len(r) > 2]


if __name__ == '__main__':
    runs = find()
    for r in runs:
        print(len(r), 'stations', r[0], r[-1])
    Path('churchyard_wall.json').write_text('[\n'+',\n'.join(json.dumps(r) for r in runs)+'\n]\n')
