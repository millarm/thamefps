"""Audit Southern Road Recreation Ground against the extract and rendered views."""
import json
import re
import xml.etree.ElementTree as ET
from pathlib import Path

import numpy as np
from check_windows import read


def mapping():
    town = json.loads(Path('town.json').read_text())
    grass = [r['points'] for r in town['roads'] if r.get('grass')]
    assert len(grass) == 5
    source = Path('Recreation.swift').read_text().split('static let levels')[0]
    coordinates = re.findall(r'P\(([-.\d]+),([-.\d]+)\)', source)
    points = np.array(coordinates, dtype=float)
    rails = points[:12].reshape(6, 2, 2)
    length = np.linalg.norm(rails[:, 1]-rails[:, 0], axis=1).sum()
    assert abs(length-283.378) < 0.001
    if not Path('thame.osm').exists():
        print('Original extract unavailable, skipping coordinate comparison')
        return
    osm = ET.parse('thame.osm')
    lon, lat = town['origin']
    nodes = {n.get('id'): [round((float(n.get('lon'))-lon)*69060, 2),
                           round((lat-float(n.get('lat')))*111260, 2)]
             for n in osm.findall('node')}
    ways = {int(w.get('id')): [nodes[n.get('ref')] for n in w.findall('nd')]
            for w in osm.findall('way')}
    np.testing.assert_equal(rails, [ways[i] for i in (587863726, 587863728, 587863730,
                                                     587863731, 587863723, 587863729)])
    furniture = [2690, 2693, 2453, 2705, 2684, 2691, 2695, 2706, 2692, 2703]
    np.testing.assert_equal(np.concatenate([points[12:20:2], points[20:]]),
                            [nodes['561508'+str(i)] for i in furniture])
    assert sorted(grass) == sorted(ways[i] for i in range(1550141122, 1550141127))
    print('Matched five grass ways, six fence lines and ten pieces of street furniture')


def views():
    field = read('build/rec-field.png')
    r, g, b = field[:, 550:750]
    assert np.mean((g > r+7) & (g > b+12)) > 0.97
    for name in ('north', 'south'):
        image = read('build/rec-'+name+'.png')
        assert image.shape == (3, 800, 1200)
        assert np.sum(image[1, 350:550] < 55) > 20000
    print('Verified grass across the foreground and visible ironwork at both gates')


if __name__ == '__main__':
    mapping()
    views()
