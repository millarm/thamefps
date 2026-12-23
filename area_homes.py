"""List the houses on named streets, for writing entries in areas/*.json.

    build/geo/bin/python -B area_homes.py "Hampden Avenue" "Roman Way"
    build/geo/bin/python -B area_homes.py --streets

Each row gives the building id, number of houses, front length and eaves, and
a camera for the app's --look option that faces the front from the street.
The last value looks along the same line for a map or street view.
"""
import argparse
import collections
import json
from pathlib import Path

import numpy as np
import shapely as sh

L = lambda f: json.loads(Path(f+'.json').read_text())


def fronts():
    town, homes, roofs = L('town'), L('homes'), L('roofs')
    for r in L('annexes'):
        roofs.update({str(k): p['roof'] for k, p in zip((r['id'], r['annex']), r['parts'])})
    lon, lat = town['origin']
    walls = sh.STRtree([sh.Polygon(b['points']).buffer(.4) for b in town['buildings']+L('survey')['buildings']])
    roads = [(r['name'], sh.LineString(r['points'])) for r in town['roads'] if r['name'] and r['width'] >= 3.5]
    for key, h in homes.items():
        a, b = np.array(h['a']), np.array(h['b'])
        u = (b-a)/np.linalg.norm(b-a)
        n, m = np.array([-u[1], u[0]]), (a+b)/2
        name, line = min(roads, key=lambda r: r[1].distance(sh.Point(m+n*6)))
        # Step back towards the street, but not into another building.
        far = max(7, min(16, line.distance(sh.Point(m))))
        while far > 5 and len(walls.query(sh.LineString([m+n*1.2, m+n*(far+.8)]), predicate='intersects')):
            far -= 1
        eye = m+n*far
        heading = np.degrees(np.arctan2(-n[0], n[1])) % 360
        yield name, dict(id=key, houses=len(h['runs']), length=round(float(np.linalg.norm(b-a)), 1), eaves=roofs.get(key, {}).get('base'),
                         at=m.round().astype(int).tolist(), look=f'h{key}:{eye[0]:.1f},{eye[1]:.1f},{m[0]:.1f},{m[1]:.1f},2.4,0.02,90',
                         view=f'{lat-eye[1]/111260:.6f},{lon+eye[0]/69060:.6f} heading {heading:.0f}')


if __name__ == '__main__':
    p = argparse.ArgumentParser()
    p.add_argument('names', nargs='*')
    p.add_argument('--streets', action='store_true')
    args = p.parse_args()
    streets = collections.defaultdict(list)
    for name, row in fronts():
        streets[name].append(row)
    if args.streets:
        for name, rows in sorted(streets.items()):
            print(name, sum(r['houses'] for r in rows), 'houses near', np.mean([r['at'] for r in rows], axis=0).round().astype(int).tolist())
    for name in args.names:
        print(name)
        for r in sorted(streets[name], key=lambda r: r['at']):
            print(' ', *(f'{k}={v}' for k, v in r.items()))
