"""Compare crown disks with likely vegetation in OS woodland, including clearings."""
import json
from pathlib import Path
import numpy as np
import shapely as sh
from woodland import outlines, returns, exclusions


def check():
    town = json.loads(Path('town.json').read_text())
    survey = json.loads(Path('survey.json').read_text())
    lon, lat = town['origin']
    areas, woodland, to_os = outlines(town)
    _, target, grid = returns()
    extra = np.array(json.loads(Path('woodland.json').read_text()))
    centres = sh.points(extra[:, :2])
    assert sh.contains(woodland, centres).all()
    assert not exclusions(town, survey).query(centres, predicate='intersects').size
    assert np.all((extra[:,2] >= 3.2) & (extra[:,2] <= 31) & (extra[:,3] <= 5.7))
    trees = np.array(survey['trees'])[:, :2]
    radii = np.array(survey['radii'])
    crowns = sh.buffer(sh.points(trees), radii)
    canopy = sh.union_all(crowns[sh.intersects(woodland, crowns)])
    print(f'{len(areas)} clipped woodland features, {woodland.area:.0f} m², '
          f'{canopy.intersection(woodland).area/woodland.area:.1%} under fitted crown disks')

    original = canopy
    canopy = sh.union_all([original, *sh.buffer(centres, extra[:,3])])
    print(f'{len(extra)} additional clusters, {canopy.intersection(woodland).area/woodland.area:.1%} combined cover')
    sh.prepare(original)
    old = spill = new_spill = 0
    sh.prepare(canopy)
    missed = []
    for patch in areas:
        l, t, r, b = patch.bounds
        gy, gx = np.mgrid[np.floor(t):np.ceil(b), np.floor(l):np.ceil(r)] + 0.5
        inside = sh.contains_xy(patch, gx, gy)
        xx, yy = gx[inside], gy[inside]
        e, n = to_os.transform(lon+xx/69060, lat-yy/111260)
        u, v = ~grid * (e, n)
        hits = target[v.astype(int), u.astype(int)]
        before = sh.contains_xy(original, xx, yy)
        after = sh.contains_xy(canopy, xx, yy)
        old += (hits & ~before).sum()
        spill += (~hits & before).sum()
        new_spill += (~hits & after).sum()
        absent = hits & ~after
        missed.append((int(absent.sum()), int(hits.sum()), tuple(round(x) for x in patch.bounds)))
    total = sum(row[1] for row in missed)
    missing = sum(row[0] for row in missed)
    print(f'{missing} of {total} candidate vegetation samples outside disks, recall {1-missing/total:.1%}')
    print(f'New candidate hits {old-missing}, additional non-candidate samples {new_spill-spill}')
    print(f'Intersection over union {(total-old)/(total+spill):.1%} to {(total-missing)/(total+new_spill):.1%}')
    assert (old-missing) > 4*(new_spill-spill) and missing < old*.8
    for count, samples, bounds in sorted(missed, reverse=True)[:5]:
        print(f'{count} of {samples} outside disks in local bounds {bounds}')


if __name__ == '__main__':
    check()
