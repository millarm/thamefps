"""Lead a garden path to front doors that do not face a road squarely.

homes.py paves straight out from a door, and gives up where no road lies ahead.
That left the houses round the end of a close, and beside footpaths, with grass
up to the step. Here the path leaves the door, turns once and takes the shortest
clear way to a road, pavement or footpath. The routes are estimates. Run this
after homes.py, front_cuts.py, split_drives.py and approaches.py.
"""
import json
from pathlib import Path

import numpy as np
import shapely as sh

WIDTH, LONGEST = .97, 24


def load(name):
    return json.loads(Path(f'{name}.json').read_text())


def pads(margin=.15):
    """The paved strips, for steps that must leave them clear."""
    return [sh.LineString(o['points']).buffer(WIDTH/2+margin) for o in load('door_paths')]


def main():
    import split_drives
    town, survey, streets, homes = map(load, ('town', 'survey', 'streets', 'homes'))
    buildings = [sh.Polygon(b['points']).buffer(0) for b in town['buildings']+survey['buildings']]
    solid = buildings+[sh.Polygon(q).buffer(0) for q in load('modelled')]
    solid += [sh.Point(t[:2]).buffer(.7) for t in survey['trees']+town['trees']]
    solid += [sh.Point(t[:2]).buffer(.7) for n in ('verges', 'park_hedges', 'scrub') for t in load(n)]
    solid += [sh.Point(t['p']).buffer(.6) for t in load('lamps')+load('stops')]
    solid += [sh.LineString([w['a'], w['b']]).buffer(.25) for w in load('garden_walls')]
    solid += split_drives.strips()
    tree = sh.STRtree(solid)
    footways = [sh.LineString(r['points']).buffer(r['width']/2) for r in town['roads'] if r['width'] < 3.5 and len(r['points']) > 1]
    public = sh.union_all([sh.Polygon(q).buffer(0) for q in streets['road']+streets['walk']]+footways)
    sh.prepare(public)
    edge = public.boundary
    spots = sh.get_coordinates(sh.line_interpolate_point(edge, np.arange(0, edge.length, .6)))
    cut = {str(row['id']): row['parts'][0].get('home') for row in load('annexes')}
    # Flats that are entered from another side.
    shut = {k for f in Path('areas').glob('*.json') for k, e in json.loads(f.read_text()).items() if e.get('doorless')}
    out, bare = [], 0
    for key, h in homes.items():
        if key in shut:
            continue
        h = cut.get(key) or h
        a, b = np.array(h['a']), np.array(h['b'])
        length = np.linalg.norm(b-a)
        u = (b-a)/length
        n = np.array([-u[1], u[0]])
        limits = [0, *h['splits'], length]
        for j, (lo, hi) in enumerate(zip(limits, limits[1:])):
            if h['runs'][j] != 0:
                continue
            side = 1 if (int(key)+j) % 2 == 0 else -1
            door = a+u*((lo+hi)/2+(h['doors'][j] if 'doors' in h else h.get('door', side*min((hi-lo)*.263, 2.4))))
            if public.distance(sh.Point(door+n*.3)) < .6:
                continue
            near = spots[np.hypot(*(spots-door).T) < LONGEST]
            near = near[(near-door)@n > .4]
            best = None
            for k in (1.2, 2, 3, 4.5, 6.5, 9):
                corner = door+n*k
                far = np.hypot(*(near-corner).T)
                for i in np.argsort(far)[:60:4]:
                    total = k+far[i]
                    if total > LONGEST or best and total >= best[0]:
                        break
                    way = near[i]-corner
                    # No turning back towards the wall.
                    if way@n < -.35*far[i]:
                        continue
                    strip = sh.LineString([door+n*.12, corner, near[i]]).buffer(WIDTH/2, cap_style='flat', join_style='mitre')
                    if not tree.query(strip, predicate='intersects').size:
                        best = total, [door+n*.02, corner, near[i]+way/max(far[i], .1)*.05]
            if best:
                out.append(dict(id=int(key), points=[np.round(p, 2).tolist() for p in best[1]]))
            else:
                bare += 1
    print(len(out), 'bent paths,', bare, 'doors still without one, longest', round(max(sh.LineString(o['points']).length for o in out), 1), 'm')
    Path('door_paths.json').write_text('[\n'+',\n'.join(json.dumps(o) for o in out)+'\n]\n')


if __name__ == '__main__':
    main()
