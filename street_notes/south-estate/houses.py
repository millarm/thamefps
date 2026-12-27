"""Stage 1: one rectangle for each house and garage south of Jane Morbey Road."""
import json, math, sys
import numpy as np
from shapely.geometry import Polygon, LineString, Point, box
from shapely.ops import unary_union
from shapely import affinity
from zone import HERE, WORK, T, ZONE
osm = json.load(open(WORK+'osm.json'))
roofs = json.load(open(T+'fringe.json'))['roofs'] + json.load(open(T+'wenman.json'))['roofs']
DROP = set('F234 F127 F175 F214 F199 F167 F27'.split())  # drawn again by hand, or in the wrong place
def outline(r):
    E = set()
    for t in r:
        for k in range(3): E.add((tuple(t[k]), tuple(t[(k+1)%3])))
    nxt = {}
    for a, b in E:
        if (b, a) not in E: nxt[(a[0],a[2])] = (b[0],b[2])
    s = next(iter(nxt)); p = [s]
    while nxt.get(p[-1]) and nxt[p[-1]] != s and len(p) < 60: p.append(nxt[p[-1]])
    return Polygon(p).buffer(0)
def rects(poly):
    """The largest rectangles in an outline, along its own walls."""
    mr = poly.minimum_rotated_rectangle
    c = list(mr.exterior.coords); a = math.atan2(c[1][1]-c[0][1], c[1][0]-c[0][0]) % (math.pi/2)
    if poly.area/mr.area > 0.85:
        k = math.sqrt(poly.area/mr.area); m = affinity.scale(mr, k, k); return [unpack(m, a)]
    o = poly.centroid; q = affinity.rotate(poly, -math.degrees(a), origin=o); out = []; s = 0.5
    x0, y0, x1, y1 = q.bounds; nx, ny = int((x1-x0)/s)+1, int((y1-y0)/s)+1
    import shapely
    X, Y = np.meshgrid(x0+(np.arange(nx)+.5)*s, y0+(np.arange(ny)+.5)*s); g = shapely.contains_xy(q, X, Y)
    while len(out) < 4:
        best = (0,)
        h = np.zeros(nx, int)
        for j in range(ny):
            h = np.where(g[j], h+1, 0)
            for i in range(nx):
                m = 10**9
                for e in range(i, nx):
                    m = min(m, h[e])
                    if not m: break
                    if m*(e-i+1) > best[0]: best = (m*(e-i+1), i, e+1, j+1-m, j+1)
        if best[0]*s*s < 13: break
        _, i, e, j, f = best; g[j:f, i:e] = False
        if min(e-i, f-j)*s < 2.4: continue
        r = affinity.rotate(box(x0+i*s, y0+j*s, x0+e*s, y0+f*s), math.degrees(a), origin=o); out.append(unpack(r, a))
    return out
def unpack(r, a):
    c = r.centroid; u = (math.cos(a), math.sin(a)); v = (-u[1], u[0]); p = list(r.exterior.coords)
    w = max(x*u[0]+y*u[1] for x, y in p)-min(x*u[0]+y*u[1] for x, y in p); d = max(x*v[0]+y*v[1] for x, y in p)-min(x*v[0]+y*v[1] for x, y in p)
    return [c.x, c.y, w, d, math.degrees(a)]
def poly(h):
    x, y, w, d, a = h[:5]
    return affinity.translate(affinity.rotate(box(-w/2, -d/2, w/2, d/2), a, origin=(0, 0)), x, y)
# x, z, size along the angle, size across it, angle. Read off the aerial photograph.
MANUAL = [l.split() for l in open(HERE+'drawn.txt') if l.strip() and l[0] != '#']
man = [[float(v) for v in l[:5]] + [l[5] if len(l) > 5 else ''] for l in MANUAL]
taken = [poly(h) for h in man]
found = []
for w in osm:
    if 'building' not in w['t'] or len(w['p']) < 4: continue
    p = Polygon(w['p']).buffer(0)
    if p.area < 11 or not ZONE.contains(p.centroid) or any(p.intersection(t).area > 0.3*min(p.area, t.area) for t in taken): continue
    # The map's outlines stand about a metre north-east of the photograph.
    found += [(r+['O'+str(w['id'])]) for r in rects(affinity.translate(p, -0.6, 0.6))]
base = [poly(h) for h in found]+taken
for i, r in enumerate(roofs):
    p = outline(r)
    if 'F%d' % i in DROP or p.area < 11 or not ZONE.contains(p.centroid): continue
    if any(p.intersection(t).area > 0.25*min(p.area, t.area) for t in base): continue
    found += [(q+['F%d' % i]) for q in rects(p)]
allh = [h[:5]+['M'+h[5]] for h in man]+found
json.dump(allh, open(WORK+'rects.json', 'w'))
print(len(allh), len(man))
