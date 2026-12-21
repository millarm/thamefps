"""Verify Cuttle Brook panel positions and marker projections in the live geometry."""
import argparse
from pathlib import Path
import re
import xml.etree.ElementTree as ET

import numpy as np
from check_windows import read, load


def check(log):
    town = load('town')
    lon, lat = town['origin']
    source = {}
    for node in ET.parse("thame.osm").iter("node"):
        tags = {t.get("k"): t.get("v") for t in node.findall("tag")}
        if tags.get("information") == "map" and "Cuttle Brook" in tags.get("name", ""):
            source[node.get("id")] = np.array([(float(node.get('lon'))-lon)*69060,
                                                (lat-float(node.get('lat')))*111260])
    sites = {code: np.array([float(x), float(z)]) for code, x, z in
             re.findall(r'Reserve board (\d+) SIMD2<Double>\(([-.\d]+), ([-.\d]+)\) approach true', log)}
    assert len(source) == 3 and sites.keys() == source.keys()
    # The 36-degree vertical lens looks along the board normal, with
    # 1.53 m to the posts and 47 mm from there to the printed plane.
    px = 480 / np.tan(np.deg2rad(18)) / (1.53-.047) * 1.188 / 1440
    for code, p in sites.items():
        shift = np.linalg.norm(p-source[code])
        assert shift < (.361 if code == "5592539848" else .001)
        r, g, b = read(f'build/brook-{code}-plan.png')
        assert r.shape == (960,1440)
        red = (r > g*2.35) & (r > b*1.95) & (g < 105) & (r > 85)
        y, x = np.where(red[:, 138:810])
        assert 410 < len(x) < 595
        observed = np.array([np.median(x)+138, np.median(y)])
        expected = np.array([719.5,479.5]) + (source[code]+[215,-126])*px
        error = np.linalg.norm(observed-expected)
        assert error < 1.6, (observed, expected)
        # Measure the printed 100 m scale independently of the marker.
        bar = g[811:821, 160:280] < 105
        width = bar.sum(axis=1).max()
        assert abs(width-px*100) < 3, width
        r, g, b = read(f'build/brook-{code}.png')
        # Sample only the pale paper at lower right. The printed meadow
        # and the lawn visible between the posts are both intentionally green.
        leaves = ((g-r > 12) & (g-b > 20))[455:481,750:844].mean()
        assert leaves < .03, (code, leaves)
        print(code, 'offset m, pin error px, scale px, green fraction',
              round(shift,3), round(error,2), width, round(leaves,3))


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("log", type=Path)
    check(parser.parse_args().log.read_text())
