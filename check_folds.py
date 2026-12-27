"""Reconstruct pitched folds from the fitted planes and audit the native cap paths."""
from collections import defaultdict
import json
from pathlib import Path

import numpy as np
import rasterio
import shapely as sh

from annexes import divide
from check_windows import read
from national_grid import registration
import roofs


def paths(poly, model):
    # Recover the selected candidate using only corner elevations. No
    # triangle indices or adjacency from the renderer enter this calculation.
    verts = np.array(model['vertices'])
    peak = verts[:, 2].max()
    choices = [parts for kind, parts, _ in roofs.candidates(poly) if kind == model['kind']]

    def error(parts):
        return np.max(abs(roofs.shape(verts[:, :2], parts)*peak - verts[:, 2]))

    best = min(choices, key=error)
    assert error(best) < .001
    if model['kind'] == 'hip':
        # Intersect each long pitch with each end pitch at base and peak.
        for f in best[0][:2]:
            for g in best[0][2:]:
                ends = np.linalg.solve([f[:2], g[:2]], [[-f[2], 1-f[2]], [-g[2], 1-g[2]]]).T
                plan = sh.LineString(ends)
                yield plan.intersection(poly), np.hypot(plan.length, peak)/plan.length
    else:
        # The meeting line runs through the bounding rectangle's centre.
        plane = best[0][0]
        u = plane[:2]/np.linalg.norm(plane[:2])
        centre = np.array(poly.minimum_rotated_rectangle.centroid.coords[0])
        d = np.array([u[1], -u[0]])*100
        yield sh.LineString([centre-d, centre+d]).intersection(poly), 1


def check():
    homes = json.loads(Path('homes.json').read_text())
    models = json.loads(Path('roofs.json').read_text())
    town = json.loads(Path('town.json').read_text())
    survey = json.loads(Path('survey.json').read_text())
    divide(town, survey, homes, models)
    # Joined roofs have their own test in the game.
    joined = json.loads(Path('wings.json').read_text())
    models.update(joined)
    assert len(joined) == 76
    roofs.lon, roofs.lat = town['origin']
    with rasterio.open('build/ground.tif') as ground, rasterio.open('build/surface.tif') as top:
        assert top.transform == ground.transform and top.crs.to_epsg() == 27700
        roofs.grid = top.transform
        roofs.surface = top.read(1)-ground.read(1)
    runs = defaultdict(list)
    for row in np.loadtxt('build/roof-folds.csv', delimiter=',', skiprows=1):
        runs[str(int(row[0]))].append(row[1:].reshape(2, 3))
    for kind, count in [('hip', 233), ('double', 33)]:
        samples = []
        total = measured = 0
        for source, tx in [(town, registration()), (survey, registration(legacy=True))]:
            for building in source['buildings']:
                key = str(building['id'])
                # The street files draw some of these homes and their roofs themselves.
                if key not in homes or models[key]['kind'] != kind or key not in runs:
                    continue
                poly = sh.Polygon(building['points'])
                found = roofs.samples(poly, tx)
                if found is None:
                    print('Too small to sample', key, kind)
                    samples.append(np.zeros(0))
                else:
                    points, z, train = found
                    samples.append(abs(roofs.mesh_height(points[~train], models[key])-z[~train]))
                expected = list(paths(poly, models[key]))
                plan = sh.union_all([part for part, factor in expected])
                length = sum(part.length*factor for part, factor in expected)
                actual = runs.pop(key)
                drawn = sum(np.linalg.norm(b-a) for a, b in actual)
                assert abs(drawn-length) < .05, (key, drawn, length)
                for section in actual:
                    assert sh.LineString(section[:, :2]).difference(plan.buffer(.002)).is_empty, key
                total += length
                measured += drawn
        assert len(samples) == count, (kind, len(samples))
        e = np.concatenate(samples)
        assert np.isfinite(e).all()
        print(kind, count, 'roofs,', len(e), 'reserved cells, median / mean / p90 errors (m)',
              np.round([np.median(e), e.mean(), np.percentile(e, 90)], 3))
        if total:
            print(f'Plane intersections {total:.3f} m, cap or valley paths {measured:.3f} m')
            # Each roof is held to 5 cm above. Rounding adds up over the count.
            assert abs(total-measured) < .05+.001*count
    assert not runs


def views():
    image = read('build/double-goffe.png')
    # The old false gutter crossed the brickwork on both sides of the valley.
    for left, right in [(302, 492), (714, 940)]:
        x = np.arange(left, right)
        y = np.rint(424-.107*x).astype(int)
        r, g, b = image[:, y, x]
        fraction = np.mean((r-g > 18) & (r-b > 24))
        print('Exposed brick below the verge', round(fraction, 3))
        assert fraction > .9
    # The near hip above Broadwaters Avenue projects against open sky.
    image = read('build/hip-pair.png')
    x = np.arange(651, 709)
    y = np.rint(293+.52*(x-637)).astype(int)
    r, g, b = image[:, y, x]
    print('Warm cap pixels at the roof silhouette', np.sum(r > b))
    assert np.mean(r > b) > .7


if __name__ == '__main__':
    check()
    views()
