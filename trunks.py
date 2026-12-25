"""Root trees beside a front path or drive rather than in the middle of it.

The surface survey shows the top of a crown. The trunk can stand a metre or so
from there. Where a crown's middle lies over a front path or drive, this moves
the foot of the trunk to the nearer clear edge. The crown stays where it was
measured, so the trunk leans. Run it after door_paths.py.
"""
import json
from pathlib import Path

import numpy as np
import shapely as sh

ROOM, REACH = .28, 1.75


def load(name):
    return json.loads(Path(f'{name}.json').read_text())


def paving(public):
    """Each paved strip as a middle line and a width."""
    homes = load('homes')
    cut = {str(row['id']): row['parts'][0].get('home') for row in load('annexes')}
    for key, h in homes.items():
        h = cut.get(key) or h
        a, b = np.array(h['a']), np.array(h['b'])
        length = np.linalg.norm(b-a)
        u = (b-a)/length
        n = np.array([-u[1], u[0]])
        limits = [0, *h['splits'], length]
        for j, (lo, hi) in enumerate(zip(limits, limits[1:])):
            if h['runs'][j] <= 1.8:
                continue
            side = 1 if (int(key)+j) % 2 == 0 else -1
            door = a+u*((lo+hi)/2+(h['doors'][j] if 'doors' in h else h.get('door', side*min((hi-lo)*.263, 2.4))))
            yield [door, door+n*h['runs'][j]], 2.72 if h['drives'][j] else .97
    for o in load('door_paths'):
        yield o['points'], o.get('width', .97)
    for o in load('split_drives'):
        if o['doors']:
            p, n = np.array(o['p']), np.array(o['n'])
            yield [p, p+n*(o['run']+.3)], o['width']
    # The area files pave these themselves, straight out to the road.
    for g in load('garage_doors'):
        if g['paved']:
            p, n = np.array(g['p']), np.array(g['n'])
            way = sh.LineString([p, p+n*17]).intersection(public)
            if not way.is_empty:
                yield [p, p+n*way.distance(sh.Point(p))], g['width']+.2


def main():
    town, survey, streets = map(load, ('town', 'survey', 'streets'))
    public = sh.union_all([sh.Polygon(q).buffer(0) for q in streets['road']+streets['walk']])
    strips = [(sh.LineString(p), w) for p, w in paving(public)]
    paved = [line.buffer(w/2, cap_style='flat', join_style='mitre') for line, w in strips]
    tree = sh.STRtree(paved)
    walls = sh.STRtree([sh.Polygon(b['points']).buffer(0) for b in town['buildings']+survey['buildings']])
    sh.prepare(public)

    def clear(p, room):
        q = sh.Point(p)
        return (not len(tree.query(q.buffer(room), predicate='intersects')) and not public.dwithin(q, room)
                and not len(walls.query(q.buffer(.45), predicate='intersects')))

    out, stuck = [], []
    for t in survey['trees']+town['trees']:
        p = np.array(t[:2])
        if not len(tree.query(sh.Point(p), predicate='intersects')):
            continue
        spots = [p+r*np.array([np.cos(q), np.sin(q)]) for r in np.arange(.1, REACH, .05) for q in np.arange(0, 2*np.pi, np.pi/16)]
        spot = next((q for q in spots if clear(q, ROOM)), None)
        if spot is None:
            stuck.append(np.round(p, 1).tolist())
        else:
            out.append([*map(float, p), *np.round(spot, 2).tolist()])
    move = [np.hypot(r[2]-r[0], r[3]-r[1]) for r in out]
    print(len(out), 'trunks beside paving, moved by a median of', round(float(np.median(move)), 2), 'and at most', round(max(move), 2), 'm; left', stuck)
    Path('trunks.json').write_text('[\n'+',\n'.join(json.dumps(r) for r in out)+'\n]\n')


if __name__ == '__main__':
    main()
