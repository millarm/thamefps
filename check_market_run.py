"""Verify the Cornmarket loop, playable cover and native HUD captures."""
import json
from pathlib import Path

import numpy as np
import shapely as sh

from check_incoming import contrast
from check_windows import read


def route():
    town = json.loads(Path('town.json').read_text())
    line = np.array(json.loads(Path('build/courses.json').read_text())['Cornmarket'])
    road = sh.union_all([sh.LineString(r['points']) for r in town['roads']
                         if r.get('name') == 'Cornmarket'])
    assert line.shape == (11, 2)
    assert sh.Polygon(town['boundary']).buffer(0).contains(sh.LineString(line))
    assert round(sh.LineString(line).length) == 127
    # The first and last legs cross the terrace apron. Sample the road
    # portions between stations, including the turn to the near lane.
    for leg, limit in [(line[1:6], .8), (line[5:10], 2.1)]:
        path = sh.segmentize(sh.LineString(leg), .25)
        offsets = sh.distance(sh.points(sh.get_coordinates(path)), road)
        print('Road samples', len(offsets), 'maximum centreline distance (m)', round(offsets.max(), 3))
        assert offsets.max() < limit
    # The middle three return legs must occupy the opposite side.
    outbound = sh.LineString(line[1:6])
    inbound = sh.LineString(line[6:10])
    assert outbound.distance(inbound) > 1.5


def frames():
    contrast('market-cover-duck')
    for stage in ['cover-stand', 'cover-duck', 'cover-rise', 'run-bakery', 'run-return', 'run-pub']:
        r, g, b = read('build/market-'+stage+'.png')
        assert r.shape == (576, 1024)
        cyan = (r < 155) & (g > 215) & (b > 210)
        orange = (r > 195) & (g > 62) & (g < 162) & (b < 105)
        cover = cyan[215:233, 460:564].sum()
        blocked = orange[308:329, 460:564].sum()
        target = orange[252:325, 470:554].sum()
        print(stage, 'cover text', cover, 'orange centre pixels', target)
        if stage == 'cover-duck':
            assert cover > 100 and blocked > 185
        else:
            assert cover < 15 and target > 40
            if stage.startswith('cover-'):
                assert blocked < 40


if __name__ == '__main__':
    route()
    frames()
