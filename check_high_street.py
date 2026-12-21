"""Check roof profiles against the 2022 survey and inspect the rendered grocery bracket."""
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

def check(file, names, along, depth, peak_tolerance):
    profiles = np.loadtxt(file, delimiter=',', skiprows=1)
    assert set(profiles[:, 0]) == set(range(len(names)))
    total = []
    for k, name in enumerate(names):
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
        assert len(diff) > 30 and abs(peak-z.max()) < peak_tolerance[k]
        assert np.median(diff) < 0.55 and np.minimum(1, diff).mean() < 0.55
        total.extend(diff)
    print(f'{len(total)} cells, median absolute error {np.median(total):.3f} m, '
          f'90th percentile {np.percentile(total, 90):.3f} m')

check('build/shop-roofs.csv', ['supermarket left', 'supermarket right', 'oriels', 'grocer', 'chemist'],
      along, depth, [0.18]*5)

# The plot line at Boots turns about three degrees. These four roof spans
# use positive depth into the plot and positive frontage offsets towards
# the road. Compare peaks with the median over whole-metre strips. Steep
# pitches at Nos. 7 and 9 lose up to half a metre in the crest strip.
along -= (5.55+7.8+9.5)*np.sqrt(2)
depth += 1.74
s = (along-depth*0.055)/np.hypot(1, 0.055)
d = (depth+along*0.055)/np.hypot(1, 0.055)
check('build/parade-roofs.csv', ['No. 6', 'No. 7', 'No. 8', 'No. 9'], s, d, [0.22, 0.50, 0.18, 0.45])

# North-east side opposite Town Hall. The three front edges agree to
# within 1 cm on this common 25.25 m baseline. Reproject the DSM window
# into metres along and behind it, independent of the Swift roof mesh.
scale = np.hypot(19.81, 15.65)
s = ((u-3.72)*19.81 + (v+21.53)*15.65) / scale
d = ((u-3.72)*15.65 - (v+21.53)*19.81) / scale
check('build/east-roofs.csv', ['No. 107', 'No. 108', 'No. 109'], s, d, [0.25, 0.15, 0.15])

# The two neighbouring roofs change across their width. Sample the contact
# surfaces in two dimensions, excluding mixed cells at irregular party walls.
from scipy.spatial import cKDTree
from shapely import contains_xy
from shapely.geometry import Polygon

plans = {b["id"]: b["points"] for b in json.loads(Path("town.json").read_text())["buildings"]}
surfaces = np.loadtxt("build/bazaar-roofs.csv", delimiter=",", skiprows=1)
corners = np.array([[23.53, -5.88], [32.21, 0.97], [35.39, 3.48]])
for i, name in enumerate(["110–111", "112"]):
    a, b = corners[i:i+2]
    dx, dy = (b-a)/np.linalg.norm(b-a)
    along = (u-a[0])*dx + (v-a[1])*dy
    depth = (u-a[0])*dy - (v-a[1])*dx
    mask = (along>0.42) & (along<np.linalg.norm(b-a)-0.42) & (depth>0.18) & (depth<5.96)
    mask &= contains_xy(Polygon(plans[1038739039+i]).buffer(-0.4), u, v)
    mesh = surfaces[surfaces[:, 0]==i]
    distance, nearest = cKDTree(mesh[:, 1:3]).query(np.c_[along[mask], depth[mask]])
    error = np.abs(mesh[nearest, 3]-h[mask])
    print(f"No. {name}  {len(error)} cells, median error {np.median(error):.3f} m, "
          f"90th percentile {np.percentile(error,90):.3f} m, maximum {error.max():.3f} m")
    assert len(error) >= [45, 14][i] and distance.max() < 0.072
    assert np.median(error) < 0.5 and np.percentile(error,90) < 1.0

# Compare the two pavement views of the grocery bracket. Mirror the west
# view and find the straight cantilever before measuring the silhouette.
# The crests must retain openings, even when their outlines stay intact.
from PIL import Image
from scipy.ndimage import label

for side in ('east', 'west'):
    with Image.open(f'build/forge-{side}.png') as image:
        ink = np.asarray(image.convert('RGB')).max(axis=2) < 74
    if side == 'west':
        ink = ink[:, ::-1]
    rail = 460 + ink[460:560, 600:944].sum(axis=1).argmax()
    assert ink[rail, 600:944].mean() > 0.96
    motif = ink[rail-165:rail+65]
    # The inboard crest is higher because it grows from the brace.
    heights = []
    for left, right in [(596, 730), (750, 895)]:
        crest = motif[:180, left:right]
        heights.append(int(165 - np.nonzero(crest)[0].min()))
        blobs, _ = label(~crest)
        edges = np.unique(np.r_[blobs[0], blobs[-1], blobs[:, 0], blobs[:, -1]])
        sizes = np.bincount(blobs.ravel())
        sizes[edges] = sizes[0] = 0
        assert np.count_nonzero(sizes >= 40) >= 2, (side, left, sizes)
    pendant = np.nonzero(motif[:, 880:924])[0].max() - 165
    tip = np.nonzero(motif[:, 930:])[1].max() + 930
    print(f'Bracket {side} above rail {heights}, below {pendant}, tip x {tip}')
    assert 136 <= heights[0] <= 170 and 77 <= heights[1] <= 105
    assert 30 <= pendant <= 54 and 951 <= tip <= 989
