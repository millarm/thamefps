"""Fit active marked NaPTAN boarding points to the game's left-hand kerbs."""
import argparse
import csv
import json
import math
from pathlib import Path

import numpy as np
import shapely as sh
from national_grid import registration


def fit(source):
    town = json.loads(Path("town.json").read_text())
    streets = json.loads(Path("streets.json").read_text())
    border = sh.Polygon(town["boundary"]).buffer(0)
    transform = registration()
    kerbs = []
    for row, mask in zip(streets["walls"], streets["kerbs"]):
        for a, b, street in zip(row, row[1:], mask):
            if street and math.dist(a, b) > .10:
                kerbs.append(sh.LineString([a, b]))
    tree = sh.STRtree(kerbs)
    walk = sh.STRtree(sh.polygons(np.array(streets["walk"])))
    buildings = sh.STRtree([sh.Polygon(b["points"]) for b in town["buildings"] +
                            json.loads(Path("survey.json").read_text())["buildings"]])
    stops = []
    for row in csv.DictReader(source):
        if (row["Status"], row["BusStopType"], row["StopType"]) != ("active", "MKD", "BCT"):
            continue
        geo = transform.transform(int(row["Easting"]), int(row["Northing"]), direction="INVERSE")
        point = (np.array(geo)-town["origin"])*[69060, -111260]
        if not border.contains(sh.Point(point)):
            continue
        code = row["ATCOCode"]
        if code in ("340000749OPP", "340000749TH"):
            continue  # Both are hand-fitted to the Town Hall pavement.
        angle = "N NE E SE S SW W NW".split().index(row["Bearing"])*math.pi/4
        travel = np.array([math.sin(angle), -math.cos(angle)])
        candidates = []
        for i in tree.query(sh.Point(point).buffer(15)):
            line = kerbs[i]
            # South-positive coordinates. Reversing the ring edge gives
            # the travel direction with the pavement on the bus's left.
            u = np.subtract(*line.coords)/line.length
            if u@travel < .60:
                continue
            left = np.array([u[1], -u[0]])
            pos = line.project(sh.Point(point))
            for shift in (0, -.5, .5, -1, 1, -2, 2):
                k = line.interpolate(np.clip(pos+shift, 0, line.length))
                # The council photo places the Health Centre pole beside
                # the seat, on the back edge of the footway.
                setback = 1.30 if code == "340001619OUT" else .45
                pole = np.array(k.coords[0])+setback*left
                if not border.contains(sh.Point(pole)) or buildings.query(sh.Point(pole).buffer(.48)).size:
                    continue
                if not all(walk.query(sh.Point(pole+d*left), predicate="intersects").size for d in (0,.72 if setback<1 else -.72)):
                    continue
                error = np.linalg.norm(pole-point)
                candidates.append((error+2*(1-u@travel), error, pole, u))
        if not candidates:
            raise ValueError(f"No matching kerb for {code}")
        _, error, pole, u = min(candidates, key=lambda x: (x[0], *x[2]))
        print(code, row["CommonName"], row["Bearing"], pole.round(2), round(error, 2))
        stops.append(dict(code=code, name=row["CommonName"], source=point.round(3).tolist(),
                          p=pole.round(3).tolist(), axis=u.round(6).tolist()))
    return sorted(stops, key=lambda stop: stop["code"])


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("csv", type=Path)
    args = parser.parse_args()
    with args.csv.open(encoding="utf-8-sig", newline="") as src:
        stops = fit(src)
    assert len(stops) == len({s['code'] for s in stops}) == 31
    Path("stops.json").write_text(json.dumps(stops, indent=2)+"\n")
