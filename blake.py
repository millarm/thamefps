"""Five stepped houses on the south-west side of Blake Way."""
import numpy as np
import shapely as sh

# Metres along and behind the former OS edge, then eaves and ridge above
# terrain. Last three values locate the centre, street edge and high end
# of each lower roof. Odd IDs place the door to the left of the projection.
houses = {
    # key           left   right   front   back   eave  crest  centre  nose  high
    9100006481: ( 0.02,  6.69,   2.03, 10.55, 5.34, 7.16,  4.20, -0.58, 4.13),
    9000000648: ( 8.19, 14.74,   2.02, 10.48, 5.31, 7.12, 10.31, -0.47, 4.12),
    9100006483: (16.14, 22.72,   3.09, 11.48, 5.36, 7.13, 20.60,  0.51, 3.94),
    9100006484: (24.30, 30.83,   3.64, 11.89, 5.36, 7.13, 26.48,  0.93, 3.92),
    9100006486: (32.34, 39.05,   4.02, 12.51, 5.28, 7.05, 34.58,  1.26, 3.89),
}
first = next(iter(houses))


def rebuild(buildings, heights):
    original, = [b for b in buildings if b['id'] == 9000000648]
    assert original['points'][1:3] == [[662.32, -152.54], [632.45, -177.6]]
    assert not (set(houses)-{original['id']}).intersection(b['id'] for b in buildings)
    a, b = np.array(original['points'][1:3])
    u = (b-a)/np.linalg.norm(b-a)
    inward = u[::-1]*[1, -1]
    for key, (left, right, front, rear, base, peak, *_) in houses.items():
        plan = [(left, front), (right, front), (right, rear), (left, rear)]
        points = np.round([a+x*u+d*inward for x, d in plan], 6)
        heights[key] = (base, peak)
        item = dict(id=key, name='', height=base, points=points.tolist())
        if key == original['id']:
            original.update(item)
        else:
            buildings.append(item)


def frontages(buildings, roads, plans):
    street = sh.union_all([sh.LineString(r['points']) for r in roads if r['name']=='Blake Way'])
    for key, (left, right, front, _, _, _, centre, nose, high) in houses.items():
        a, b = np.array(next(b['points'] for b in buildings if b['id']==key)[:2])
        u = (b-a)/np.linalg.norm(b-a)
        n = u[::-1]*[-1, 1]

        def run(x, path=False):
            p = a+x*u
            ray = sh.LineString([p, p+n*20])
            line = street
            if path:
                # The last entrance faces the path beyond the turning head.
                line, = [sh.LineString(r['points']) for r in roads if r['width']==1.8
                         and sh.LineString(r['points']).intersects(ray)]
            dist = line.intersection(ray).distance(sh.Point(p))-(.9 if path else 2.7)
            assert 9 < dist < 18
            return round(dist, 2)

        door = (right-left)*(.237 if key%2 else .763)
        x = round(centre-left, 3)
        wing = dict(x=x, half=1.84, depth=round(front-nose, 3), peak=high,
                    garage=True, mono=True, driveEnd=(a+x*u+run(x)*n).round(5).tolist())
        plans[key] = dict(a=a.tolist(), b=b.tolist(), splits=[], style='brick',
                          runs=[run(door, key==first)], drives=[False], wing=wing)
