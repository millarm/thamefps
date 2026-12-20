"""Audit native live profiles using the drawable's presentation clock."""
import csv
import math
import statistics
import sys
from pathlib import Path


def check_motion(path, rows):
    """Compare fixed and rendered turns using the same trace and display clock."""
    if "camera_yaw_rad" not in rows[0]:
        return  # Historical timing-only traces.
    to_gpu, to_display, notifications = [], [], []
    raw, camera, fixed_display, view_display = [], [], [], []
    sites = set()
    for i, row in enumerate(rows):
        gpu = float(row["gpu_end_s"])
        present = float(row["presented_s"])
        notified = float(row["notified_s"])
        sample = float(row["draw_s"]) + float(row["acquire_ms"])/1000
        if not sample <= gpu <= present <= notified:
            raise ValueError(f"{path}: inconsistent GPU or callback timestamp at {i}")
        to_gpu.append(1000*(gpu-sample))
        to_display.append(1000*(present-gpu))
        notifications.append(1000*(notified-present))
        site = int(row["site"])
        if site < 0:
            continue
        sites.add(site)
        if not i or site != int(rows[i-1]["site"]):
            continue
        # The tour holds the same horizontal input for 360° in 2.4 s.
        # Physics caps catch-up after a stall. Do not mask the stall when
        # measuring what appeared on the display.
        goal = 150*min(.25, float(row["sample_interval_ms"])/1000)
        shown = 150*float(row["interval_ms"])/1000
        for key, sampled_errors, screen_errors in [
                ("fixed_yaw_rad", raw, fixed_display), ("camera_yaw_rad", camera, view_display)]:
            delta = float(rows[i-1][key]) - float(row[key])
            angle = math.degrees(math.remainder(delta, 2*math.pi))
            if not math.isfinite(angle):
                raise ValueError(f"{path}: invalid angle at {i}")
            sampled_errors.append(abs(angle-goal))
            screen_errors.append(abs(angle-shown))
    print("  medians (ms) " + ", ".join(f"{name} {statistics.median(data):.2f}" for name, data in
          [("sample to GPU end", to_gpu), ("GPU end to presentation", to_display),
           ("presentation to notification", notifications)]))
    if sites:
        if sites != set(range(16)) or len(camera) < 100:
            raise ValueError(f"{path}: incomplete tour")
        def rms(errors):
            return math.sqrt(statistics.mean(x*x for x in errors))
        print(f"  {len(camera)} steady turn steps, RMS error (degrees) fixed to camera"
              f" at sampling {rms(raw):.5f} to {rms(camera):.5f},"
              f" at presentation {rms(fixed_display):.5f} to {rms(view_display):.5f}")
        if max(camera) > .001:
            raise ValueError(f"{path}: camera failed to follow sampled turn, peak {max(camera):.5f}°")


def audit(path):
    with path.open(newline="") as stream:
        rows = list(csv.DictReader(stream))
    if len(rows) < 100:
        raise ValueError(f"{path}: incomplete run")
    response, intervals, cadence = [], [], []
    previous_present = previous_sample = previous_maps = None
    refresh, reuse = [], []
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
        maps = int(row["sunlight_updates"])
        if i:
            if not 0 <= maps - previous_maps <= 2:
                raise ValueError(f"{path}: inconsistent sunlight updates at {i}")
            intervals.append(1000 * (present-previous_present))
            cadence.append(1000 * (sample-previous_sample))
            group = refresh if maps != previous_maps else reuse
            group.append(intervals[-1])
            if min(intervals[-1], cadence[-1]) <= 0:
                raise ValueError(f"{path}: out-of-order frame at {i}")
        checks["interval_ms"] = intervals[-1] if i else 0
        checks["sample_interval_ms"] = cadence[-1] if i else 0
        for key, value in checks.items():
            if not math.isclose(value, float(row[key]), abs_tol=0.001):
                raise ValueError(f"{path}: inconsistent {key} at {i}")
        previous_present, previous_sample, previous_maps = present, sample, maps
    fps = 1000 / statistics.mean(intervals)
    print(f"{path}: {len(rows)} frames, {fps:.2f} fps, {sum(x>25 for x in intervals)} intervals over 25 ms")
    for label, group in [("redraw", refresh), ("reuse", reuse)]:
        if group:
            print(f"  sunlight {label}: {len(group)} intervals, median {statistics.median(group):.2f} ms, "
                  f"max {max(group):.2f} ms, {sum(x>25 for x in group)} over 25 ms")
    for name, values in [("sample to present", response), ("sample interval", cadence)]:
        values.sort()
        n = len(values)
        print(f"  {name} (ms): median {values[n//2]:.2f}, p95 {values[95*n//100]:.2f}, max {values[-1]:.2f}")

    check_motion(path, rows)


if __name__ == "__main__":
    for name in sys.argv[1:] or ["build/live.csv", "build/tour.csv"]:
        audit(Path(name))
