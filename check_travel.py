"""Compare four full-HD direct travel traces in candidate, control, control, candidate order."""
import argparse
import csv
from dataclasses import dataclass
from pathlib import Path
from statistics import median

from check_frames import audit


@dataclass(frozen=True)
class Arrival:
    stop: int
    tiles: int
    cpu: float
    gpu: float
    gap: float


def measure(path):
    audit(path)
    with path.open(newline="") as stream:
        rows = list(csv.DictReader(stream))
    for row in rows:
        if (row["width_px"], row["height_px"], row["map_visible"]) != ("1920", "1080", "false"):
            raise ValueError(f"{path}: expected a full-HD direct tour")
    result = []
    for prev, row in zip(rows, rows[1:]):
        if row["site"] == prev["site"]:
            continue
        def delta(field):
            return int(row[field]) - int(prev[field])
        count = delta("sunlight_immediate")
        if not 0 < count <= 32 or delta("sunlight_hits"):
            raise ValueError(f"{path}: unexpected cache use or tile count at {row['site']}")
        result.append(Arrival(int(row["site"])+1, count,
                              float(row["encode_ms"])-float(row["acquire_ms"]),
                              float(row["gpu_ms"]), float(row["interval_ms"])))
    if [r.stop for r in result] != list(range(2, 27)):
        raise ValueError(f"{path}: incomplete tour")
    return result


def compare(paths):
    if len({p.resolve() for p in paths}) != 4:
        raise ValueError("Supply four distinct runs")
    a, b, c, d = map(measure, paths)
    for group in zip(a, b, c, d):
        if len({r.tiles for r in group}) != 1:
            raise ValueError(f"Different tile counts at stop {group[0].stop}")
    for title, runs in [("control", b+c), ("candidate", a+d)]:
        for label, rows in [("all", runs), ("complete rebuild", [r for r in runs if r.tiles == 32])]:
            if rows:
                print(f"{title} {label}, {len(rows)} arrivals, median CPU {median(r.cpu for r in rows):.2f} ms, "
                      f"median GPU {median(r.gpu for r in rows):.2f} ms, "
                      f"{sum(r.gap>25 for r in rows)} gaps over 25 ms, max {max(r.gap for r in rows):.2f} ms")
    for field in ("cpu", "gpu", "gap"):
        diffs = [(getattr(w, field)+getattr(z, field)-getattr(x, field)-getattr(y, field))/2
                 for w, x, y, z in zip(a, b, c, d)]
        print(f"{field} median change by destination {median(diffs):+.2f} ms, "
              f"largest increase {max(diffs):+.2f} ms at stop {diffs.index(max(diffs))+2}")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("traces", type=Path, nargs=4)
    compare(parser.parse_args().traces)
