"""Place mapped crossings, postboxes, benches and bins from thame.osm.

OpenStreetMap gives each one as a point. A crossing point lies on the middle
of its road, so the road's own line gives the stripes, stop lines and
zigzags. Posts stand just behind the kerb. The kind of each postbox was seen in
Google Street View where VIEWED says so. Nothing was measured from the views.
Sizes, the spacing of the markings and the direction of each bench are
estimates. Needs thame.osm. Run it after roads.py and before kerb_cars.py.
"""
import json
import xml.etree.ElementTree as ET
from pathlib import Path

import numpy as np
import shapely as sh

# Postboxes that Postbox.swift already draws.
DRAWN = [(116, 136), (-286.4, -214.7), (344.3, 125.4), (536, 493.5), (-34.6, -51.2), (32.5, -123.1)]
# A pier is a brick pillar with the box let into it. A lamp box stands on a post.
VIEWED = {(-5, -632): 'lampbox', (1169, 651): 'pier', (11, 546): 'lampbox', (406, -462): 'pillar',
          (863, -247): 'pillar', (-790, -25): 'pier'}
SIGNALS = 'traffic_signals'


def load(name):
    return json.loads(Path(f'{name}.json').read_text())


class Course:
    """Positions along a road, measured from the crossing, and across it."""
    def __init__(self, road, p):
        self.line = sh.LineString(road['points'])
        self.at = self.line.project(sh.Point(p))
        self.half = road['width']/2

    def __call__(self, across, along):
        s = min(max(self.at+along, 0), self.line.length)
        p = np.array(self.line.interpolate(s).coords[0])
        a = np.array(self.line.interpolate(max(s-.6, 0)).coords[0])
        b = np.array(self.line.interpolate(min(s+.6, self.line.length)).coords[0])
        u = (b-a)/np.hypot(*(b-a))
        # The left of someone travelling forwards. East is x and south is y.
        return p+np.array([u[1], -u[0]])*across

    def heading(self, along=0):
        d = self(0, along+.5)-self(0, along-.5)
        return d/np.hypot(*d)

    def room(self, sign):
        """Metres of road left on one side."""
        return self.at if sign < 0 else self.line.length-self.at


def crossing(road, p, zebra, beacons, tactile, carriage, walls, paths):
    c, paint, posts, pads = Course(road, p), [], [], []
    half = c.half

    def line(a, b, width):
        q = sh.LineString([a, b])
        if carriage.covers(q.buffer(width/2-.02, cap_style='flat')):
            paint.append([*np.round(a, 3).tolist(), *np.round(b, 3).tolist(), width])

    if zebra:
        # An even number of gaps leaves a white stripe beside each kerb.
        count = max(5, 2*round((2*half-.5)/1.24)+1)
        pitch = (2*half-.36)/count
        for i in range(0, count, 2):
            x = -half+.18+(i+.5)*pitch
            line(c(x, -1.3), c(x, 1.3), round(pitch, 3))
        for sign in (-1, 1):
            for x in np.arange(-half+.45, half-.3, .9):
                line(c(x, sign*1.95), c(x+.5, sign*1.95), .2)
    else:
        for sign in (-1, 1):
            for x in np.arange(-half+.3, half-.2, .5):
                line(c(x-.05, sign*1.3), c(x+.05, sign*1.3), .1)
        # Traffic going forwards keeps left, so it stops short on that side.
        line(c(.14, -3.0), c(half-.3, -3.0), .3)
        line(c(-.14, 3.0), c(-half+.3, 3.0), .3)
    if beacons or not zebra:
        for sign in (-1, 1):
            for x in (-half+.35, 0, half-.35):
                for j in range(6):
                    d = 3.7+j*2.0
                    if d+2 > c.room(sign)-3:
                        break
                    s = .2 if j % 2 == 0 else -.2
                    line(c(x+s*.6, sign*d), c(x-s*.6, sign*(d+1.85)), .1)
        for sign in (-1, 1):
            # One post on each side, on the approach that keeps to that kerb.
            spots = [c(sign*(half+out), -sign*z) for z in ((1.75, 2.2, 2.7, 1.3) if zebra else (2.3, 2.8, 3.3)) for out in np.arange(.4, 2.6, .1)]
            spots.sort(key=lambda q: paths.dwithin(sh.Point(q), .3))
            q = next((q for q in spots if not carriage.dwithin(sh.Point(q), .28) and not walls.dwithin(sh.Point(q), .25)), None)
            if q is None:
                print('no room for a post beside', np.round(p, 1))
                continue
            posts.append(dict(kind='beacon' if zebra else 'signal', p=np.round(q, 2).tolist(),
                              face=np.round(-c.heading()*sign, 4).tolist()))
    if tactile:
        for sign in (-1, 1):
            pads.append([np.round(c(sign*(half+x), z), 3).tolist() for x, z in ((.2, -1.2), (.2, 1.2), (1.4, 1.2), (1.4, -1.2))])
    # Centre lines stop for the crossing, and nobody parks on the zigzags.
    reach = [min(16, c.room(s)) if beacons or not zebra else 2 for s in (-1, 1)]
    zone = sh.LineString([c(0, k) for k in np.linspace(-reach[0], reach[1], 9)]).buffer(half+.3, cap_style='flat')
    return dict(p=np.round(p, 2).tolist(), axis=np.round(c.heading(), 4).tolist(), half=half, zebra=zebra, paint=paint,
                posts=posts, pads=pads, zone=np.round(sh.get_coordinates(zone), 2).tolist()[:-1])


def main():
    town, survey, streets = map(load, ('town', 'survey', 'streets'))
    lon, lat = town['origin'][0], town['origin'][1]
    if abs(lat) < abs(lon):
        lon, lat = lat, lon
    bound = sh.Polygon(town['boundary']).buffer(-2)
    carriage = sh.union_all([sh.Polygon(q).buffer(.01) for q in streets['road']])
    walls = sh.union_all([sh.Polygon(b['points']).buffer(0) for b in town['buildings']+survey['buildings']])
    # The middle of each footpath, wide enough for a walker's shoulders.
    paths = sh.union_all([sh.LineString(r['points']).buffer(.7) for r in town['roads'] if r['width'] < 3.5])
    for g in (carriage, walls, paths):
        sh.prepare(g)
    trunks = sh.STRtree([sh.Point(t[:2]) for t in town['trees']+survey['trees']])
    roads = [r for r in town['roads'] if r['width'] >= 3.5]
    lines = sh.STRtree([sh.LineString(r['points']) for r in roads])
    ways = sh.STRtree([sh.LineString(r['points']) for r in town['roads']])

    nodes = []
    for n in ET.parse('thame.osm').getroot().iter('node'):
        tags = {t.get('k'): t.get('v') for t in n.findall('tag')}
        if tags:
            p = np.array([(float(n.get('lon'))-lon)*69060, (lat-float(n.get('lat')))*111260])
            if bound.contains(sh.Point(p)):
                nodes.append((p, tags))

    crossings, items = [], []
    for p, tags in nodes:
        if tags.get('highway') != 'crossing' or np.hypot(*(p-(14.09, 36.62))) < 6:
            continue
        zebra, lights = tags.get('crossing_ref') == 'zebra', tags.get('crossing') == SIGNALS
        if not zebra and not lights:
            continue
        i = lines.nearest(sh.Point(p))
        if lines.geometries[i].distance(sh.Point(p)) > 1:
            continue
        # The one in the car park is only painted.
        crossings.append(crossing(roads[i], p, zebra, roads[i]['width'] > 4, tags.get('tactile_paving') == 'yes', carriage, walls, paths))

    def settle(p, room):
        """The nearest spot off the road, clear of walls and trunks."""
        for r in np.arange(0, 6, .15):
            for a in np.arange(0, 2*np.pi, np.pi/12):
                q = p+r*np.array([np.cos(a), np.sin(a)])
                s = sh.Point(q)
                if not carriage.dwithin(s, room) and not walls.dwithin(s, room) and not paths.dwithin(s, room) and not len(trunks.query(s, predicate='dwithin', distance=.6)):
                    return q
                if r == 0:
                    break
        return None

    for p, tags in nodes:
        kind = tags.get('amenity')
        if kind not in ('post_box', 'bench', 'waste_basket'):
            continue
        if kind == 'post_box' and min(np.hypot(*(p-np.array(q))) for q in DRAWN) < 4:
            continue
        # The Market Place has seats and bins placed from photographs.
        if kind != 'post_box' and np.hypot(*p) < 45:
            continue
        room = dict(post_box=.45, bench=.7, waste_basket=.4)[kind]
        q = p
        if kind == 'post_box' and tuple(np.round(p).astype(int)) == (-5, -632):
            # Mapped on the road. The view shows it on the eastern verge.
            q = p+np.array([4.6, 0])
        q = settle(q, room)
        if q is None:
            print('no room for', kind, np.round(p, 1))
            continue
        tree = lines if kind == 'post_box' else ways
        line = tree.geometries[tree.nearest(sh.Point(q))]
        near = np.array(line.interpolate(line.project(sh.Point(q))).coords[0])
        face = near-q
        face = face/np.hypot(*face) if np.hypot(*face) > .2 else np.array([0, 1.])
        basis = 'inferred'
        if kind == 'post_box':
            key = tuple(np.round(p).astype(int).tolist())
            kind = 'pier' if tags.get('post_box:type') == 'wall' else 'pillar' if tags.get('post_box:type') == 'pillar' else 'lampbox'
            basis = 'mapped' if 'post_box:type' in tags else 'inferred'
            if key in VIEWED:
                kind, basis = VIEWED[key], 'viewed'
        elif kind == 'bench':
            kind = 'bench'
        else:
            kind = 'dogbin' if tags.get('waste') == 'dog_excrement' else 'bin'
        items.append(dict(kind=kind, p=np.round(q, 2).tolist(), face=np.round(face, 4).tolist(), at=np.round(p, 2).tolist(), basis=basis))
        if np.hypot(*(q-p)) > 1.5:
            print(kind, np.round(p, 1), 'moved', round(float(np.hypot(*(q-p))), 1), 'm')
    from collections import Counter
    print(len(crossings), 'crossings', [(c['p'], 'zebra' if c['zebra'] else 'signals', len(c['paint']), len(c['posts'])) for c in crossings])
    print(Counter(i['kind'] for i in items))
    body = ',\n'.join(json.dumps(c) for c in crossings), ',\n'.join(json.dumps(i) for i in items)
    Path('furniture.json').write_text('{"crossings": [\n%s\n], "items": [\n%s\n],\n"attribution": "© OpenStreetMap contributors, ODbL 1.0 https://www.openstreetmap.org/copyright"}\n' % body)


if __name__ == '__main__':
    main()
