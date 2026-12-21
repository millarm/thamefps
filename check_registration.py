"""Compare the two roof registrations at identical OSTN15 pixel centres."""
import json
from pathlib import Path

import numpy as np
import rasterio
import shapely as sh

import roofs
from national_grid import registration


def compare():
    town = json.loads(Path('town.json').read_text())
    homes = json.loads(Path('homes.json').read_text())
    meshes = json.loads(Path('roofs.json').read_text())
    roofs.lon, roofs.lat = town['origin']
    with rasterio.open('build/ground.tif') as ground, rasterio.open('build/surface.tif') as top:
        assert top.transform == ground.transform and top.crs.to_epsg() == 27700
        roofs.grid = top.transform
        roofs.surface = top.read(1) - ground.read(1)
    old, new = registration(legacy=True), registration()
    scores = []
    for b in town['buildings']:
        if b['id'] in roofs.CUSTOM:
            continue
        key = str(b['id'])
        poly = sh.Polygon(b['points'])
        data = roofs.samples(poly, new)
        if data is None:
            continue
        pts, z, train = data
        if (~train).sum() < 3:
            continue
        # Both fits withhold the same staggered raster indices even where
        # the projected outlines no longer enclose the same set of cells.
        previous = roofs.samples(poly, old)
        baseline = roofs.fit(poly, b, previous)
        home = homes.get(key)
        if home and home['splits']:
            baseline = roofs.street_gable(np.array(home['a']), np.array(home['b']), previous, baseline)
        errors = np.column_stack([abs(roofs.mesh_height(pts[~train], m) - z[~train])
                                  for m in (roofs.mesh(poly, baseline), meshes[key])])
        assert np.isfinite(errors).all(), key
        scores.append((key, errors))
    errors = np.concatenate([e for _, e in scores])
    delta = sorted((float(e[:,1].mean() - e[:,0].mean()), key) for key, e in scores)
    print(len(scores), 'roofs,', len(errors), 'pixels, mean', errors.mean(axis=0),
          'median', np.median(errors, axis=0), 'p90', np.percentile(errors, 90, axis=0))
    print(sum(d < -1e-6 for d,_ in delta), 'improved,', sum(d > 1e-6 for d,_ in delta),
          'worse. Largest increases in metres', delta[-5:])
    assert len(scores) >= 1150 and len(errors) >= 39000
    assert np.all(np.diff(np.percentile(errors, [50,90], axis=0), axis=1) < 0)
    assert errors[:,1].mean() < errors[:,0].mean() and delta[-1][0] < 1


if __name__ == '__main__':
    compare()
