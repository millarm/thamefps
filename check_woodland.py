"""Measure canopy overlap inside independent OS OpenMap Local woodland outlines."""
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


def check():
    town = json.loads(Path('town.json').read_text())
    survey = json.loads(Path('survey.json').read_text())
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
    trees = np.array(survey['trees'])[:, :2]
    radii = np.array(survey['radii'])
    crowns = sh.buffer(sh.points(trees), radii)
    canopy = sh.union_all(crowns[sh.intersects(woodland, crowns)])
    print(f'{len(areas)} clipped woodland features, {woodland.area:.0f} m², '
          f'{canopy.intersection(woodland).area/woodland.area:.1%} under fitted crown disks')

    # OS woodland includes clearings. Test for evidence of vegetation above
    # three metres with a nearby first/last return gap before counting omissions.
    with rasterio.open('build/first.tif') as first, rasterio.open('build/surface.tif') as last, rasterio.open('build/ground.tif') as dtm:
        assert first.transform == last.transform == dtm.transform
        high = first.read(1)
        target = (high - dtm.read(1) > 3) & (uniform_filter((high - last.read(1) > 1).astype('f'), 5) > .17)
        grid = first.transform
    sh.prepare(canopy)
    missed = []
    for patch in areas:
        l, t, r, b = patch.bounds
        gy, gx = np.mgrid[np.floor(t):np.ceil(b), np.floor(l):np.ceil(r)] + 0.5
        inside = sh.contains_xy(patch, gx, gy)
        xx, yy = gx[inside], gy[inside]
        e, n = to_os.transform(lon+xx/69060, lat-yy/111260)
        u, v = ~grid * (e, n)
        hits = target[v.astype(int), u.astype(int)]
        absent = hits & ~sh.contains_xy(canopy, xx, yy)
        missed.append((int(absent.sum()), int(hits.sum()), tuple(round(x) for x in patch.bounds)))
    total = sum(row[1] for row in missed)
    missing = sum(row[0] for row in missed)
    print(f'{missing} of {total} candidate vegetation samples outside disks, recall {1-missing/total:.1%}')
    for count, samples, bounds in sorted(missed, reverse=True)[:5]:
        print(f'{count} of {samples} outside disks in local bounds {bounds}')


if __name__ == '__main__':
    check()
