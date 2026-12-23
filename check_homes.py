"""Audit the packaged frontages using the actual game strip sizes."""
import json
from annexes import divide
import blake
from marston import sections
import numpy as np
import shapely as sh


town = json.load(open("town.json"))
survey = json.load(open("survey.json"))
homes = json.load(open("homes.json"))
# Check the houses as the game has them, after their extensions are divided off.
divide(town, survey, homes, json.load(open("roofs.json")))
outlines = [sh.Polygon(b['points']).buffer(0) for b in town['buildings'] + survey['buildings']]
buildings = sh.STRtree(outlines)
boundary = sh.Polygon(town["boundary"]).buffer(0)
roads = [r for r in town['roads'] if r['width'] >= 3.5]
lines = [sh.LineString(r['points']) for r in roads]
streets = sh.STRtree(lines)

pedestrian = {str(k) for _, k, _ in sections()} | {str(blake.first)}
network = sh.STRtree([sh.LineString(r['points']) for r in town['roads']])
paths = drives = 0
# The paving must end at the kerb, even where a house stands at an angle.
ends = json.load(open('approaches.json'))
carriageway = sh.union_all([sh.Polygon(q).buffer(0) for q in json.load(open('streets.json'))['road']])
sh.prepare(carriageway)
overlaps = []
for key, home in homes.items():
    a = np.array(home['a'])
    u = np.array(home['b']) - a
    length = np.linalg.norm(u)
    u /= length
    n = np.array([-u[1], u[0]])
    limits = [0, *home['splits'], length]
    assert len(home['drives']) == len(home['runs']) == len(limits) - 1
    for j, (lo, hi) in enumerate(zip(limits, limits[1:])):
        run = home['runs'][j]
        if run <= 1.8:
            assert not home['drives'][j]
            continue
        paths += 1
        drives += int(home['drives'][j])
        side = 1 if (int(key) + j) % 2 == 0 else -1
        door = a + u * (0.5 * (lo + hi) + (home['doors'][j] if 'doors' in home else home.get('door', side * min((hi - lo) * .263, 2.4))))
        end = door + n * run
        left, right = ends[key][j]
        half = u * (1.36 if home['drives'][j] else .485)
        overlaps.append(sh.Polygon([door-half, door+half, door+half+n*right, door-half+n*left]).intersection(carriageway).area)
        radius = 1.36 if home['drives'][j] else .485
        strip = sh.LineString([door + n * .018, end]).buffer(radius, cap_style='flat')
        assert not len(buildings.query(strip, predicate='intersects')), (key, j, 'building')
        assert boundary.covers(strip), (key, j, 'boundary')
        # Project forward from the end of the rounded strip. A road centre
        # line must lie half its nominal width away along that projection.
        ray = sh.LineString([end, end + 10 * n])
        # A door that an area file moved may open on a mapped footpath.
        if key in pedestrian or home.get('footpath') or 'doors' in home:
            assert any(abs(network.geometries[i].intersection(ray).distance(sh.Point(end))
                           - town['roads'][i]['width']*.5) < .01
                       for i in network.query(ray, predicate='intersects')), (key, j, 'street or footpath')
            continue
        assert any(abs(lines[i].intersection(ray).distance(sh.Point(end)) - roads[i]['width'] * .5) < .01
                   for i in streets.query(ray, predicate='intersects')), (key, j, 'road')
over = [a for a in overlaps if a > .02]
print(len(over), 'approaches lap over the road, by at most', round(max(overlaps), 2), 'm2')
assert len(over) < 12 and max(overlaps) < .5
print(f"Verified {paths} approaches including {drives} driveways")
