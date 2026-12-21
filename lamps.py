"""Generate daytime lighting columns on explicitly lit OpenStreetMap ways."""
import json
from pathlib import Path
import xml.etree.ElementTree as ET
from collections import Counter
import numpy as np
import shapely as sh


def load(name):
    return json.loads(Path(name+'.json').read_text())


def lighting():
    town, streets, survey = map(load, ('town','streets','survey'))
    lon, lat = town['origin']
    source = ET.parse('thame.osm')
    points, lights, ways = {}, {}, {}
    boundary = sh.Polygon(town['boundary']).buffer(0)
    sh.prepare(boundary)
    for node in source.iter('node'):
        p = (round((float(node.get('lon'))-lon)*69060,2), round((lat-float(node.get('lat')))*111260,2))
        points[node.get('id')] = p
        if node.find("tag[@k='highway'][@v='street_lamp']") is not None and boundary.contains(sh.Point(p)):
            lights[int(node.get('id'))] = np.array(p)
    for way in source.iter('way'):
        if way.find("tag[@k='lit'][@v='yes']") is not None:
            ways[tuple(points[n.get('ref')] for n in way.findall('nd'))] = int(way.get('id'))
    obstacles = [sh.Polygon(b['points']).buffer(1.3) for b in town['buildings']+survey['buildings']]
    obstacles += [sh.Point(s['p']).buffer(3) for s in load('stops')]
    # Driveway cars are fitted after the posts and already avoid them.
    obstacles += [sh.Point(x,z).buffer(3.2) for x,_,z in load('Vehicles')[:160]]
    obstacles += [sh.Point(t[:2]).buffer(2.8) for t in survey['trees']+load('woodland')]
    obstacles += [sh.Point(t[:2]).buffer(t[3]+.3) for t in load('verges')+load('scrub')]
    obstacles += [sh.Point(g['x'],g['z']).buffer(g['radius']+.45) for g in load('gardens')]
    obstacles += [sh.LineString(r['points']).buffer(r['width']/2+.25) for r in town['roads'] if r['width']<3.5]
    obstacles += [sh.Point(t['centre']).buffer(7) for t in streets['refuges']]
    # The full Westgate Court photograph shows a clear kerb across
    # the frontage. Keep estimated columns outside that field of view.
    origin = np.array([671.49494, 520.4722])
    along = np.array([-.45213084, .89195163])
    back = along[::-1]*[-1, 1]
    obstacles.append(sh.Polygon([origin+along*x+back*d for x,d in
                                 [(10.916,-19),(-8,0),(29,0)]]))
    avoid = sh.STRtree(obstacles)
    road = sh.STRtree(sh.polygons(np.array(streets['road'])))
    pavement = sh.STRtree(sh.polygons(np.array(streets['walk'])))
    motor = [sh.LineString(r['points']) for r in town['roads'] if r['width']>=3.5]
    result = []

    def store(key, name, p, toward, h, mapped):
        result.append(dict(source=key, street=name, p=p.round(3).tolist(),
                           toward=toward.round(6).tolist(), height=h, mapped=mapped))

    for key,p in lights.items():
        q = sh.Point(p)
        line = min(motor,key=q.distance)
        axis = np.subtract(line.interpolate(line.project(q)).coords[0],p)
        store(key, 'Western Bypass', p, axis/np.linalg.norm(axis), 8, True)

    for r in town['roads']:
        key = ways.get(tuple(map(tuple,r['points'])))
        if not key or not r['name'] or r['width']<5: continue
        line = sh.LineString(r['points'])
        if line.length<40: continue
        # Nominal heights by road class. The generator has no lamp survey.
        height = 10 if r['width']>=7.3 else 8 if r['width']>=6 else 6
        count = round(line.length / (4.6*height))
        for j in range(count):
            station = (j+.5)*line.length/count
            options = []
            for shift in (0,-2,2,-4,4,-7,7,-10,10):
                d = station+shift
                if d<3 or d>line.length-3: continue
                axis = np.subtract(line.interpolate(d+1).coords[0],line.interpolate(d-1).coords[0])
                axis /= np.linalg.norm(axis)
                for side in (-1,1):
                    inward = side*np.array([-axis[1],axis[0]])
                    p = line.interpolate(d).coords[0]-inward*(r['width']/2+.54)
                    q = sh.Point(p)
                    if not boundary.contains(q) or road.query(q.buffer(.32),predicate='intersects').size: continue
                    if avoid.query(q,predicate='intersects').size: continue
                    if any(np.linalg.norm(p-a['p'])<height*2.7 for a in result): continue
                    walk = pavement.query(q,predicate='intersects').size
                    if not walk and height<10: continue
                    cost = abs(shift) + (0 if side==(-1)**j else 3) + (0 if walk else 5)
                    options.append((cost, p, inward))
            if options:
                _,p,inward = min(options,key=lambda o:o[0])
                store(key, r['name'], p, inward, height, False)
    return result


if __name__ == '__main__':
    rows = lighting()
    print(Counter(r['street'] for r in rows))
    print(len(rows), 'columns including', sum(r['mapped'] for r in rows), 'mapped posts')
    Path('lamps.json').write_text('[\n'+',\n'.join(json.dumps(r) for r in rows)+'\n]\n')
