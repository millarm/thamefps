"""Houses that no map outline covers, found in the EA surface.

On some estates the map outlines the garages between two houses and leaves out
the houses. lost_houses.json lists the middle of each one, in metres east and
south of the Town Hall. Each was found by searching the lidar for raised,
smooth, house-sized patches away from every building in the game. A rectangle
is fitted to the raised cells. It is kept only if it is wide enough for a
house and a pitched roof fits the lidar there. A lower outline that laps over
the house is trimmed.

Houses in a joined row make one patch. Their entries add a rough length, width
and angle in radians. The angle is kept, and the position and size are fitted.
Such a house may be a little narrower, because its neighbours' outlines lap
over it.

An entry with an "id" corrects an outline in survey.json, or an OpenStreetMap one in town.json. "front" moves the
front wall of a row whose outline covers only the back of the houses. "rect" is
for an outline that straddles two houses of a stepped row, and gives the rough
rectangle of the one it should follow. "parts" divides an outline that joins a
house to a garage, or two houses. Its "frame" is a corner and an angle, and
each part is a box in that frame, read from the raised cells. The first keeps
the id. The others give their own, from 9640000500,
and are garages or wings in the same brick unless they are marked "home". A
"wing" is a second box joined to a part, for an L shaped house. The three rows
in the 96 series are newer than the lidar. Their gaps come from street views and
their positions are estimates.

An entry with "at" moves a mapped outline that positions.py had to leave, to
where the same comparison with the lidar puts it. "at" is its first corner.

An entry with "drop" leaves out a small outline that is really the lean-to or
garage at the front of a house, which areas/ then draws.

An entry with "garage" adds a low garage or wing that no outline covers. Its
rectangle was read from the raised cells.

Run it after survey.py and positions.py and before roofs.py. It replaces its
own buildings in survey.json. The outlines and heights are measured. Doors,
windows and colours are estimates.
"""
import json
from itertools import product
from pathlib import Path

import numpy as np
import rasterio
import shapely as sh
from scipy.ndimage import binary_opening, label

import roofs as R
from national_grid import registration
from terraces import apart, coverage, fit, rect

FIRST = 9640*10**6
load = lambda f: json.loads(Path(f+'.json').read_text())


def fitted(poly, others):
    """Clear the neighbours by moving in the walls that cost the least floor."""
    ring = np.array(poly.exterior.coords)[:4]
    others = sh.union_all(others)
    for _ in range(40):
        lap = sh.Polygon(ring).intersection(others).area
        if lap < .02:
            return sh.Polygon(ring)
        best = None
        for i in range(4):
            j = (i+1) % 4
            side = ring[j]-ring[i]
            inward = np.array([-side[1], side[0]])/np.linalg.norm(side)
            inward *= np.sign(inward@(ring.mean(axis=0)-ring[i]))
            new = ring.copy()
            new[[i, j]] += inward*.12
            gain = (lap-sh.Polygon(new).intersection(others).area)/np.linalg.norm(side)
            if best is None or gain > best[0]:
                best = gain, new
        ring = best[1]
    return None


def raised(c, grid):
    """Height of each square metre around a point."""
    p, z, _ = R.samples(sh.Point(c).buffer(15), grid)
    xx, yy = np.meshgrid(np.arange(c[0]-13, c[0]+13.5), np.arange(c[1]-13, c[1]+13.5))
    height = np.zeros(xx.shape)
    for i in np.ndindex(xx.shape):
        k = np.hypot(p[:, 0]-xx[i], p[:, 1]-yy[i]) < .8
        height[i] = np.median(z[k]) if k.any() else 0
    return xx, yy, height


def settle(rough, grid):
    """Fit the position and size of a rough rectangle, within a metre."""
    x, y, l, w, turn = map(float, rough)
    xx, yy, height = raised((x, y), grid)
    xy = np.c_[xx.ravel(), yy.ravel()]
    # Only its own cells count. The rest of a joined row is raised too.
    own = sh.contains_xy(sh.Polygon(rect((x, y, l+1.6, w+1.6, turn))), *xy.T)
    up = (height.ravel() > 4.4) & own
    best = 0, None
    for dx, dy, dl, dw in product((-1, -.5, 0, .5, 1), (-1, -.5, 0, .5, 1), (-1, -.5, 0, .5, 1), (-1, -.5, 0, .5, 1)):
        q = np.array([x+dx, y+dy, l+dl, w+dw, turn])
        c = coverage(q, xy)
        score = (c*up).sum()/(c+up-c*up).sum()
        # Prefer the rectangle given when others are no better.
        score -= .002*(abs(dx)+abs(dy)+abs(dl)+abs(dw))
        if score > best[0]:
            best = score, q
    return best[1], best[0]


def corners(poly):
    ring = np.array(poly.exterior.coords)[:-1]
    return (ring[::-1] if poly.exterior.is_ccw else ring).round(2).tolist()


def main():
    town, survey, models = map(load, ('town', 'survey', 'roofs'))
    R.lon, R.lat = town['origin']
    with rasterio.open('build/ground.tif') as g, rasterio.open('build/surface.tif') as top:
        R.grid, R.surface = top.transform, top.read(1)-g.read(1)
    grid = registration(legacy=True)
    # OpenStreetMap outlines line up with the lidar through OSTN15 instead.
    true_grid = registration()
    survey['buildings'] = [b for b in survey['buildings'] if not FIRST <= b['id'] < FIRST+1000]
    for key in list(survey['roofs']):
        if FIRST <= int(key) < FIRST+1000:
            del survey['roofs'][key]
    mapped = {b['id'] for b in town['buildings']}
    buildings = town['buildings']+survey['buildings']
    shapes = {b['id']: sh.Polygon(b['points']).buffer(0) for b in buildings}
    remapped = False
    for row in load('lost_houses'):
        if isinstance(row, dict) and 'garage' in row:
            assert FIRST+500 <= row['id'] < FIRST+1000 and row['id'] not in shapes
            ring = sh.Polygon(rect(row['garage'])).difference(sh.union_all([p for p in shapes.values() if p.distance(sh.Point(row['garage'][:2])) < 15]).buffer(.03))
            shapes[row['id']] = ring = max(sh.get_parts(ring), key=lambda q: q.area).simplify(.1)
            survey['buildings'].append(dict(id=row['id'], name='', height=row['height'], low=True, host=row['host'], points=corners(ring)))
            survey['roofs'][str(row['id'])] = [row['height']]*2
            print(row['id'], 'garage added', round(ring.area), 'm2')
        elif isinstance(row, dict) and 'drop' in row:
            if row['drop'] not in shapes:
                continue  # an earlier run left it out
            for layer in (town, survey):
                layer['buildings'][:] = [b for b in layer['buildings'] if b['id'] != row['drop']]
            remapped |= row['drop'] in mapped
            survey['roofs'].pop(str(row['drop']), None)
            del shapes[row['drop']]
            print(row['drop'], 'left out,', row.get('why', 'part of a house'))
        elif isinstance(row, dict):
            b = next(b for b in buildings if b['id'] == row['id'])
            if 'rect' in row:
                b['points'] = corners(sh.Polygon(rect(settle(row['rect'], true_grid if row['id'] in mapped else grid)[0])))
            if 'at' in row:
                # The whole outline slides until its first corner is there.
                b['points'] = (np.array(b['points'])+row['at']-b['points'][0]).round(2).tolist()
            if 'parts' in row:
                x, y, turn = row['frame']
                turned = np.array([[np.cos(turn), np.sin(turn)], [-np.sin(turn), np.cos(turn)]])
                for n, part in enumerate(row['parts']):
                    lo, hi, near, far = part['box']
                    ring = np.array([(lo, near), (hi, near), (hi, far), (lo, far)])@turned+(x, y)
                    ring = sh.Polygon(ring)
                    if 'wing' in part:
                        lo, hi, near, far = part['wing']
                        ring = ring.union(sh.Polygon(np.array([(lo, near), (hi, near), (hi, far), (lo, far)])@turned+(x, y)).buffer(.01, join_style='mitre')).simplify(.05)
                    one = b
                    if n:
                        assert FIRST+500 <= part['id'] < FIRST+1000 and part['id'] not in shapes
                        one = dict(id=part['id'], name='', height=part['height'])
                        if not part.get('home'):
                            one.update(low=True, host=row['id'])
                        survey['buildings'].append(one)
                        survey['roofs'][str(one['id'])] = [part['height']]*2
                    one['points'] = corners(ring)
                    shapes[one['id']] = ring
            for p in row.get('front', []):
                i = int(np.argmin([np.hypot(*np.subtract(q, p)) for q in b['points']]))
                assert np.hypot(*np.subtract(b['points'][i], p)) < 4
                b['points'][i] = p
            shapes[row['id']] = sh.Polygon(b['points'])
            remapped |= row['id'] in mapped
            assert shapes[row['id']].is_valid
            print(row['id'], 'outline corrected, now', round(shapes[row['id']].area), 'm2')
    if remapped:
        Path('town.json').write_text(json.dumps(town, separators=(',', ':'), ensure_ascii=True))
    ways = [sh.LineString(r['points']).buffer(r['width']/2+(.1 if r['width'] >= 3.5 else .3)) for r in town['roads']]
    made = []
    for n, centre in enumerate(load('lost_houses')):
        if isinstance(centre, dict):
            continue
        c = np.array(centre[:2], float)
        rough = len(centre) > 2
        near = {k: p for k, p in shapes.items() if p.distance(sh.Point(c)) < 20}
        # Only OS outlines are trimmed, and only those with a low roof.
        low = {k for k in near if k not in mapped and models.get(str(k), {}).get('base', 9) < 3.6}
        solid = sh.union_all([p for k, p in near.items() if k not in low])
        if rough:
            got, score = settle(centre, grid)
        else:
            xx, yy, height = raised(c, grid)
            up = (height > 4.4) & ~sh.contains_xy(solid.buffer(.4), xx, yy)
            tag, _ = label(binary_opening(up, np.ones((3, 3))))
            inside = tag[np.hypot(xx-c[0], yy-c[1]) < 3]
            inside = inside[inside > 0]
            assert len(inside), centre
            mask = tag == np.bincount(inside).argmax()
            got, score = fit(np.c_[xx[mask], yy[mask]], np.c_[xx.ravel(), yy.ravel()], mask.ravel().astype(float))
        poly = sh.Polygon(rect(got))
        poly = (fitted if rough else apart)(poly, [q for k, q in near.items() if k not in low]+[w for w in ways if w.intersects(poly)]+made)
        if poly is None or poly.buffer(-1.95 if rough else -2.4).is_empty:
            print(centre, 'left out, too narrow once clear of its neighbours', got.round(1).tolist())
            continue
        model = R.fit(poly, dict(id=-1, height=6), R.samples(poly, grid))
        s = R.samples(poly, grid)
        if s is None:
            print(centre, 'left out, too few survey cells')
            continue
        error = float(np.nanmean(np.minimum(abs(R.mesh_height(s[0], R.mesh(poly, model))-s[1]), 3)))
        size = got[2:4].round(1).tolist()
        print(FIRST+n, centre, 'fill', round(score, 2), 'size', size, model[0], round(model[2], 2), round(model[3], 2), 'error', round(error, 2))
        if not 4.2 < model[2] < 6.6 or error > .45:
            print('   left out, not clearly a house')
            continue
        for k in low:
            cut = shapes[k].difference(poly.buffer(.05, join_style='mitre'))
            if shapes[k].area-cut.area < .5:
                continue
            cut = max(sh.get_parts(cut), key=lambda q: q.area).simplify(.1)
            print('   trimmed', k, round(shapes[k].area), '->', round(cut.area))
            assert cut.area > 14
            shapes[k] = cut
            b = next(b for b in survey['buildings'] if b['id'] == k)
            b['host'] = FIRST+n  # shares its brick
            ring = np.array(cut.exterior.coords)[:-1]
            if sh.LinearRing(ring).is_ccw != sh.LinearRing(b['points']).is_ccw:
                ring = ring[::-1]
            b['points'] = ring.round(2).tolist()
        made.append(poly)
        survey['buildings'].append(dict(id=FIRST+n, name='', height=round(model[2], 2), points=corners(poly)))
        survey['roofs'][str(FIRST+n)] = [round(model[2], 2), round(model[2]+model[3], 2)]
    print(len(made), 'houses added')
    Path('survey.json').write_text(json.dumps(survey, separators=(',', ':')))


if __name__ == '__main__':
    main()
