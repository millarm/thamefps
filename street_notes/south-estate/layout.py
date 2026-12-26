"""Stage 2: fronts, house kinds, roads, gardens and planting. Writes SouthEstateData.swift.
Add "plot" to draw plans of the result into the SOUTH folder."""
import json, math, sys
import numpy as np, shapely
from shapely.geometry import Polygon, MultiPolygon, LineString, Point, box, MultiLineString
from shapely.ops import unary_union, linemerge
from shapely import affinity
from PIL import Image, ImageDraw
from zone import HERE as G, WORK, T, ZONE
osm = json.load(open(WORK+'osm.json')); town = json.load(open(T+'town.json')); st = json.load(open(T+'streets.json')); wen = json.load(open(T+'wenman.json'))
rects = json.load(open(WORK+'rects.json'))
over = [l.split() for l in open(G+'changes.txt') if l.strip() and l[0] != '#']
aerial = np.asarray(Image.open(WORK+'aerial.png').convert('RGB')).astype(float)
def tag(h):
    for l in over:
        if abs(float(l[0])-h[0]) < .6 and abs(float(l[1])-h[1]) < .6: return l[2:]
    return []
def rot(h):
    x, y, w, d, a = h[:5]
    return affinity.translate(affinity.rotate(box(-w/2, -d/2, w/2, d/2), a, origin=(0, 0)), x, y)
# ---- roads
main, lanes, foot = [], [], []
MAIN = {'Henry Blyth Gardens','Robin Gibb Road','Marcus Avenue','Massey Road','John Fulkes Avenue','Staggs Road','Limmings Lane','Esingdon Drive','Warren Mead','Fords Croft','Hode Garth','Blackthorn Grange','Purser Crescent','Elton Field','Bartone Place','Augustine Way'}
OUT = {'Jane Morbey Road','Wenman Road','Thame Park Road'}
NARROW = {'Bartone Place','Augustine Way','Elton Field','Purser Crescent'}
wide = ZONE.buffer(30)
for w in osm:
    t = w['t']; k = t.get('highway')
    if not k or len(w['p']) < 2: continue
    l = LineString(w['p']).intersection(wide)
    if l.is_empty or l.length < 3: continue
    n = t.get('name')
    if n in OUT or n in ('Youens Drive','Blackmore Close','Bertie Road','Jefferson Way','Lupton Road','Dormer Road'): continue
    if not n and (l.centroid.distance(ZONE) > 8 or l.distance(ZONE) > 0): continue
    if k in ('footway','path','cycleway'): foot.append((l, 2.2 if k == 'cycleway' else 1.6))
    elif k in ('residential','unclassified') and (n in MAIN or w['id'] in ()):
        if w['id'] in ('729714169','464082567','729714167') : lanes.append((l, 4.2, n))
        elif n in NARROW: main.append((l, 4.6, n))
        else: main.append((l, 5.4, n))
    elif k in ('residential','service','unclassified'): lanes.append((l, 3.4 if t.get('service') == 'driveway' else 4.0, n or ''))
    elif k == 'track': pass
lanes = [(l, w, n) for l, w, n in lanes if not (l.centroid.x < 480 and l.centroid.y > 1096) and l.centroid.x < 1034]
buf = lambda l, r, cap='round': l.buffer(r, cap_style=cap, join_style='round', quad_segs=4)
P2 = lambda ts: unary_union([Polygon(t).buffer(0.02) for t in ts])
def flat(ts): return [[(p[0], p[1]) for p in t] for t in ts]
_w = wide.buffer(30); shapely.prepare(_w)
near = lambda ts: [t for t in flat(ts) if _w.contains(Point(t[0]))]
# Roads and pavements that the game has already.
thereroad = unary_union([P2(near(st['road'])), P2(near(wen['roads']))]).buffer(.05).buffer(-.05)
there = unary_union([thereroad, P2(near(st['walk'])), P2(near(wen['paths']))])
for r in town['roads']:
    if r['name'] in OUT: there = there.union(LineString(r['points']).buffer(r['width']/2))
# ---- houses
def key(h): return h.get('old') or '%.0f:%.0f' % (h['r'][0], h['r'][1])
H = []
for h in rects:
    t = tag(h)
    if 'X' in t or h[2]*h[3] < 13: continue
    H.append(dict(r=h[:5], src=h[5], g='G' in t or h[5] == 'MG', t=t))
# The road map and the photograph differ by up to about 2 m. Where a house meets a
# carriageway, move the house back until there is a metre between them.
_road = unary_union([buf(l, w/2+(.9 if w > 4.3 else .3)) for l, w, _ in main+lanes])
for h in H:
    p = rot(h['r'])
    if p.intersection(_road).area < .05: continue
    rest = unary_union([rot(k['r']) for k in H if k is not h and math.dist(k['r'][:2], h['r'][:2]) < 30]); best = None
    held = p.intersection(rest).area
    for d in np.arange(.2, 3.7, .2):
        for t in np.arange(0, 2*math.pi, math.pi/12):
            q = affinity.translate(p, d*math.cos(t), d*math.sin(t)); a = q.intersection(_road).area+20*max(0, q.intersection(rest).area-held)
            if best is None or a < best[0]-.05: best = (a, d, t)
        if best[0] < .05: break
    h['old'] = key(h); h['r'] = [h['r'][0]+best[1]*math.cos(best[2]), h['r'][1]+best[1]*math.sin(best[2])]+list(h['r'][2:])
    print('moved', key(h), 'by %.1f' % best[1], 'left in road %.1f' % best[0])
shapes = [rot(h['r']) for h in H]; solid = unary_union(shapes)
carl = [l for l, _, _ in main+lanes]; allroads = unary_union(carl)
mainl = unary_union([l for l, _, _ in main])
_t = shapely.STRtree(shapes); _c = {}
def houses_only(i):
    if i not in _c: _c[i] = unary_union([shapes[j] for j in _t.query(shapes[i].buffer(36)) if j != i])
    return _c[i]
FACE = {k: tuple(map(float, v.split(','))) for k, v in (l.split() for l in open(G+'fronts.txt') if l.strip() and l[0] != '#')}
for i, h in enumerate(H):
    x, y, w, d, a = h['r']; a = math.radians(a); best = None; others = houses_only(i)
    for k in range(4):
        b = a+k*math.pi/2; n = (math.cos(b), math.sin(b)); half = (w if k % 2 == 0 else d)/2; span = d if k % 2 == 0 else w
        e = (x+n[0]*half, y+n[1]*half); c = 99
        for tilt in (-.35, 0, .35):
            m = (math.cos(b+tilt), math.sin(b+tilt)); ray = LineString([(e[0]+m[0]*.3, e[1]+m[1]*.3), (e[0]+m[0]*34, e[1]+m[1]*34)]); hit = ray.intersection(allroads)
            if hit.is_empty: continue
            q = Point(e).distance(hit); seg = LineString([e, (e[0]+m[0]*q, e[1]+m[1]*q)]); c = min(c, q+(18 if seg.intersection(others).length > .5 else 0)+(2 if tilt else 0))
        if not h['g'] and span < min(w, d)+.1 and max(w, d) > 1.35*min(w, d): c += 9   # long sides are fronts
        if best is None or c < best[0]: best = (c, n, span, w*d/span)
    f = FACE.get(key(h))
    if f:
        k = max(range(4), key=lambda k: math.cos(a+k*math.pi/2)*f[0]+math.sin(a+k*math.pi/2)*f[1]); b = a+k*math.pi/2
        best = (best[0], (math.cos(b), math.sin(b)), d if k % 2 == 0 else w, w if k % 2 == 0 else d)
    h['gap'], h['n'], h['w'], h['d'] = best
    px = aerial[int((y-780)*5)-9:int((y-780)*5)+9, int((x-40)*5)-9:int((x-40)*5)+9].reshape(-1, 3).mean(0); h['rb'] = float(px[0]-px[2]); h['lum'] = float(px.mean())
def seed(h): return int(abs(h['r'][0])*7+abs(h['r'][1])*13)
# Only these exact paints get a brick, render or tile texture. See wallFinish in World.swift and pack/paints.mjs.
RED, ORANGE, BROWN, BUFF, CREAM, DEEP = 0xa65a3f, 0xb06548, 0x985a43, 0xd5a679, 0xe6dac4, 0x964632
SLATE, DGREY, CLAY, TAN = 0x4e5056, 0x514f57, 0x774736, 0x704739
WHITE = 0xe9e5d9
for h in H:
    x, y = h['r'][:2]; s = seed(h); A = h['w']*h['d']
    h['tile'] = CLAY if h['rb'] > 38 else TAN if h['rb'] > 17 else SLATE if s % 2 else DGREY
    if x < 540:
        if y < 905 and 295 < x: wall = [BROWN, RED, BROWN][s % 3]          # John Fulkes Avenue, Staggs Road, Limmings Lane
        elif y < 912 and x < 262: wall = [BUFF, RED, BUFF][s % 3]          # Henry Blyth Gardens
        elif x > 440 and y > 930: wall = BROWN                              # Elton Field
        else: wall = [ORANGE, RED, BUFF, RED, ORANGE][s % 5]
    else: wall = [DEEP, RED, DEEP, RED, BROWN][s % 5]
    h['wall'] = wall
    w, d = h['w'], h['d']; h['up'] = 0
    if h['g']: h['k'] = 'G'; continue
    if any(t == 'F' for t in h['t']): h['k'] = 'F'; continue
    n = 1
    if w > 12.4 and d < 12: n = max(2, round(w/(6.4 if w < 18 else 5.7)))
    elif w >= 10.6 and d <= 9.7: n = 2
    if n > 1:
        h['k'] = 'R'; h['n_'] = n
        g = 0
        if n == 2: g = 3 if s % 3 else 0
        else:
            for i in range(n):
                if (i % 3 == 0) or i == n-1: g |= 1 << i
        h['gab'] = g
        if x < 262 or (s % 4 == 0): h['up'] = WHITE
    elif d > w*1.12 and w < 11: h['k'] = 'N'; h['up'] = WHITE if s % 5 == 0 else 0
    else: h['k'] = 'D'; h['up'] = 0
    if x > 540 and s % 9 == 0 and h['k'] != 'R': h['wall'] = CREAM
for l in open(G+'style.txt'):
    if not l.strip() or l[0] == '#': continue
    p = l.split(); hit = [h for h in H if key(h) == p[0]]
    if not hit: print('no house', l); continue
    for q in p[1:]:
        k, v = q.split('='); hit[0][k] = eval(v) if k in ('wall','tile','up','gab','n_') else v
for h in H:
    if h['k'] != 'R': h.pop('n_', None); h.pop('gab', None)
def front(h, x, z):
    X, Y = h['r'][:2]; n = h['n']; u = (n[1], -n[0])     # u: left to right as seen from the street
    return (X+u[0]*(x-h['w']/2)+n[0]*(z+h['d']/2), Y+u[1]*(x-h['w']/2)+n[1]*(z+h['d']/2))
def strip(h, x, w, z): return Polygon([front(h, x-w/2, -.05), front(h, x+w/2, -.05), front(h, x+w/2, z), front(h, x-w/2, z)])
# ---- carriageways, footways, drives and paths
car = unary_union([buf(l, w/2) for l, w, _ in main]); lane = unary_union([buf(l, w/2, 'square') for l, w, _ in lanes])
clear = solid.buffer(.25, join_style='mitre')
car = car.difference(clear).difference(there); 
lane = lane.difference(clear).difference(there).difference(car)
walk = unary_union([buf(l, w/2+1.7) for l, w, _ in main]).difference(unary_union([buf(l, w/2) for l, w, _ in main+lanes])).difference(clear).difference(there.buffer(-.12))
allpaved = unary_union([buf(l, w/2) for l, w, _ in main+lanes])
drives, paths, cars, reachz = [], [], [], {}
def reach(h, x, w, most):
    s = strip(h, x, w, most); hit = s.intersection(allpaved)
    if hit.is_empty: return None
    e = LineString([front(h, 0, 0), front(h, h['w'], 0)])
    return e.distance(hit)
def doors(h):
    w = h['w']; s = seed(h)
    if h['k'] == 'D': return [w/2]
    if h['k'] == 'N': return [w-1.1 if s % 2 else 1.1]
    if h['k'] == 'F': return [w/2]
    if h['k'] == 'R':
        n = h['n_']; u = w/n; g = h['gab']; out = []
        for i in range(n):
            left = i % 2 == 1                                 # neighbours' doors stand together
            out.append(i*u+(1.0 if left else u-1.0))
        return out
    return []
DR = lambda h: [w for w in ([h['w']/2-1.4, h['w']/2+1.4] if h['w'] > 5.6 else [h['w']/2])]
for i, h in enumerate(H):
    h['id'] = i; s = seed(h); others = houses_only(i).buffer(.3)
    if h['g']:
        z = reach(h, h['w']/2, 2.6, 26)
        W = 5.2 if h['w'] > 5.6 else 2.8
        z = min(z+.6, 24) if z is not None else 6
        p = strip(h, h['w']/2, W, z).difference(others); p = p if p.geom_type == 'Polygon' else max(p.geoms, key=lambda q: q.area)
        drives.append(p)
        if z > 5.5 and s % 3 != 0: cars.append((front(h, h['w']/2+(1.3 if W > 4 else 0), 3.4), h['n']))
        continue
    h['doors'] = doors(h); r = reach(h, h['w']/2, h['w'], 20); h['reach'] = r
    for x in h['doors']:
        z = reach(h, x, 1.0, 14); p = strip(h, x, 1.0, min((z if z is not None else 4)+.3, 13)).difference(others)
        if p.geom_type == 'Polygon': paths.append(p)
    # Bays marked out in front of the rows and pairs where there is room for a car.
    if h['k'] == 'R' and r and 5.6 < r < 12:
        n = h['n_']; u = h['w']/n
        for j in range(n):
            left = j % 2 == 1; c = j*u+(u-1.45 if left else 1.45)
            z = reach(h, c, 2.5, 18) or 6; z = min(z+.5, 14)
            p = strip(h, c, 2.5, z).difference(others)
            p = p.difference(strip(h, c, 2.6, .75))
            if p.geom_type == 'Polygon' and p.area > 9:
                drives.append(p); 
                if (s+j) % 3: cars.append((front(h, c, z-3.1 if z < 7 else 3.4), h['n']))
drive = unary_union(drives).difference(clear.buffer(-.2)).difference(car).difference(lane).difference(there).difference(walk)
path = unary_union(paths).difference(clear.buffer(-.22)).difference(unary_union([car, lane, walk, drive, there]))
footp = unary_union([buf(l, w/2, 'flat') for l, w in foot])
ex = unary_union([LineString(r['points']).buffer(r['width']/2+.05) for r in town['roads'] if r['width'] < 3.5 and len(r['points']) > 1 and LineString(r['points']).distance(ZONE) < 60])
footp = footp.difference(unary_union([car, lane, walk, drive, path, there, clear, ex]))
paved = unary_union([car, lane, walk, drive, path, footp, there, ex])
# ---- back gardens
own, seeds = [], []
for i, h in enumerate(H):
    n = h.get('n_', 1)
    for j in range(n):
        q = Polygon([front(h, h['w']*j/n+.05, 0), front(h, h['w']*(j+1)/n-.05, 0), front(h, h['w']*(j+1)/n-.05, -h['d']), front(h, h['w']*j/n+.05, -h['d'])])
        ring = q.exterior; c = [ring.interpolate(t) for t in np.arange(0, ring.length, .9)]; seeds += c; own += [(i, j)]*len(c)
cells = shapely.voronoi_polygons(shapely.MultiPoint(seeds), extend_to=ZONE.buffer(40)); tree = shapely.STRtree(list(cells.geoms)); by = {}
for p, o in zip(seeds, own):
    for q in tree.query(p, predicate='within'): by.setdefault(o, []).append(cells.geoms[q])
gardens = []; big = 60
for (i, j), c in by.items():
    h = H[i]
    if h['g']: continue
    n = h.get('n_', 1); c = shapely.union_all([q.buffer(0) for q in c], grid_size=.001)
    back = Polygon([front(h, -big, -h['d']+min(1.2, h['d']/2)), front(h, big, -h['d']+min(1.2, h['d']/2)), front(h, big, -h['d']-15.5), front(h, -big, -h['d']-15.5)])
    unit = Polygon([front(h, h['w']*j/n-7, 0), front(h, h['w']*(j+1)/n+7, 0), front(h, h['w']*(j+1)/n+7, -h['d']-15.5), front(h, h['w']*j/n-7, -h['d']-15.5)])
    g = c.intersection(back).intersection(unit).difference(paved.buffer(.35)).difference(clear)
    g = g.buffer(-.4).buffer(.4)
    if g.is_empty: continue
    g = max(g.geoms, key=lambda q: q.area) if g.geom_type != 'Polygon' else g
    if g.area > 24: gardens.append((i, Polygon(g.exterior).simplify(.9)))
pub = unary_union([car, walk, lane, there, footp])
lines = unary_union([g.exterior for _, g in gardens]).difference(clear.buffer(.25))
# Neighbours share one fence.
segs = []
def pieces(l): return [l] if l.geom_type == 'LineString' else list(getattr(l, 'geoms', []))
for l in pieces(linemerge(lines) if lines.geom_type == 'MultiLineString' else lines):
    c = list(l.simplify(.15).coords)
    for a, b in zip(c, c[1:]):
        if math.dist(a, b) > .6: segs.append((a, b))
segs.sort(key=lambda s: -math.dist(*s)); kept = []; used = []
tr = None
for a, b in segs:
    l = LineString([a, b]); close = [k for k in used if k.distance(l) < .7]
    if close:
        l = l.difference(unary_union([k.buffer(.7, cap_style='flat') for k in close]))
        l = [p for p in pieces(l) if p.length > .9]
    else: l = [l]
    for p in l:
        used.append(p); q = list(p.coords); kept.append((q[0], q[-1]))
fences = []
for a, b in kept:
    m = Point((a[0]+b[0])/2, (a[1]+b[1])/2)
    brick = m.distance(car) < 4.2 or m.distance(walk) < 1.6
    fences.append((a, b, 1 if brick else 0))
# ---- front hedges, clear of doors, drives and roads
hedges = []
block = unary_union([car, lane, walk, drive, path, footp, there, ex]).buffer(.55).union(clear.buffer(.35))
for h in H:
    if h['g'] or h['k'] == 'F': continue
    r = h.get('reach') or 5; s = seed(h)
    if s % 5 == 0: continue
    z = max(1.1, min(r-1.9, 3.4))
    l = LineString([front(h, .2, z), front(h, h['w']-.2, z)]).difference(block)
    for p in pieces(l):
        if p.length > 1.1: hedges.append((.75+.1*(s % 4), .36, [p.coords[0], p.coords[-1]]))
BIG = [l.split() for l in open(G+'hedges.txt') if l.strip() and l[0] != '#']
for l in BIG:
    c = LineString([tuple(map(float, q.split(','))) for q in l[2:]]).difference(unary_union([car, lane, drive, path, footp, ex, there]).buffer(1.0).union(clear.buffer(.9)))
    for p in pieces(c):
        if p.length > 2: hedges.append((float(l[0]), float(l[1]), list(p.simplify(.2).coords)))
# ---- young street trees and lamps along the main roads
trees, lamps = [], []
nogo = unary_union([car, lane, drive, path, walk, footp, there]).buffer(.6).union(solid.buffer(3))
fl = unary_union([LineString([a, b]) for a, b, _ in fences]).buffer(1) if fences else Point(0, 0)
lampno = unary_union([car, lane, drive, path]).buffer(.35).union(solid.buffer(1.2)).union(there)
for l, w, _ in main:
    t = 6.0
    while t < l.length-3:
        p = l.interpolate(t); q = l.interpolate(t+.5); u = ((q.x-p.x)*2, (q.y-p.y)*2); side = 1 if int(t/11) % 2 else -1
        for sd in (side, -side):
            c = (p.x-u[1]*sd*(w/2+3.1), p.y+u[0]*sd*(w/2+3.1))
            if not nogo.contains(Point(c)) and not fl.contains(Point(c)) and all(math.dist(c, k) > 9 for k in trees): trees.append(c); break
        c = (p.x-u[1]*side*(w/2+1.45), p.y+u[0]*side*(w/2+1.45))
        if int(t/11) % 3 == 1 and not lampno.contains(Point(c)) and all(math.dist(c, k[:2]) > 24 for k in lamps): lamps.append((c[0], c[1], u[1]*side, -u[0]*side))
        t += 11
goodcars = []; lampu = unary_union([Point(q[:2]).buffer(.2) for q in lamps])
for (x, y), n in cars:
    c = affinity.translate(affinity.rotate(box(-2.2, -.95, 2.2, .95), math.degrees(math.atan2(n[1], n[0])), origin=(0, 0)), x, y)
    if c.intersection(solid).area < .01 and c.intersection(car).area < .2 and c.intersection(lampu).is_empty and all(c.distance(k) > .25 for _, _, k in goodcars): goodcars.append(((x, y), n, c))
# ---- write
def tris(g, tol=.06):
    g = g.buffer(0).simplify(tol); out = []
    for p in (g.geoms if hasattr(g, 'geoms') else [g]):
        if p.geom_type != 'Polygon' or p.area < .15: continue
        for t in shapely.constrained_delaunay_triangles(p).geoms:
            if t.area > .004: out += [c for q in list(t.exterior.coords)[:3] for c in q]
    return out
f1 = lambda v: ('%.2f' % v).rstrip('0').rstrip('.').replace('-0.', '-.') if abs(v) >= .005 else '0'
def pack(v): return ' '.join(f1(x) for x in v)
def wrap(s, n=190):
    out, line = [], ''
    for t in s.split(' '):
        if len(line)+len(t) > n: out.append(line); line = ''
        line += (' ' if line else '')+t
    return '\n        '.join(out+[line])
# Lower layers run on a little under the higher ones, so no grass shows in the joints.
layers = dict(road=car.union(car.buffer(.22).intersection(unary_union([walk, drive, path]).buffer(.12))).difference(unary_union([lane, clear, there])), lane=lane, walk=walk, drive=drive.union(drive.buffer(.2).intersection(walk)), path=path, foot=footp)
kb = car.union(thereroad).boundary.buffer(.09, cap_style='flat').intersection(walk.buffer(.1)).difference(drive.buffer(.05))
layers['kerb'] = kb
rows = []
for h in H:
    n = math.degrees(math.atan2(h['n'][1], h['n'][0]))
    rows.append(' '.join([h['k']]+[f1(v) for v in (*h['r'][:2], h['w'], h['d'], n)]+['%06x' % h['wall'], '%06x' % h['tile'], '%06x' % h['up'] if h['up'] else '-', str(h.get('n_', 1)), str(h.get('gab', 0)), ','.join(f1(x) for x in h.get('doors', [])) or '-', str(seed(h))]))
named = []
for l, w, n in main+[x for x in lanes if x[2]]:
    for p in pieces(l): named.append('%s;%s;%s' % (n, w, pack([c for q in p.coords for c in q])))
o = ['import simd', '', '/// Positions for SouthEstate.swift, written by notes/south-estate/layout.py from', '/// the aerial photograph and OpenStreetMap. See notes/SouthEstate.md. Metres east', '/// and south of the Town Hall. Run the script again rather than editing this.', 'enum SouthEstateData {']
o += ['    static let land:[Double]=['+','.join(f1(c) for q in list(ZONE.simplify(.5).geoms if hasattr(ZONE, 'geoms') else [ZONE])[0].exterior.coords[:-1] for c in q)+']'] if False else []
zs = list(ZONE.geoms) if hasattr(ZONE, 'geoms') else [ZONE]
o += ['    /// The two halves of the estate, either side of Thame Park Road.', '    static let land=["'+'",\n        "'.join(pack([c for q in list(z.exterior.coords)[:-1] for c in q]) for z in zs)+'"]']
# The bike may go a little further than the houses: across the verges to the old edge
# of the map, so that both halves join the town, and along every road.
old = Polygon([(p[0], p[1]) if isinstance(p, list) else (p['x'], p['y']) for p in town['boundary']]).buffer(0)
ride = unary_union([ZONE, old]).buffer(28).buffer(-22).intersection(ZONE.buffer(45)).union(unary_union([buf(l, 12) for l, _, _ in main])).buffer(4).buffer(-4).simplify(1)
ride = list(ride.geoms) if hasattr(ride, 'geoms') else [ride]
o += ['    /// Where the bike may go, up to and over the old edge of the map.', '    static let open=["'+'",\n        "'.join(pack([c for q in list(z.exterior.coords)[:-1] for c in q]) for z in ride)+'"]']
o += ['    /// kind, middle, width, depth, the way it faces, wall, roof, upper wall, homes, gables, doors, number', '    static let houses="""', *['        '+r for r in rows], '        """', '    static let roads="""', *['        '+r for r in named], '        """']
for k, g in layers.items():
    t = tris(g); print(k, round(g.area), len(t)//6, 'triangles')
    o += [f'    static let {k}="""', '        '+wrap(pack(t)), '        """']
o += ['    /// ends, then 1 for brick', '    static let fences="""', '        '+wrap(pack([c for a, b, k in fences for c in (*a, *b, k)])), '        """']
o += ['    /// height, half the width, points', '    static let hedges="""', *['        '+pack([a, b])+' '+' '.join(pack(q).replace(' ', ',') for q in p) for a, b, p in hedges], '        """']
o += ['    static let trees="""', '        '+wrap(pack([c for q in trees for c in q])), '        """', '    static let lamps="""', '        '+wrap(pack([c for q in lamps for c in q])), '        """']
o += ['    static let cars="""', '        '+wrap(pack([c for (a, n, _) in goodcars for c in (*a, *n)])), '        """', '}', '']
s = '\n'.join(o); open(G+'../../SouthEstateData.swift', 'w').write(s)
print(len(H), 'buildings', sum(h.get('n_', 1) for h in H if not h['g']), 'homes', len(fences), 'fences', len(hedges), 'hedges', len(trees), 'trees', len(lamps), 'lamps', len(goodcars), 'cars', len(s)//1000, 'kB')
import collections; print(collections.Counter(h['k'] for h in H))
for name, (x0, z0, x1, z1, s) in ({} if 'plot' not in sys.argv else {'a': (50,820,300,1100,6), 'b': (270,820,550,1100,5.5), 'c': (540,970,810,1170,6), 'd': (750,1010,1050,1290,5)}).items():
    im = Image.new('RGB', (int((x1-x0)*s), int((z1-z0)*s)), (120, 150, 90)); d = ImageDraw.Draw(im); q = lambda p: ((p[0]-x0)*s, (p[1]-z0)*s)
    for g, c in ((there, (90,90,130)), (car, (70,70,75)), (lane, (95,85,85)), (walk, (150,150,150)), (drive, (150,95,80)), (path, (215,205,185)), (footp, (185,175,155))):
        for p in (g.geoms if hasattr(g, 'geoms') else [g]):
            if p.geom_type != 'Polygon': continue
            m = Image.new('L', im.size); e = ImageDraw.Draw(m); e.polygon([q(v) for v in p.exterior.coords], fill=255)
            for r in p.interiors: e.polygon([q(v) for v in r.coords], fill=0)
            im.paste(c, mask=m)
    d = ImageDraw.Draw(im)
    for h in H:
        t = h['tile']; d.polygon([q(v) for v in rot(h['r']).exterior.coords], fill=(t >> 16, t >> 8 & 255, t & 255), outline='black')
        d.line([q(front(h, 0, .2)), q(front(h, h['w'], .2))], fill='yellow', width=3); d.text(q(h['r'][:2]), h['k']+(str(h['n_']) if 'n_' in h else '')+' '+key(h), fill='white', anchor='mm')
        for x in h.get('doors', []): X, Y = q(front(h, x, .2)); d.ellipse([X-3, Y-3, X+3, Y+3], fill='red')
    for a, b, k in fences: d.line([q(a), q(b)], fill=(150,30,20) if k else (60,40,20), width=2)
    for a, b, p in hedges: d.line([q(v) for v in p], fill=(20,70,20), width=max(3, int(b*2*s)))
    for c in trees: X, Y = q(c); d.ellipse([X-6, Y-6, X+6, Y+6], outline=(0,60,0), width=2)
    for c in lamps: X, Y = q(c); d.ellipse([X-3, Y-3, X+3, Y+3], fill='orange')
    for _, _, c in goodcars: d.polygon([q(v) for v in c.exterior.coords], fill='blue')
    im.save(f'{WORK}plan-{name}.png')
