"""Find which low parts of divided houses a car could reach, and pave to them.

partition.py and lost_houses.py leave low parts beside two-storey houses. One becomes a garage
only if it is deep and wide enough for a car, its door would face a road, and
a straight strip from the door to the public road or pavement is clear. Other
low walls that face a road get a window. Doors, windows and paving are
estimates. The part's position and height come from the survey.

"beside" in an areas entry places a garage door in the low part of a house that
front_cuts.py divides. That door gets paving too, where the way is clear.
"""
import json
from pathlib import Path

import numpy as np
import shapely as sh

FIRST = 9_630_000_000


def load(name):
    return json.loads(Path(f'{name}.json').read_text())


def strips(margin=.15, blocks=True):
    """Drives to garages in low parts and dormer wings."""
    out = []
    for o in load('split_drives'):
        if o['doors']:
            p, n = np.array(o['p']), np.array(o['n'])
            out.append(sh.LineString([p, p+n*(o['run']+.3)]).buffer(o['width']/2+margin, cap_style='flat'))
    # The paving before the doors that block_doors.py finds.
    if blocks and Path('block_doors.json').exists():
        for o in load('block_doors'):
            if o['apron']:
                a, b = np.array(o['a']), np.array(o['b'])
                u = (b-a)/np.linalg.norm(b-a)
                n = np.array([-u[1], u[0]])
                out.append(sh.Polygon([a+u*.2, b-u*.2, b-u*.2+n*o['apron'], a+u*.2+n*o['apron']]).buffer(margin))
    # Imported here because lea_dormers.py runs later than this file.
    import lea_dormers
    return out+lea_dormers.pads(margin)


def pads(margin=.15):
    """The paved strips, for steps that must leave them clear."""
    import door_paths
    return strips(margin)+door_paths.pads(margin)


def beside(homes):
    """Garage doors that a street view shows beside a house, on its front line."""
    cut = {row['id']: row['parts'][0].get('home') for row in load('annexes')}
    for path in sorted(Path('areas').glob('*.json')):
        for key, entry in json.loads(path.read_text()).items():
            if 'beside' in entry:
                h = cut.get(int(key)) or homes[key]
                a, b = np.array(h['a']), np.array(h['b'])
                u = (b-a)/np.linalg.norm(b-a)
                lo, hi = entry['beside']
                yield int(key), a+u*(lo+hi)/2, np.array([-u[1], u[0]]), hi-lo


def main():
    town, survey, streets, homes, roofs = map(load, ('town', 'survey', 'streets', 'homes', 'roofs'))
    houses = {b['id']: sh.Polygon(b['points']).buffer(0) for b in town['buildings']+survey['buildings']}
    names, solid = list(houses), sh.STRtree(list(houses.values()))
    public = sh.union_all([sh.Polygon(q).buffer(0) for q in streets['road']+streets['walk']])
    lanes = sh.STRtree([sh.LineString(r['points']) for r in town['roads'] if r['width'] >= 3.5])
    # Front paths and drives that are already there, and tree trunks.
    taken = [sh.Point(t[:2]).buffer(.35) for t in survey['trees']+town['trees']]
    # front_cuts.py moves the doors of the houses it divides.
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
            half = 1.36 if h['drives'][j] else .5
            taken.append(sh.LineString([door, door+n*h['runs'][j]]).buffer(half, cap_style='flat'))
    taken = sh.STRtree(taken)
    # annexes.py divides a few of these again, so their walls differ.
    again = {i for row in load('annexes') for i in (row['id'], row['annex'])}
    # garages.py and block_doors.py draw the doors of these.
    again |= {int(k) for k in [*load('yard_garages'), *load('block_garages')]}
    out, used = [], []
    for b in survey['buildings']:
        if not (FIRST < b['id'] < FIRST+100_000 or b.get('host')) or not b.get('low') or str(b['id']) in homes or b['id'] in again:
            continue
        poly = houses[b['id']]
        inside = poly.representative_point()
        ring = np.array(b['points'])
        eave = roofs[str(b['id'])]['base']
        # A two-storey wing beside its house is no garage.
        if b.get('host') and eave >= 4.6:
            continue
        doors, windows = [], []
        for i, (a, c) in enumerate(zip(ring, np.roll(ring, -1, 0))):
            length = np.linalg.norm(c-a)
            if length < 1.6:
                continue
            u = (c-a)/length
            mid = (a+c)/2
            n = np.array([-u[1], u[0]])
            if poly.contains(sh.Point(mid+n*.1)):
                n = -n
            # A wall shared with the house or a neighbour stays plain.
            near = sh.LineString([a+u*.3+n*.05, c-u*.3+n*.05, c-u*.3+n*.6, a+u*.3+n*.6]).convex_hull
            if any(names[k] != b['id'] for k in solid.query(near, predicate='intersects')):
                continue
            view = sh.LineString([mid+n*.2, mid+n*24])
            hits = [view.intersection(lanes.geometries[k]) for k in lanes.query(view, predicate='intersects')]
            if not hits:
                continue
            if any(names[k] != b['id'] for k in solid.query(sh.LineString([mid+n*.2, mid+n*min(h.distance(sh.Point(mid)) for h in hits)]), predicate='intersects')):
                continue
            windows.append((length, i))
            depth = max((q-mid)@-n for q in ring)
            count = 2 if length > 5.2 else 1
            wide = min(length-.4, 2.6*count)
            if wide < 2.2 or length > 7.6 or depth < 4.1 or eave < 2.15:
                continue
            reach = view.intersection(public)
            if reach.is_empty:
                continue
            run = reach.distance(sh.Point(mid))
            if not 1.2 < run < 22:
                continue
            strip = sh.LineString([mid+n*.1, mid+n*(run+.1)]).buffer(wide/2, cap_style='flat')
            if any(names[k] != b['id'] for k in solid.query(strip.buffer(.1), predicate='intersects')):
                continue
            if taken.query(strip, predicate='intersects').size or any(strip.intersects(q) for q in used):
                continue
            doors.append((run, i, count, wide, mid, n, strip))
        if doors:
            run, i, count, wide, mid, n, strip = min(doors, key=lambda d: d[0])
            used.append(strip)
            out.append(dict(id=b['id'], wall=i, doors=count, width=round(wide, 2), run=round(run, 2),
                            p=mid.round(2).tolist(), n=n.round(4).tolist()))
        elif windows:
            length, i = max(windows)
            out.append(dict(id=b['id'], wall=i, doors=0, width=0, run=0,
                            p=((ring[i]+ring[(i+1) % len(ring)])/2).round(2).tolist(), n=[0, 0]))
    for key, p, n, wide in beside(homes):
        reach = sh.LineString([p+n*.2, p+n*22]).intersection(public)
        if reach.is_empty:
            raise ValueError(f'no road in front of the garage beside {key}')
        run = reach.distance(sh.Point(p))
        strip = sh.LineString([p+n*.1, p+n*(run+.1)]).buffer(wide/2, cap_style='flat')
        if solid.query(strip.buffer(-.05), predicate='intersects').size or taken.query(strip, predicate='intersects').size or any(strip.intersects(q) for q in used):
            print('no clear way to the garage beside', key)
            continue
        used.append(strip)
        out.append(dict(id=key, wall=-1, doors=1, width=round(wide, 2), run=round(run, 2), p=p.round(2).tolist(), n=n.round(4).tolist()))
    low = sum(bool(b.get('low')) for b in survey['buildings'])
    print(low, 'low parts,', sum(o['doors'] > 0 for o in out), 'garages with a drive,', sum(o['doors'] == 0 for o in out), 'other walls facing a road')
    Path('split_drives.json').write_text('[\n'+',\n'.join(json.dumps(o) for o in out)+'\n]\n')


if __name__ == '__main__':
    main()
