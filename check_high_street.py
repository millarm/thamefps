"""Compare the five front roof ranges hit in --test --render with the 2022 survey."""
import json
from pathlib import Path

import numpy as np
from pyproj import Transformer
import rasterio
from rasterio.windows import Window

lon, lat = json.loads(Path('town.json').read_text())['origin']
with rasterio.open('build/ground.tif') as dtm, rasterio.open('build/surface.tif') as dsm:
    assert dtm.transform == dsm.transform and dtm.crs.to_epsg() == 27700
    east, north = Transformer.from_crs(4326, 27700, always_xy=True).transform(lon, lat)
    row, col = dtm.index(east, north)
    window = Window(col-80, row-80, 160, 160)
    h = dsm.read(1, window=window) - dtm.read(1, window=window)
    y, x = np.indices(h.shape)
    a, b = dtm.window_transform(window) * (x+0.5, y+0.5)
    east, north = Transformer.from_crs(27700, 4326, always_xy=True).transform(a, b)
    u, v = (east-lon)*69060, (lat-north)*111260
    along = (19.9-u-v)/np.sqrt(2)
    depth = (v-u)/np.sqrt(2)-27

profiles = np.loadtxt('build/shop-roofs.csv', delimiter=',', skiprows=1)
assert set(profiles[:, 0]) == set(range(5))
total = []
for k, name in enumerate(['supermarket left', 'supermarket right', 'oriels', 'grocer', 'chemist']):
    _, start, width, offset, d, z = profiles[profiles[:, 0] == k].T
    # Stay away from mixed pavement and party-wall pixels. Retain dormers
    # and chimney stacks in the sample and report the uncapped errors too.
    within = (along > start[0]+0.65) & (along < start[0]+width[0]-0.65)
    t = depth-offset[0]
    cells = within & (t > 0.7) & (t < d[-1]-0.25)
    assert np.all(np.diff(d) > 0) and np.all((z > 4) & (z < 13))
    diff = np.abs(h[cells]-np.interp(t[cells], d, z))
    strips = [np.median(h[within & (np.abs(t-i) < 0.5)]) for i in range(1, int(d[-1])+1)]
    peak = np.max(strips)
    print(f'{name:18s} {len(diff):3d} cells, peak {peak:.3f} m vs {z.max():.3f} m, '
          f'median error {np.median(diff):.3f} m, mean {diff.mean():.3f} m')
    assert len(diff) > 30 and abs(peak-z.max()) < 0.18
    assert np.median(diff) < 0.55 and np.minimum(1, diff).mean() < 0.55
    total.extend(diff)
print(f'{len(total)} cells, median absolute error {np.median(total):.3f} m, '
      f'90th percentile {np.percentile(total, 90):.3f} m')
