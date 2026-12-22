"""Measure sheds, plots and crops on the allotments south of the Phoenix Trail.

Uses the mapped outline (OSM way 40409842) and the 1 m Environment Agency
surface and terrain grids. Writes allotments.json. Lengths are metres in a
frame along the northern edge: x runs east-south-east, d runs south-south-west.
"""
import json
import sys
import warnings
from pathlib import Path
import numpy as np
import rasterio
from pyproj import Transformer
from scipy.ndimage import label, uniform_filter, uniform_filter1d, map_coordinates
import shapely as sh

OUTLINE = [(-43.65, 636.47), (-31.57, 619.99), (189.1, 666.59), (121.38, 787.21), (88.68, 774.59),
           (-16.28, 734.05), (-32.9, 784.82), (-81.51, 765.22), (-53.32, 718.22), (-83.35, 705.97), (-80.42, 693.56)]
town = json.loads(Path('town.json').read_text())
lon, lat = town['origin']
grid = Transformer.from_crs(4326, 27700, always_xy=True)
rasters = {k: rasterio.open(f'build/{k}.tif') for k in ('ground', 'surface', 'first')}
data = {k: r.read(1).astype(float) for k, r in rasters.items()}
plot, playable = sh.Polygon(OUTLINE), sh.Polygon(town['boundary'])
O = np.array(OUTLINE[1])
u = np.array(OUTLINE[2]) - O
u /= np.hypot(*u)
w = np.array([-u[1], u[0]])
step = 0.5
xs, ds = np.arange(-60, 226, step) + step / 2, np.arange(-4, 172, step) + step / 2
X, D = np.meshgrid(xs, ds)
Q = O + X[..., None] * u + D[..., None] * w

def sample(name, order=0):
    e, n = grid.transform(lon + Q[..., 0] / 69060, lat - Q[..., 1] / 111260)
    c, r = ~rasters[name].transform * (e, n)
    return map_coordinates(data[name], [r - 0.5, c - 0.5], order=order, mode='nearest')

ground, surface, first = (sample(k) for k in ('ground', 'surface', 'first'))
high, canopy = surface - ground, first - surface
inner = sh.contains_xy(plot.buffer(-2.5), Q[..., 0], Q[..., 1])
near = inner & sh.contains_xy(playable.buffer(70), Q[..., 0], Q[..., 1])

# Compact, solid returns between 1.4 and 2.6 m stand for sheds.
marks, count = label((high > 1.05) & near, np.ones((3, 3)))
sheds, canes = [], []
tracks_early = sh.unary_union([sh.LineString(p['points']).buffer(p['width'] / 2) for p in town['roads'] if len(p['points']) > 1])
for i in range(1, count + 1):
    k = marks == i
    cells, top = k.sum() * step * step, np.percentile(high[k], 90)
    a, b = np.ptp(X[k]) + step, np.ptp(D[k]) + step
    x, d = X[k].mean(), D[k].mean()
    if not 1.15 < top < 2.7 or np.median(canopy[k]) > 0.45 or max(a, b) > 5.5 or cells / (a * b) < 0.4:
        continue
    if (d > 97 and x < 48) or sh.contains_xy(tracks_early, *(O + x * u + d * w)):
        continue
    if cells >= 2.6 and top > 1.4:
        # A 1 m grid widens small objects by about half a cell.
        sheds.append([round(float(q), 2) for q in (x, d, np.clip(a - 0.6, 1.3, 3.6), np.clip(b - 0.6, 1.3, 3.6), top)])
    elif cells <= 1.6:
        canes.append([round(float(q), 2) for q in (x, d, min(top, 2.2))])

# Paths between plots are slightly lower than the dug ground beside them.
relief = sample('ground', 1)
relief -= uniform_filter(relief, int(9 / step))
relief[~inner] = np.nan
# The mapped tracks across the site, with a grass margin.
tracks = sh.unary_union([sh.LineString(p['points']).buffer(p['width'] / 2 + 0.4) for p in town['roads']
                         if len(p['points']) > 1 and sh.LineString(p['points']).distance(plot) < 1])
local = lambda p: [round(float(np.dot(np.array(p) - O, a)), 2) for a in (u, w)]

def cuts(profile, spacing):
    p = np.nan_to_num(uniform_filter1d(np.nan_to_num(profile), 3))
    order, keep, gap = np.argsort(p), [], int(spacing / step)
    for i in order:
        if p[i] < 0 and all(abs(i - j) >= gap for j in keep):
            keep.append(int(i))
    return sorted(keep)

warnings.simplefilter('ignore', RuntimeWarning)
rows = cuts(np.nanmean(relief, 1), 8)
beds = []
for r0, r1 in zip(rows, rows[1:]):
    if (r1 - r0) * step > 26:
        continue
    cols = cuts(np.nanmean(relief[r0:r1], 0), 7)
    for c0, c1 in zip(cols, cols[1:]):
        x0, x1, d0, d1 = xs[c0] + 0.45, xs[c1] - 0.45, ds[r0] + 0.55, ds[r1] - 0.55
        if x1 - x0 > 22:
            continue
        corners = [O + x * u + d * w for x, d in ((x0, d0), (x1, d0), (x1, d1), (x0, d1))]
        shape = sh.Polygon(corners)
        # The south-western corner is scrub, without plot edges in the terrain.
        if not plot.buffer(-2).contains(shape) or shape.distance(playable) > 70 or (d1 > 98 and x0 < 48):
            continue
        parts = shape.difference(tracks)
        for part in getattr(parts, 'geoms', [parts]):
            hull = part.convex_hull
            if hull.area > 14 and hull.intersection(tracks).area < 0.02 * hull.area:
                hull = sh.simplify(hull, 0.05).normalize()
                beds.append([local(p) for p in hull.exterior.coords[:-1]])
dug = sh.unary_union([sh.Polygon(b) for b in beds])

# One plant group per survey cell, at the measured height.
crops = []
for x in np.arange(-59.5, 225):
    for d in np.arange(-3.5, 171):
        i, j = int((d - ds[0]) / step), int((x - xs[0]) / step)
        h = high[i, j]
        if near[i, j] and 0.22 < h < 1.05 and canopy[i, j] < 0.4 and sh.contains_xy(dug, x, d) \
                and not any(abs(x - s[0]) < s[2] / 2 + 0.6 and abs(d - s[1]) < s[3] / 2 + 0.6 for s in sheds):
            crops.append([float(x), float(d), round(float(h), 2)])
# Boundary hedges, one bush every 2 m where the survey rises above 1.1 m.
hedge, edge = [], plot.exterior
for t in np.arange(0, edge.length, 2.0):
    p, q = np.array(edge.interpolate(t).coords[0]), np.array(edge.interpolate(min(t + 0.5, edge.length)).coords[0])
    if np.hypot(*(q - p)) < 0.1 or not playable.buffer(70).contains(sh.Point(p)) or tracks.contains(sh.Point(p)):
        continue
    x, d = local(p)
    k = (np.abs(X - x) < 2) & (np.abs(D - d) < 2)
    tall = high[k] > 1.1
    if tall.mean() < 0.16:
        continue
    c = O + X[k][tall].mean() * u + D[k][tall].mean() * w
    a = (q - p) / np.hypot(*(q - p))
    hedge.append([round(float(v), 3) for v in (*c, min(4.5, np.percentile(high[k][tall], 70)), 1.15, *a)])
Path('allotments.json').write_text(json.dumps({'hedge': hedge, 'sheds': sheds, 'canes': canes, 'beds': beds, 'crops': crops}, separators=(',', ':')))
print(f'{len(hedge)} hedge bushes, {len(sheds)} sheds, {len(canes)} cane frames, {len(beds)} plots, {len(crops)} plant groups')
if '--image' in sys.argv:
    from PIL import Image, ImageDraw
    s = 5
    im = Image.fromarray(np.uint8(np.clip(np.nan_to_num(relief) / .2 * 127 + 128, 0, 255))).resize((int(286 * s), int(176 * s))).convert('RGB')
    q = ImageDraw.Draw(im)
    px = lambda x, d: ((x + 60) * s, (d + 4) * s)
    for b in beds: q.polygon([px(*p) for p in b], outline=(90, 200, 90))
    for x, d, h in crops: q.point(px(x, d), (250, 220, 60))
    for x, d, a, b, h in sheds: q.rectangle([*px(x - a / 2, d - b / 2), *px(x + a / 2, d + b / 2)], fill=(230, 60, 50))
    for x, d, h in canes: q.ellipse([*px(x - .5, d - .5), *px(x + .5, d + .5)], fill=(60, 160, 250))
    im.save('build/allotments.png')
