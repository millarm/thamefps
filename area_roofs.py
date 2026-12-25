"""Fit roofs again where the files in areas/ correct them.

An entry's "ridge" is "along" (parallel to the front), "across" (a gable over
the front), "gabled" (along, with a gable at each end), "pitched" (either, but not flat) or "joined" (see wings.py). "storeys": 2 is for a
house whose low garage or lean-to misled the lidar fit. Its eaves are then at
least 4.65 m up, which leaves room for upstairs windows.

"rise" is an estimated height in metres from eaves to ridge. It is only for
houses built after the lidar was flown, where the grid shows bare ground.

The direction and the number of floors come from a street view. Heights still
come from the lidar. Run this after the last pass of roofs.py, annexes.py and
wings.py. It replaces entries in roofs.json and removes them from wings.json.
"""
import json
from pathlib import Path

import numpy as np
import rasterio
import shapely as sh

import roofs as R
from national_grid import registration

load = lambda f: json.loads(Path(f+'.json').read_text())


def suits(option, ridge, u):
    kind, parts, _ = option
    if kind == 'flat':
        return ridge is None
    if ridge in (None, 'pitched'):
        return True
    # The first two planes rise across the ridge.
    across = parts[0][0][:2]-parts[0][1][:2]
    if kind == 'double':
        return False
    square = abs(across@u)/np.linalg.norm(across)
    if ridge == 'gabled':
        return square < .4 and kind == 'gable'
    return square < .4 if ridge == 'along' else square > .9 and kind == 'gable'


def two_floors(model, data):
    kind, parts, base, rise = model
    if base >= 4.62:
        return model
    if data is None:
        return kind, parts, 5., max(rise, 1.6)
    xy, z, train = data
    xy, z = xy[train], z[train]
    # A garage or lean-to in front should not pull the main roof down.
    high = z > 3.6
    if high.sum() < 8:
        return kind, parts, 4.95, max(rise, 1.6)
    s = R.shape(xy, parts)
    cost = lambda b, r: np.minimum(abs(b+r*s-z), 1.2)[high].mean()
    _, b, r = min((cost(b, r), b, r) for b in np.arange(4.65, 5.66, .1) for r in np.arange(1, 4.1, .1))
    return kind, parts, round(float(b), 3), round(float(r), 3)


def weld(model):
    """Join corners under 3 mm apart, which would draw one fold twice."""
    v = np.array(model['vertices'])
    keep, name = [], {}
    for i in np.argsort(v[:, 2], kind='stable'):
        near = [k for k in keep if np.linalg.norm(v[k]-v[i]) < .003]
        name[int(i)] = near[0] if near else int(i)
        if not near:
            keep.append(int(i))
    if len(keep) == len(v):
        return model
    keep.sort()
    at = lambda i: keep.index(name[i])
    faces = [[at(i) for i in f] for f in zip(*[iter(model['faces'])]*3)]
    edges = [[at(i) for i in e] for e in zip(*[iter(model['edges'])]*2)]
    return {**model, 'vertices': [model['vertices'][i] for i in keep],
            'faces': [i for f in faces if len(set(f)) == 3 for i in f],
            'edges': [i for e in edges if e[0] != e[1] for i in e]}


if __name__ == '__main__':
    town, survey, homes, models, wings = map(load, ('town', 'survey', 'homes', 'roofs', 'wings'))
    R.lon, R.lat = town['origin']
    with rasterio.open('build/ground.tif') as g, rasterio.open('build/surface.tif') as top:
        R.grid, R.surface = top.transform, top.read(1)-g.read(1)
    original, derived = registration(), registration(legacy=True)
    mapped = {b['id'] for b in town['buildings']}
    buildings = {str(b['id']): b for b in town['buildings']+survey['buildings']}
    for f in sorted(Path('areas').glob('*.json')):
        for key, row in json.loads(f.read_text()).items():
            if row.get('ridge') == 'joined' or not row.get('ridge') and not row.get('storeys'):
                continue
            b, h = buildings[key], homes[key]
            poly = sh.Polygon(b['points'])
            u = np.array(h['b'])-h['a']
            u /= np.linalg.norm(u)
            data = R.samples(poly, original if b['id'] in mapped else derived)
            options = [o for o in R.candidates(poly) if suits(o, row.get('ridge'), u)]
            assert options, key
            old = wings.pop(key, None) or models[key]
            if row.get('rise'):
                assert data is not None and np.median(data[1]) < 1, f'{key} has lidar for its roof'
                kind, parts, _ = next((o for o in options if o[0] == 'gable'), options[0])
                model = kind, parts, old['base'], float(row['rise'])
            else:
                model = R.fit(poly, b, data, options)
            if row.get('storeys') == 2:
                model = two_floors(model, data)
            models[key] = weld(R.mesh(poly, model))
            error = [np.nan]*2
            if data is not None:
                error = [np.nanmean(np.minimum(abs(R.mesh_height(data[0], m)-data[1]), 3)) for m in (old, models[key])]
            at = np.mean(b['points'], axis=0).round().astype(int).tolist()
            print(f'{key} {at} {old["kind"]} {old["base"]:.2f} -> {model[0]} {model[2]:.2f}+{model[3]:.2f} error {error[0]:.2f} -> {error[1]:.2f}')
    Path('roofs.json').write_text(json.dumps(models, separators=(',', ':')))
    Path('wings.json').write_text(json.dumps(wings, separators=(',', ':')))
