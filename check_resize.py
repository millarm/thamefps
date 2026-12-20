"""Audit stepped and continuous live-profile window changes independently of AppKit."""
import argparse
import csv
from pathlib import Path
from statistics import median

from check_frames import audit


def check(path, sweep):
    audit(path)
    with path.open(newline="") as stream:
        rows = list(csv.DictReader(stream))
    scale = int(rows[0]["width_px"]) / 1200
    if scale <= 0:
        raise ValueError(f"{path}: invalid initial resolution")
    last_tick = 0
    last_size = None
    changes, drag = [], []
    for i, row in enumerate(rows):
        tick = int(row["resize_tick"])
        size = int(row["width_px"]), int(row["height_px"])
        expected = 1200, 720
        if sweep:
            if not last_tick <= tick <= 120 or (tick == 0) != (i < 28):
                raise ValueError(f"{path}: unexpected resize tick {tick} at frame {i}")
            k = 30 - abs(30 - tick % 60)
            expected = 1200 - 10*k, 720 - 5*k
            if tick > last_tick:
                drag.append((tick, tick-last_tick, float(row["interval_ms"])))
        elif tick:
            raise ValueError(f"{path}: sweep during stepped test at frame {i}")
        elif i >= 28:
            k = (min(18, i//28)-1) % 4
            expected = 854 + 80*k, 560 + 44*k
        pixels = tuple(int(d*scale + 0.5) for d in expected)
        if pixels != size:
            raise ValueError(f"{path}: frame {i} expected {pixels}, received {size}")
        if last_size and last_size != size:
            changes.append(float(row["interval_ms"]))
        last_tick, last_size = tick, size

    if sweep:
        if last_tick != 120:
            raise ValueError(f"{path}: incomplete sweep")
        counts = [sum(start < tick < start+30 for tick, _, _ in drag)
                  for start in range(0, 120, 30)]
        if min(counts) < 2:
            raise ValueError(f"{path}: insufficient intermediate frames on each leg {counts}")
        print(f"  sweep interior frames per leg {counts}, largest tick step {max(d for _, d, _ in drag)}")
        end = next(i for i, row in enumerate(rows) if row["resize_tick"] == "120")
        duration = float(rows[end]["presented_s"]) - float(rows[27]["presented_s"])
        print(f"  during sweep: {(end-27)/duration:.2f} fps, {duration:.2f} s")
    elif len(changes) != 18:
        raise ValueError(f"{path}: expected 18 changes, received {len(changes)}")
    print(f"  {len(changes)} size changes at {scale:g}×, display interval at change"
          f" (ms): median {median(changes):.2f}, max {max(changes):.2f}")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("trace", type=Path)
    parser.add_argument("--sweep", action="store_true", help="expect --resize-sweep instead of --resize-test")
    args = parser.parse_args()
    check(args.trace, args.sweep)
