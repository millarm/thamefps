"""Audit the playable perimeter against the original local thame.osm extract."""
from collections import defaultdict
import json
from pathlib import Path
import xml.etree.ElementTree as ET

from shapely.geometry import LineString, Polygon

town = json.loads(Path("town.json").read_text())
ring = list(map(tuple, town["boundary"]))
area = Polygon(ring)
assert area.is_valid and area.exterior.is_ccw
assert len(ring) == 254 and town["closure"] == [171, 238]
southwest = range(*town["closure"])
lon, lat = town["origin"]
osm = ET.parse("thame.osm")
nodes = {n.get("id"): (round((float(n.get("lon")) - lon) * 69060, 2),
                       round((lat - float(n.get("lat"))) * 111260, 2))
         for n in osm.findall("node")}
ways = defaultdict(set)
for way in osm.findall("way"):
    points = [nodes[n.get("ref")] for n in way.findall("nd")]
    tags = {t.get("k"): t.get("v") for t in way.findall("tag")}
    for a, b in zip(points, points[1:]):
        ways[frozenset((a, b))].add(tags.get("highway"))
    if "building" in tags and len(points) >= 4 and points[0] == points[-1]:
        assert not area.boundary.intersects(Polygon(points).buffer(0)), way.get("id")

# Manually reviewed joins between different mapped features, in traversal order.
expected = {
    188: ((208.02, 795.18), (165.02, 797.55)),
    191: ((88.68, 774.59), (72.62, 760.17)),
    204: ((-35.88, 622.0), (-39.06, 607.23)),
    225: ((-896.09, 453.06), (-899.96, 447.18)),
    229: ((-1330.05, 382.66), (-1335.05, 398.23)),
    231: ((-1408.87, 393.53), (-1415.86, 377.5)),
}
joins = {}
assert set(ring) <= set(nodes.values())
for i, (a, b) in enumerate(zip(ring, ring[1:] + ring[:1])):
    features = ways[frozenset((a, b))]
    if i not in southwest:
        assert features & {"trunk", "primary", "secondary"}, (i, features)
    elif not features:
        joins[i] = (a, b)
assert joins == expected, joins
survey = json.loads(Path("survey.json").read_text())
crescent = json.loads(Path("crescent.json").read_text())
buildings = town["buildings"] + survey["buildings"] + crescent["blocks"] + [crescent["pavilion"]]
for building in buildings:
    assert area.covers(Polygon(building["points"]).buffer(0)), building["id"]
print(f"{area.area:,.0f} m², {area.length:,.1f} m perimeter, {len(buildings)} footprints inside")
print(f"{len(ring)-len(joins)} mapped segments, {len(joins)} joins totalling "
      f"{sum(LineString(s).length for s in joins.values()):.1f} m")
courses = Path("build/courses.json")
if courses.exists():
    for name, points in json.loads(courses.read_text()).items():
        line = LineString(points)
        assert area.contains(line), name
        print(f"{name} has {line.distance(area.boundary):.1f} m minimum boundary clearance")
