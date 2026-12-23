"""Blocks of four in Lea Park with dormered wings in front of the main body.

Ten blocks share one design. Averaging the Environment Agency surface over all
of them (2,320 cells) puts the two-storey body 3 m behind the front of the
mapped outline, with eaves near 5.3 m and a ridge near 7.3 m. Two wings about
7.5 m wide stand in front, each under a roof climbing from 2.7 m to the main
eaves, with a level dormer nearly as wide. The gap between them is open.
Six blocks were compared by eye with street views. Which wings have garage
doors or windows, and all colours, are estimates.

survey.py trims the outlines to the main body, homes.py puts the doors beside
the wings, and running this file after approaches.py lays the forecourts.
"""
import json
from pathlib import Path

import numpy as np
import shapely as sh

DEPTH = 3.0
# The mapped front of each block, from one end to the other.
FRONTS = json.loads(Path('lea_fronts.json').read_text())
KEYS = {int(k) for k in FRONTS}
# Wing extents and door positions as distances from the middle of a block.
INNER, OUTER, DOOR = 1.75, 9.35, .9


def trim(buildings):
    """Move the front corners of each outline back to the main body."""
    done = 0
    for b in buildings:
        if b['id'] not in KEYS:
            continue
        a, c = map(np.array, FRONTS[str(b['id'])])
        u = (c-a)/np.linalg.norm(c-a)
        ring = [np.array(p, float) for p in b['points']]
        middle = np.mean(ring, axis=0)
        inward = np.array([-u[1], u[0]])
        if inward@(middle-a) < 0:
            inward = -inward
        moved = 0
        for i, p in enumerate(ring):
            if min(np.hypot(*(p-a)), np.hypot(*(p-c))) < .3:
                ring[i] = p+inward*DEPTH
                moved += 1
        if moved != 2:
            raise SystemExit(f"Lea block {b['id']} moved {moved} corners")
        b['points'] = [p.round(2).tolist() for p in ring]
        done += 1
    print('Lea Park blocks trimmed', done)


def doors(plans, roads):
    """Outer doors stand at the ends of a block and inner ones in the gap."""
    lines = [(sh.LineString(r['points']), r['width']) for r in roads if r['width'] >= 3.5]
    done = 0
    for key in KEYS:
        h = plans.get(key)
        # One block has an address point missing but the same four-house shape.
        if not h or len(h['runs']) not in (3, 4):
            print('Lea block without four houses', key, h and len(h['runs']))
            continue
        a, b = np.array(h['a']), np.array(h['b'])
        length = np.linalg.norm(b-a)
        u = (b-a)/length
        n = np.array([-u[1], u[0]])
        h['splits'] = [round(length*k/4, 3) for k in (1, 2, 3)]
        at = [(length/2-OUTER)/2, length/2-DOOR, length/2+DOOR, length-(length/2-OUTER)/2]
        h['doors'] = [round(x-length*(j+.5)/4, 3) for j, x in enumerate(at)]
        runs = []
        for j, off in enumerate(h['doors']):
            p = a+u*(length*(j+.5)/4+off)
            ray = sh.LineString([p, p+n*22])
            hits = [line.intersection(ray).distance(sh.Point(p))-w/2 for line, w in lines if line.intersects(ray)]
            runs.append(round(min(hits), 2) if hits and min(hits) > 1.8 else 0)
        h['runs'], h['drives'] = runs, [False]*4
        done += 1
    print('Lea Park blocks with doors by their wings', done)


def frame(h):
    a, b = np.array(h['a']), np.array(h['b'])
    length = np.linalg.norm(b-a)
    u = (b-a)/length
    return a, u, np.array([-u[1], u[0]]), length


def pads(margin=.15):
    """Wings and forecourts, for steps that must leave them clear."""
    homes = json.loads(Path('homes.json').read_text())
    out = []
    for o in json.loads(Path('dormers.json').read_text()):
        a, u, n, _ = frame(homes[str(o['id'])])
        for w in o['wings']:
            reach = max(w['ends'])+.2
            c = [a+u*(w['x']-w['half']-margin), a+u*(w['x']+w['half']+margin)]
            out.append(sh.Polygon([c[0], c[1], c[1]+n*reach, c[0]+n*reach]))
    return out


def main():
    import approaches
    homes = json.loads(Path('homes.json').read_text())
    streets = json.loads(Path('streets.json').read_text())
    town, survey = (json.loads(Path(f'{f}.json').read_text()) for f in ('town', 'survey'))
    road = sh.union_all([sh.Polygon(q).buffer(0) for q in streets['road']])
    solid = sh.STRtree([sh.Polygon(b['points']).buffer(0) for b in town['buildings']+survey['buildings']])
    trunks = sh.STRtree([sh.Point(t[:2]).buffer(.4) for t in survey['trees']+town['trees']])
    out = []
    for key in sorted(KEYS):
        h = homes.get(str(key), {})
        if 'doors' not in h:
            continue
        a, u, n, length = frame(h)
        wings = []
        for k, side in enumerate((-1, 1)):
            x, half = length/2+side*(INNER+OUTER)/2, (OUTER-INNER)/2
            p = a+u*x
            runs = [r for r in h['runs'][2*k:2*k+2] if r > DEPTH]
            run = max(runs, default=0)
            ends = [0, 0]
            if run:
                ends = approaches.ends(road, p, u, n, run, 2*half)
                pad = sh.Polygon([p-u*half+n*3.1, p+u*half+n*3.1, p+u*half+n*ends[1], p-u*half+n*ends[0]])
                if min(ends) < DEPTH+1.5 or not pad.is_valid or len(solid.query(pad, predicate='intersects')) or len(trunks.query(pad, predicate='intersects')):
                    print('No room for a forecourt', key, k, ends)
                    ends = [0, 0]
            # An estimate: three wings in four have at least one garage.
            seed = (key//7+k*3) % 4
            garage = [seed != 0, seed == 2] if side < 0 else [seed == 2, seed != 0]
            wings.append(dict(x=round(x, 3), half=round(half, 3), ends=ends, garage=garage if ends[0] else [False, False]))
        out.append(dict(id=key, wings=wings))
    Path('dormers.json').write_text('[\n'+',\n'.join(json.dumps(o) for o in out)+'\n]\n')
    print('Lea Park wings', sum(len(o['wings']) for o in out), 'forecourts', sum(w['ends'][0] > 0 for o in out for w in o['wings']))


if __name__ == '__main__':
    main()
