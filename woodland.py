"""Fit additional woodland clusters to first-return data inside OS woodland."""
import json
from pathlib import Path

import numpy as np
from pyproj import Transformer
import rasterio
from scipy.ndimage import uniform_filter
import shapefile
import shapely as sh
from shapely.geometry import shape
from shapely.ops import transform


def outlines(town):
    lon, lat = town['origin']
    to_os = Transformer.from_crs(4326, 27700, always_xy=True)
    from_os = Transformer.from_crs(27700, 4326, always_xy=True)
    x, y = to_os.transform(lon, lat)

    def local(e, n):
        a, b = from_os.transform(e, n)
        return (np.asarray(a)-lon)*69060, (lat-np.asarray(b))*111260

    boundary = sh.Polygon(town['boundary'])
    areas = []
    with shapefile.Reader('build/os.zip/OS OpenMap Local (ESRI Shape File) SP/data/SP_Woodland.shp') as src:
        for record in src.iterShapes(bbox=(x-1650, y-1200, x+1650, y+1200)):
            patch = transform(local, shape(record.__geo_interface__)).buffer(0).intersection(boundary)
            if patch.area > 1:
                areas.append(patch)
    woodland = sh.union_all(areas)
    assert woodland.is_valid and woodland.area > 100000
    return areas, woodland, to_os


def returns():
    # OS woodland includes clearings. Test for evidence of vegetation above
    # three metres with a nearby first/last return gap before counting omissions.
    with rasterio.open('build/first.tif') as first, rasterio.open('build/surface.tif') as last, rasterio.open('build/ground.tif') as dtm:
        assert first.transform == last.transform == dtm.transform
        high = first.read(1)
        height = high - dtm.read(1)
        target = (height > 3) & (uniform_filter((high - last.read(1) > 1).astype('f'), 5) > .17)
        grid = first.transform
    return height, target, grid


def exclusions(town, survey):
    return sh.STRtree(
        [sh.Polygon(b['points']).buffer(1.5) for b in town['buildings']+survey['buildings']]
        + [sh.LineString(r['points']).buffer(r['width']/2+1.25) for r in town['roads']]
        + [sh.LineString(s).buffer(2.2) for s in town['streams']]
        + [sh.Point(a).buffer(3) for a in town['trees']])


def fit():
    from scipy.ndimage import distance_transform_edt, maximum_filter
    town = json.loads(Path('town.json').read_text())
    survey = json.loads(Path('survey.json').read_text())
    lon, lat = town['origin']
    areas, woodland, to_os = outlines(town)
    forbidden = exclusions(town, survey)
    height, target, grid = returns()
    trees = np.array(survey['trees'])[:, :2]
    crowns = sh.buffer(sh.points(trees), np.array(survey['radii']))
    canopy = sh.union_all(crowns[sh.intersects(woodland.buffer(10), crowns)])
    sh.prepare(canopy)
    added = []
    dy, dx = np.mgrid[-6:7, -6:7]
    radii = np.arange(1.65, 5.7, .25)
    disks = np.hypot(dx, dy)[None] <= radii[:, None, None]
    for patch in sorted(areas, key=lambda a: -a.area):
        l, t, r, b = patch.bounds
        gy, gx = np.mgrid[np.floor(t)-8:np.ceil(b)+8, np.floor(l)-8:np.ceil(r)+8] + .5
        inside = sh.contains_xy(patch, gx, gy)
        e, n = to_os.transform(lon+gx/69060, lat-gy/111260)
        u, v = ~grid * (e, n)
        index = v.astype(int), u.astype(int)
        hits, top = target[index], height[index]
        taken = sh.contains_xy(canopy, gx, gy)
        for x, y, _, radius in added:
            if l-7<x<r+7 and t-7<y<b+7:
                taken |= (gx-x)**2+(gy-y)**2 < radius**2
        # Find compact holes. Repeat after accepting the largest clumps
        # to expose narrower gaps without stamping a regular grid.
        for _ in range(3):
            depth = distance_transform_edt(hits & ~taken)
            peaks = np.argwhere(inside & (depth >= 1.4) & (depth == maximum_filter(depth, 3)))
            for i, j in sorted(peaks, key=lambda ij: -depth[tuple(ij)]):
                if taken[i, j]: continue
                x, y = float(gx[i,j]), float(gy[i,j])
                if forbidden.query(sh.Point(x,y), predicate='intersects').size: continue
                window = np.s_[i-6:i+7, j-6:j+7]
                known, vegetation = taken[window], hits[window]
                gain = np.where(known, -.12, np.where(vegetation, 1., -2.4))
                score = (disks * gain).sum(axis=(1,2))
                h = float(np.percentile(top[i-1:i+2,j-1:j+2], 80))
                score[radii > h*.56] = 0
                best = score.argmax()
                if score[best] < 7 or not 3.2 <= h <= 31: continue
                known |= disks[best]
                added.append([x, y, round(h,2), round(float(radii[best]),2)])
    print(len(added), 'woodland clusters')
    Path('woodland.json').write_text(json.dumps(added, separators=(',', ':'))+'\n')


if __name__ == '__main__':
    fit()
