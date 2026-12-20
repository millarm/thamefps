"""Audit native live profiles using the drawable's presentation clock."""
import csv
import math
import statistics
import sys
from pathlib import Path


def audit(path):
    with path.open(newline="") as stream:
        rows = list(csv.DictReader(stream))
    if len(rows) < 100:
        raise ValueError(f"{path}: incomplete run")
    response, intervals, cadence = [], [], []
    previous_present = previous_sample = None
    for i, row in enumerate(rows):
        if int(row["frame"]) != i or row["callback"] != "true" or row["error"] != "false":
            raise ValueError(f"{path}: missing or failed callback at {i}")
        draw = float(row["draw_s"])
        sample = draw + float(row["acquire_ms"]) / 1000
        present = float(row["presented_s"])
        if not (0 <= draw <= sample < present and math.isfinite(present)):
            raise ValueError(f"{path}: invalid or skipped presentation at {i}")
        delay = 1000 * (present - sample)
        response.append(delay)
        checks = {"sample_to_present_ms": delay, "draw_to_present_ms": 1000 * (present-draw)}
        if i:
            intervals.append(1000 * (present-previous_present))
            cadence.append(1000 * (sample-previous_sample))
            if min(intervals[-1], cadence[-1]) <= 0:
                raise ValueError(f"{path}: out-of-order frame at {i}")
        checks["interval_ms"] = intervals[-1] if i else 0
        checks["sample_interval_ms"] = cadence[-1] if i else 0
        for key, value in checks.items():
            if not math.isclose(value, float(row[key]), abs_tol=0.001):
                raise ValueError(f"{path}: inconsistent {key} at {i}")
        previous_present, previous_sample = present, sample
    fps = 1000 / statistics.mean(intervals)
    print(f"{path}: {len(rows)} frames, {fps:.2f} fps, {sum(x>25 for x in intervals)} intervals over 25 ms")
    for name, values in [("sample to present", response), ("sample interval", cadence)]:
        values.sort()
        n = len(values)
        print(f"  {name} (ms): median {values[n//2]:.2f}, p95 {values[95*n//100]:.2f}, max {values[-1]:.2f}")


if __name__ == "__main__":
    for name in sys.argv[1:] or ["build/live.csv", "build/tour.csv"]:
        audit(Path(name))
