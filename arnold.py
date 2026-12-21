"""Resolve the three houses off the eastern spur of Arnold Way."""
import numpy as np

WEST, MIDDLE, EAST = 9000001275, 9100012752, 9100012753
RETURN, REAR, CENTRAL_SIDE, EAST_SIDE = range(9100012754, 9100012758)
# Along the original OS street edge, then back into the plot, in metres.
# Heights come from the EA surface above terrain. The three main ridges are
# parallel to the street, as are the lower ridges on their side additions.
ranges = {
    # key           left   right   front   back   eave  crest
    WEST:         ( 3.02,  9.99,   1.35, 10.77, 5.18, 8.36),
    MIDDLE:       (14.63, 21.64,   1.46, 10.24, 5.39, 8.36),
    EAST:         (26.11, 33.02,   1.51, 10.34, 5.33, 8.31),
    RETURN:       ( 0.12,  3.02,   7.63, 12.63, 3.07, 4.52),
    REAR:         ( 6.47,  9.31,  10.77, 13.42, 2.81, 2.81),
    CENTRAL_SIDE: (11.85, 14.63,   0.59,  8.43, 3.03, 5.65),
    EAST_SIDE:    (23.51, 26.11,   0.83, 10.04, 3.15, 7.17),
}


def rebuild(buildings, heights):
    original, = [b for b in buildings if b['id'] == WEST]
    assert original['points'][1:3] == [[-137.8, 414.36], [-107.25, 426.8]]
    assert not (set(ranges)-{WEST}).intersection(b['id'] for b in buildings)
    a, b = np.array(original['points'][1:3])
    u = (b-a)/np.linalg.norm(b-a)
    inward = u[::-1]*[1, -1]
    for key, (left, right, front, rear, base, peak) in ranges.items():
        plan = [(left, front), (right, front), (right, rear), (left, rear)]
        points = np.round([a+x*u+d*inward for x, d in plan], 6)
        heights[key] = (base, peak)
        item = dict(id=key, name='', height=base, points=points.tolist())
        if key == WEST:
            original.update(item)
        else:
            buildings.append(item)


def roof(key, poly):
    # Express both roof slopes in the street frame, including on the short
    # returns whose long axis would otherwise give a perpendicular ridge.
    _, _, front, back, base, peak = ranges[key]
    return street_roof(poly, front, back, base, peak, 6.18 if key == EAST_SIDE else None)


def street_roof(poly, front, back, base, peak, crest=None):
    if base == peak:
        return 'flat', [np.array([[0., 0., 1.]])], base, 0
    a, b = np.array(poly.exterior.coords)[:2]
    u = (b-a)/np.linalg.norm(b-a)
    n = u[::-1]*[1, -1]
    # Include the rounded corners in the clipping interval so a micrometre
    # of skew cannot split one of the exported perimeter vertices.
    d = np.array(poly.exterior.coords)@n
    slope = np.r_[n, -d.min()+1e-7]
    if crest is None:
        crest = (back-front)/2
    opposite = (np.array([0., 0., np.ptp(d)+2e-7])-slope)/(back-front-crest)
    return 'gable', [np.array([slope/crest, opposite])], base, peak-base


def frontages(buildings, roads, plans):
    import shapely as sh
    spur, = [sh.LineString(r['points']) for r in roads if r['width'] == 3.5
             and sh.LineString(r['points']).distance(sh.Point(-125, 428)) < 2]
    for key in (WEST, MIDDLE, EAST):
        a, b = np.array(next(b['points'] for b in buildings if b['id'] == key)[:2])
        u = (b-a)/np.linalg.norm(b-a)
        n = u[::-1]*[-1, 1]
        door = a+(b-a)*(.237 if key%2 else .763)
        hit = spur.intersection(sh.LineString([door, door+n*15]))
        run = round(hit.distance(sh.Point(door))-1.75, 2)
        assert 6 < run < 8, (key, run)
        plans[key] = dict(a=a.tolist(), b=b.tolist(), splits=[], style='south',
                          runs=[run], drives=[False])
