"""Check the six postbox models against the local extract and native test output."""
import argparse
import json
import re
import xml.etree.ElementTree as ET
from pathlib import Path

import numpy as np
from shapely.geometry import Point, Polygon
from check_windows import read


def locations(log):
    town = json.loads(Path("town.json").read_text())
    lon, lat = town["origin"]
    boundary = Polygon(town["boundary"])
    boxes = {}
    for node in ET.parse("thame.osm").findall("node"):
        tags = {t.get("k"): t.get("v") for t in node.findall("tag")}
        if tags.get("amenity") != "post_box":
            continue
        p = ((float(node.get("lon"))-lon)*69060, (lat-float(node.get("lat")))*111260)
        if boundary.contains(Point(p)):
            boxes[int(node.get("id"))] = p
    print(len(boxes), "mapped boxes in the playable boundary")
    matches = re.findall(r"^Postbox (\w+) SIMD2<Double>\(([^,]+), ([^)]+)\) cap (\S+) approach true$", log, re.M)
    assert len(matches) == 6 and len({m[0] for m in matches}) == 6
    centres = {}
    for name, x, z, h in matches:
        assert abs(float(h)-(1.38 if name == "sorting" else 1.63)) < .003
        centres[name] = np.array([float(x), float(z)])
        assert boundary.contains(Point(centres[name]))
    for name, node in {"upper":1394735919, "brook":491471339, "sorting":1394735909,
                       "victoria":488787533, "wellington":1394735922}.items():
        offset = np.linalg.norm(centres[name]-boxes[node])
        print(name, "offset from OSM", round(offset, 3), "m")
        assert offset < (.52 if name == "sorting" else .008)
    # This position is relative to the modelled shop, not an OSM postbox.
    photo = np.array([(-.978664-lon)*69060, (lat-51.747503)*111260])
    print("High Street offset from PostboxMap pin", round(np.linalg.norm(centres["high"]-photo), 2), "m")
    return centres


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("log", type=Path)
    args = parser.parse_args()
    sites = locations(args.log.read_text())
    # Confirm that the regenerated pavement is continuous under both boxes.
    walk = json.loads(Path("streets.json").read_text())["walk"]
    from shapely import union_all
    for name in ("upper", "brook"):
        x, z = sites[name]
        nearby = [Polygon(t) for t in walk if any(abs(u-x)<20 and abs(v-z)<20 for u, v in t)]
        assert union_all(nearby).covers(Point(x, z).buffer(.70)), name

    for name in sites:
        red, green, blue = read(f"build/postbox-{name}.png")
        assert red.shape == (896, 896)
        if name == "sorting":
            # A dark aperture on each side with a solid divider between.
            for y in range(390, 408, 2):
                cuts = np.flatnonzero(np.diff((red[y, 200:705] < 25).astype(int)))+200
                assert len(cuts) == 4 and np.max(np.abs(cuts-[260,390,490,630])) < 4
            assert np.median(green[490:610,320:575]) < 45, "Glazing over letter doors"
            continue
        # The same lens and distance should distinguish 39 and 49 cm barrels.
        paint = (red > 65) & (red > 1.8*green)
        width = paint[554,300:590].sum()
        expected = 203 if name in ("victoria", "wellington") else 162
        assert abs(width-expected) < 6, (name, width)
        assert np.median(red[313:329,405:474]) < 21, "Missing slot"
        assert np.median(green[393:447,419:453]) > 100, "Missing notice"
        assert np.median(red[757:775,410:475]) < 47, "Missing black base"
        assert (paint[705,410:475].mean() > .8) == (name == "upper")
        print(name, "painted width", width, "pixels")
    print("Verified five pillars, two paved approaches and both sorting office slots")
