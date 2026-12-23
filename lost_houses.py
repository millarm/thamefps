"""Houses that no map outline covers, found in the EA surface.

On some estates the map outlines the garages between two houses and leaves out
the houses. lost_houses.json lists the middle of each one, in metres east and
south of the Town Hall. Each was found by searching the lidar for raised,
smooth, house-sized patches away from every building in the game. A rectangle
is fitted to the raised cells. It is kept only if it is wide enough for a
house and a pitched roof fits the lidar there. A lower outline that laps over
the house is trimmed.

Run it after survey.py and positions.py and before roofs.py. It replaces its
own buildings in survey.json. The outlines and heights are measured. Doors,
windows and colours are estimates.
"""
import json
from pathlib import Path

import numpy as np
import rasterio
import shapely as sh
from scipy.ndimage import binary_opening, label

import roofs as R
from national_grid import registration
from terraces import apart, fit, rect

FIRST = 9640*10**6
load = lambda f: json.loads(Path(f+'.json').read_text())


def main():
    town, survey, models = map(load, ('town', 'survey', 'roofs'))
    R.lon, R.lat = town['origin']
    with rasterio.open('build/ground.tif') as g, rasterio.open('build/surface.tif') as top:
        R.grid, R.surface = top.transform, top.read(1)-g.read(1)
    grid = registration(legacy=True)
    survey['buildings'] = [b for b in survey['buildings'] if not FIRST <= b['id'] < FIRST+1000]
    for key in list(survey['roofs']):
        if FIRST <= int(key) < FIRST+1000:
            del survey['roofs'][key]
    mapped = {b['id'] for b in town['buildings']}
    buildings = town['buildings']+survey['buildings']
    shapes = {b['id']: sh.Polygon(b['points']).buffer(0) for b in buildings}
    ways = [sh.LineString(r['points']).buffer(r['width']/2+.1 if r['width'] >= 3.5 else r['width']/2+.3) for r in town['roads']]
    made = []
    for n, centre in enumerate(load('lost_houses')):
        c = np.array(centre, float)
        near = {k: p for k, p in shapes.items() if p.distance(sh.Point(c)) < 20}
        # Only OS outlines are trimmed, and only those with a low roof.
        low = {k for k in near if k not in mapped and models.get(str(k), {}).get('base', 9) < 3.6}
        solid = sh.union_all([p for k, p in near.items() if k not in low])
        p, z, _ = R.samples(sh.Point(c).buffer(15), grid)
        xx, yy = np.meshgrid(np.arange(c[0]-13, c[0]+13.5), np.arange(c[1]-13, c[1]+13.5))
        height = np.zeros(xx.shape)
        for i in np.ndindex(xx.shape):
            k = np.hypot(p[:, 0]-xx[i], p[:, 1]-yy[i]) < .8
            height[i] = np.median(z[k]) if k.any() else 0
        up = (height > 4.4) & ~sh.contains_xy(solid.buffer(.4), xx, yy)
        tag, _ = label(binary_opening(up, np.ones((3, 3))))
        inside = tag[np.hypot(xx-c[0], yy-c[1]) < 3]
        inside = inside[inside > 0]
        assert len(inside), centre
        mask = tag == np.bincount(inside).argmax()
        got, score = fit(np.c_[xx[mask], yy[mask]], np.c_[xx.ravel(), yy.ravel()], mask.ravel().astype(float))
        poly = sh.Polygon(rect(got))
        poly = apart(poly, [q for k, q in near.items() if k not in low]+[w for w in ways if w.intersects(poly)]+made)
        if poly is None or poly.buffer(-2.4).is_empty:
            print(centre, 'left out, too narrow once clear of its neighbours', got.round(1).tolist())
            continue
        model = R.fit(poly, dict(id=-1, height=6), R.samples(poly, grid))
        s = R.samples(poly, grid)
        error = float(np.nanmean(np.minimum(abs(R.mesh_height(s[0], R.mesh(poly, model))-s[1]), 3)))
        size = got[2:4].round(1).tolist()
        print(FIRST+n, centre, 'fill', round(score, 2), 'size', size, model[0], round(model[2], 2), round(model[3], 2), 'error', round(error, 2))
        if not 4.2 < model[2] < 6.6 or error > .45:
            print('   left out, not clearly a house')
            continue
        ring = np.array(poly.exterior.coords)[:-1]
        if poly.exterior.is_ccw:
            ring = ring[::-1]
        for k in low:
            cut = shapes[k].difference(poly.buffer(.05, join_style='mitre'))
            if shapes[k].area-cut.area < .5:
                continue
            cut = max(sh.get_parts(cut), key=lambda q: q.area).simplify(.1)
            print('   trimmed', k, round(shapes[k].area), '->', round(cut.area))
            assert cut.area > 14
            shapes[k] = cut
            b = next(b for b in survey['buildings'] if b['id'] == k)
            corners = np.array(cut.exterior.coords)[:-1]
            if sh.LinearRing(corners).is_ccw != sh.LinearRing(b['points']).is_ccw:
                corners = corners[::-1]
            b['points'] = corners.round(2).tolist()
        made.append(poly)
        survey['buildings'].append(dict(id=FIRST+n, name='', height=round(model[2], 2), points=ring.round(2).tolist()))
        survey['roofs'][str(FIRST+n)] = [round(model[2], 2), round(model[2]+model[3], 2)]
    print(len(made), 'houses added')
    Path('survey.json').write_text(json.dumps(survey, separators=(',', ':')))


if __name__ == '__main__':
    main()
