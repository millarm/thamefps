"""Fit thick roadside hedges and banks of shrubs beside the named streets.

hedges.py finds narrow clipped hedges with lower ground close behind them.
Main roads such as Kingsey Road and Queen's Road also run beside planting that
is two to five metres deep. Each side of every named street is sampled here in
2.2 m steps. The first returns give the height and width. Places where the
first and last returns differ separate leaves from walls and vehicles. Species
and the shape of each plant are estimates.
"""
import json
import re
from collections import Counter
from pathlib import Path

import numpy as np
import shapely as sh
from scipy.ndimage import uniform_filter
from scipy.spatial import cKDTree

from hedges import known, load, pixel, rise, streets, survey, town
import stock
from verges import existing
import rasterio

STEP, REACH, CELL = 2.2, 14.0, .5
LOW, HIGH = .95, 7.5
SHORTEST = 4
# Hedges seen to be dense to the ground below trees, where the search above
# leaves the planting to the trees. Heights still come from the survey.
DENSE = [[(-797, -25), (-779, -25)], [(-770, -28.5), (-752, -32)]]


def leaves():
    """Where the first and last returns part, as they do in leaves."""
    grids = []
    for name in ('first', 'surface'):
        with rasterio.open(f'build/{name}.tif') as ds:
            grids.append(ds.read(1).astype(float))
    return uniform_filter((grids[0]-grids[1] > .55).astype(float), 5)


def dressed():
    """Ground round the buildings with their own model, planted by hand."""
    ids = {int(k) for f in Path('.').glob('*.swift') for k in re.findall(r'\b\d{6,}\b', f.read_text())}
    return sh.STRtree([sh.Polygon(b['points']) for b in town['buildings']+survey['buildings'] if b['id'] in ids])


def find():
    gap = leaves()
    models = dressed()

    def leafy(p):
        q = pixel(p.reshape(-1, 2)).astype(int)
        c, r = np.clip(q[:, 0], 0, gap.shape[1]-1), np.clip(q[:, 1], 0, gap.shape[0]-1)
        return gap[r, c].reshape(p.shape[:-1])

    solid = known()
    lines = sh.STRtree([sh.LineString([h['a'], h['b']]) for h in load('hedges')])
    walls = sh.STRtree([sh.LineString([h['a'], h['b']]) for h in load('garden_walls')])
    trees = existing(town)
    crowns = cKDTree(trees[:, :2])
    edge = sh.Polygon(town['boundary']).buffer(-2)
    site = sh.Polygon(stock.SITE).buffer(5)
    offsets = np.arange(0, REACH, CELL)
    placed, rows, names = [], [], Counter()
    for road in sorted(town['roads'], key=lambda r: -sh.LineString(r['points']).length):
        if road['width'] < 4 or not road['name']:
            continue
        line = sh.LineString(road['points'])
        s = np.arange(STEP/2, line.length, STEP)
        if len(s) < SHORTEST:
            continue
        def at(d):
            return sh.get_coordinates(sh.line_interpolate_point(line, np.clip(d, 0, line.length)))
        p, u = at(s), at(s+1)-at(s-1)
        u /= np.linalg.norm(u, axis=1)[:, None]
        for side in (1, -1):
            n = np.column_stack((-u[:, 1], u[:, 0]))*side
            d = road['width']/2+.6+offsets
            q = p[:, None]+n[:, None]*d[None, :, None]
            # Three samples along the road steady each step.
            h = np.stack([rise((q+u[:, None]*k).reshape(-1, 2)).reshape(q.shape[:2]) for k in (-.8, 0, .8)])
            top = np.median(h, axis=0)
            live = (top > LOW) & (top < HIGH) & (leafy(q) >= .115)
            hit = solid.query(sh.points(q.reshape(-1, 2)), predicate='intersects')[0]
            free = np.ones(live.size, bool)
            free[hit] = False
            live &= free.reshape(live.shape)
            found = []
            for i in range(len(s)):
                cells = np.flatnonzero(live[i])
                runs = np.split(cells, np.flatnonzero(np.diff(cells) > 1)+1) if len(cells) else []
                runs = [r for r in runs if len(r) >= 2]
                # The planting nearest the road is the one seen from it.
                found.append(runs[0][:12] if runs else None)
            i = 0
            while i < len(s):
                if found[i] is None:
                    i += 1
                    continue
                j = i
                while j+1 < len(s) and found[j+1] is not None and abs(d[found[j+1]].mean()-d[found[j]].mean()) < 2:
                    j += 1
                if j-i+1 >= SHORTEST:
                    for k in range(i, j+1):
                        for band in np.array_split(found[k], (len(found[k])+6)//7):
                            c = p[k]+n[k]*d[band].mean()
                            r = float(np.clip((len(band)*CELL-.3)/2, .5, 1.6))
                            spot = sh.Point(c)
                            if np.hypot(*c) < 150 or not edge.contains(spot) or site.contains(spot):
                                continue
                            if models.query(spot, predicate='dwithin', distance=10).size:
                                continue
                            near = trees[crowns.query_ball_point(c, 12)]
                            if np.any(np.linalg.norm(near[:, :2]-c, axis=1) < .8*near[:, 3]+.3):
                                continue
                            if solid.query(spot.buffer(r*.8), predicate='intersects').size:
                                continue
                            if lines.query(spot, predicate='dwithin', distance=r+.6).size:
                                continue
                            if walls.query(spot, predicate='dwithin', distance=.45*r+.25).size:
                                continue
                            if any(np.hypot(*(c-o)) < 1.6 for o in placed):
                                continue
                            placed.append(c)
                            names[road['name']] += 1
                            rows.append(np.round([*c, np.quantile(top[k, band], .8), r, *u[k]], 3).tolist())
                i = j+1
    for ends in DENSE:
        line = sh.LineString(ends)
        for k in np.arange(.8, line.length, 1.7):
            c = sh.get_coordinates(line.interpolate(k))[0]
            u = np.subtract(*ends[::-1])/line.length
            n = np.array([-u[1], u[0]])
            top = rise(np.array([c+n*b+u*a for a in (-.8, 0, .8) for b in np.arange(-2, 2.1, .5)]))
            tall = np.quantile(top, .7)
            if tall > LOW and not solid.query(sh.Point(c).buffer(.9), predicate='intersects').size:
                rows.append(np.round([*c, min(tall, 4.2), 1.25, *u], 3).tolist())
                names['dense'] += 1
    return rows, names


if __name__ == '__main__':
    rows, names = find()
    z = np.array(rows)
    print(len(rows), 'roadside plants, height quantiles', np.quantile(z[:, 2], [.1, .5, .9]), 'radius', np.quantile(z[:, 3], [.1, .5, .9]))
    print(names.most_common(40))
    Path('roadside.json').write_text(json.dumps(rows, separators=(',', ':'))+'\n')
