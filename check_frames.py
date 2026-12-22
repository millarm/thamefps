"""Audit native live profiles using the drawable's presentation clock."""
from bisect import bisect_right
from collections import Counter
import csv
import math
import statistics
import sys
from pathlib import Path


# Keep the expected count independent of the captured CSV. The live
# rotation tour appends 41 street views to the selectable destinations.
MAP_STOPS = 21
TOUR_STOPS = MAP_STOPS + 41


def travel_timing(path, rows):
    """Separate arrival from the subsequent rotation at each destination."""
    sites = [int(row["site"]) for row in rows]
    arrivals = [0] + [i for i in range(1, len(rows)) if sites[i] != sites[i-1]]
    if [sites[i] for i in arrivals] != list(range(TOUR_STOPS)):
        raise ValueError(f"{path}: missing, reordered or repeated tour stops")
    intervals = [float(row["interval_ms"]) for row in rows]
    jumps = [intervals[i] for i in arrivals[1:]]
    print(f"  {len(jumps)} arrivals, {sum(x>25 for x in jumps)} over 25 ms,"
          f" maximum {max(jumps):.2f} ms")
    # The first stop also includes initial setup. For actual transitions
    # separate drawable acquisition from the CPU work after input sampling.
    if 'encode_ms' in rows[0]:
        cpu = [float(rows[i]['encode_ms'])-float(rows[i]['acquire_ms']) for i in arrivals[1:]]
        gpu = [float(rows[i]['gpu_ms']) for i in arrivals[1:]]
        if not all(math.isfinite(x) and x >= 0 for x in cpu+gpu):
            raise ValueError(f"{path}: invalid arrival timing")
        print(f"  arrival frames (ms), simulation and encoding median {statistics.median(cpu):.2f},"
              f" max {max(cpu):.2f}, GPU median {statistics.median(gpu):.2f}, max {max(gpu):.2f}")
        # Full jumps exercise all 16 squares of both projections without
        # cached work. Keep their timings separate from overlapping stops.
        if "sunlight_immediate" in rows[0]:
            counts = [int(r["sunlight_immediate"]) for r in rows]
            full = [j for j, i in enumerate(arrivals[1:]) if counts[i]-counts[i-1] == 32]
            if full:
                costs = [gpu[j] for j in full]
                gaps = [jumps[j] for j in full]
                print(f"  32-square arrivals: {len(full)}, GPU median {statistics.median(costs):.2f} ms,"
                      f" {sum(x>25 for x in gaps)} intervals over 25 ms, maximum {max(gaps):.2f} ms")
    for start, end in zip(arrivals, arrivals[1:]+[len(rows)]):
        if end-start < 2:
            raise ValueError(f"{path}: no turn at stop {sites[start]+1}")
        worst = max(range(start,end), key=intervals.__getitem__)
        if intervals[worst] <= 25:
            continue
        # A long displayed interval can start before the GPU sees this
        # frame. Split it at the sample and GPU completion timestamps.
        # The two signed terms are changes in latency, not elapsed times.
        def delays(row):
            sample = float(row["draw_s"]) + float(row["acquire_ms"])/1000
            gpu = float(row["gpu_end_s"])
            return 1000*(gpu-sample), 1000*(float(row["presented_s"])-gpu)
        old_gpu, old_display = delays(rows[worst-1])
        gpu, display = delays(rows[worst])
        cadence = float(rows[worst]["sample_interval_ms"])
        print(f"    stop {sites[start]+1:02d}, arrival {intervals[start]:.2f} ms,"
              f" worst turn {max(intervals[start+1:end]):.2f} ms,"
              f" longest gap at frame {worst} (ms) = sample interval {cadence:.2f}"
              f" + change to GPU end {gpu-old_gpu:+.2f}"
              f" + change to display {display-old_display:+.2f}")


def shot_response(shots):
    """Sample to first display of a shot frame, excluding undelivered images."""
    delivered = [row for row in shots if float(row['presented_s']) > 0]
    if not delivered:
        return None
    def delay(row):
        return float(row['sample_to_present_ms'])
    worst = max(delivered, key=delay)
    gpu_tail = 1000*(float(worst['presented_s'])-float(worst['gpu_end_s']))
    return statistics.median(map(delay, delivered)), worst, delay(worst)-gpu_tail, gpu_tail


def shot_polling(shots):
    """Split displayed shot frames by actual wait, independent of scheduler settings."""
    displayed = [r for r in shots if float(r['presented_s']) > 0]
    for label, deferred in [('all', None), ('immediate', False), ('deferred', True)]:
        group = [r for r in displayed if deferred is None or (float(r['poll_wait_ms']) > 0) == deferred]
        if group:
            yield (label, len(group), sum(float(r['interval_ms']) > 25 for r in group),
                   statistics.mean(float(r['sample_to_present_ms']) for r in group))


def combat_timing(path, rows):
    """Measure the first image with each new shot, including the final hit."""
    if "shots" not in rows[0]:
        return
    shots, impacts = [], []
    costs = {"destruction": [], "other shot": [], "no shot": []}
    previous = cleared = 0
    for i, row in enumerate(rows):
        count, kills, bursts = (int(row[key]) for key in ("shots", "drones_cleared", "active_bursts"))
        if not (0 <= kills-cleared <= count-previous and 0 <= bursts <= count):
            raise ValueError(f"{path}: inconsistent combat counters at {i}")
        kind = "no shot"
        if count > previous:
            shots.append(row)
            kind = "other shot"
        if kills > cleared:
            impacts.append(float(row["simulation_ms"]))
            kind = "destruction"
        gpu = float(row["gpu_ms"])
        if not math.isfinite(gpu) or gpu < 0:
            raise ValueError(f"{path}: invalid GPU timing at {i}")
        costs[kind].append(gpu)
        previous, cleared = count, kills
    if not shots:
        return
    for kind, values in costs.items():
        if values:
            print(f"  {kind} GPU (ms), median {statistics.median(values):.2f},"
                  f" max {max(values):.2f}, {sum(v > 25 for v in values)}/{len(values)} over 25 ms")
    missing = [row for row in shots if float(row["presented_s"]) <= 0]
    late = [row for row in shots if float(row["interval_ms"]) > 25 and float(row["presented_s"]) > 0]
    print(f"  {previous} shots across {len(shots)} frames, {cleared} drones cleared,"
          f" {len(late)} shot frames over 25 ms, {len(missing)} unpresented")
    timing = shot_response(shots) if "gpu_end_s" in shots[0] else None
    if timing:
        median, worst, render, wait = timing
        print(f"  shot poll to display (ms), median {median:.2f}, max {render+wait:.2f}"
              f" at frame {worst['frame']} (shot {worst['shots']}),"
              f" poll to GPU end {render:.2f}, GPU end to display {wait:.2f}")
    if "poll_wait_ms" in shots[0]:
        for label, count, slow, mean in shot_polling(shots):
            print(f"  {label} shot polls, {slow}/{count} intervals over 25 ms,"
                  f" mean poll to display {mean:.2f} ms")
    if impacts:
        print(f"  input through scene update on destruction frames (ms),"
              f" median {statistics.median(impacts):.2f}, max {max(impacts):.2f}")
    for row in late + missing:
        sim = float(row["simulation_ms"])
        encode = float(row["encode_ms"]) - float(row["acquire_ms"]) - sim
        display = (f"display interval {float(row['interval_ms']):.2f}"
                   if float(row["presented_s"]) > 0 else "unpresented")
        print(f"    shot {row['shots']} at frame {row['frame']} (ms), simulation {sim:.2f},"
              f" encoding {encode:.2f}, GPU {float(row['gpu_ms']):.2f}, {display}")


def slow_spans(rows):
    """Inclusive end-frame indices and elapsed ms of contiguous gaps over 25 ms.

    The first row has no preceding presentation inside the comparison.
    A run of N gaps spans N+1 displayed images.
    """
    start = None
    duration = 0.
    for row in rows[1:]:
        gap = float(row["interval_ms"])
        if gap > 25:
            end = int(row["frame"])
            if start is None:
                start = end
            duration += gap
        elif start is not None:
            yield start, end, duration
            start, duration = None, 0.
    if start is not None:
        yield start, end, duration


def report_pacing(rows):
    # Exclude deliberately held draws, the switch itself and texture pool
    # retirement when comparing controlled acquisition probes.
    if rows[0].get('cadence_probe') == 'true':
        rows = rows[80:]
        if len(rows) < 2:
            return
        print("  Controlled probe, pacing after frame 80")
    spans = list(slow_spans(rows))
    total = sum(float(r['interval_ms']) for r in rows[1:])
    slow = sum(duration for _, _, duration in spans)
    print(f"  {len(rows)-1} intervals, {len(spans)} slow spans, "
          f"{100*slow/total:.2f}% of elapsed time in gaps over 25 ms")
    if spans:
        start, end, elapsed = max(spans, key=lambda span: span[2])
        location = f"frame {end}" if start==end else f"{end-start+1} gaps ending at frames {start}–{end}"
        print(f"  longest slow span {elapsed:.2f} ms, {location}, "
              f"{sum(a==b for a,b,_ in spans)} isolated gaps overall")


def long_intervals(path, rows):
    """Locate where an eventual display gap first exceeds 25 ms.

    Compare the same milestone on adjacent frames. These are intervals
    between frames, not additive durations or proof of a missed deadline.
    """
    if not {"encode_ms", "gpu_end_s"} <= rows[0].keys():
        return
    combat = "simulation_ms" in rows[0]
    stages = ("draw", "poll") + (("simulated",) if combat else ()) + ("encoded", "GPU end", "display")
    first = Counter()
    previous = worst = None
    for i, row in enumerate(rows):
        draw = float(row["draw_s"])
        poll = draw + float(row["acquire_ms"])/1000
        times = (draw, poll)
        if combat:
            times += (poll + float(row["simulation_ms"])/1000,)
        times += (draw + float(row["encode_ms"])/1000, float(row["gpu_end_s"]), float(row["presented_s"]))
        if not all(math.isfinite(t) for t in times) or any(
                b < a - 0.000001 for a, b in zip(times, times[1:])):
            raise ValueError(f"{path}: inconsistent frame milestones at {i}")
        if previous is not None and 1000*(times[-1] - previous[-1]) > 25:
            gaps = [1000*(b-a) for a, b in zip(previous, times)]
            first[next(name for name, gap in zip(stages, gaps) if gap > 25)] += 1
            if worst is None or gaps[-1] > worst[1][-1]:
                worst = i, gaps
        previous = times
    if worst:
        print("  long display gaps by first interval over 25 ms, " +
              ", ".join(f"{name} {first[name]}" for name in stages))
        print(f"  longest display gap at frame {worst[0]}, intervals from preceding frame (ms) " +
              ", ".join(f"{name} {gap:.2f}" for name, gap in zip(stages, worst[1])))


def poll_depths(rows):
    """Previous submissions unseen at each poll. Ignore unknown warm-up depth."""
    shown = [float(row["presented_s"]) for row in rows]
    for i, row in enumerate(rows):
        poll = float(row["draw_s"]) + float(row["acquire_ms"])/1000
        visible = bisect_right(shown, poll, 0, i)
        if visible:
            yield i, i-visible


def presentation_depth(rows):
    return Counter(depth for _, depth in poll_depths(rows))


def depth_runs(samples, radius=15):
    """Detect sustained queue changes, suppressing isolated delayed presents."""
    # Use a centred median so the reported transition isn't displaced by
    # half a window. End an interval at the first poll of the next one.
    if not samples:
        return
    start, current = samples[0][0], None
    for j, (i, _) in enumerate(samples):
        half = min(radius, j, len(samples)-1-j)
        depth = statistics.median(n for _, n in samples[j-half:j+half+1])
        if depth != current:
            if current is not None:
                yield start, i, current
            start, current = i, depth
    yield start, samples[-1][0]+1, current


def event_delay(rows):
    """Estimate time to first eligible displayed sample for uniform event arrivals.

    Over each poll interval an event waits 0..dt before it can affect the
    next image. Integrate the uniform distribution, weighting by elapsed
    time. This includes long waits in proportion to their duration.
    """
    intervals = [(float(r['sample_interval_ms']), float(r['sample_to_present_ms']))
                 for r in rows[1:]]
    duration = sum(dt for dt, _ in intervals)
    mean = sum(dt*(delay+dt/2) for dt, delay in intervals)/duration

    def percentile(q):
        low, high = 0., max(delay+dt for dt, delay in intervals)
        for _ in range(24):
            mid = (low+high)/2
            early = sum(min(dt, max(0., mid-delay)) for dt, delay in intervals)
            if early < q*duration:
                low = mid
            else:
                high = mid
        return high

    return mean, percentile(.5), percentile(.95)


def queue_transitions(rows, runs, window=31):
    """Compare equal windows across sustained changes, excluding transition frames."""
    def stage_medians(block):
        delay = [float(r['sample_to_present_ms']) for r in block]
        tail = [1000*(float(r['presented_s'])-float(r['gpu_end_s'])) for r in block]
        return (statistics.median(delay), statistics.median(a-b for a,b in zip(delay,tail)),
                statistics.median(tail))

    for (begin, pivot, old), (start, end, new) in zip(runs, runs[1:]):
        if pivot != start or min(pivot-begin, end-start) < window+2:
            continue
        before = stage_medians(rows[pivot-window-2:pivot-2])
        after = stage_medians(rows[pivot+2:pivot+2+window])
        # A long display interval can precede a change in poll depth.
        # Report it as context, without assuming it caused the change.
        peak = max(range(pivot-2,pivot+3), key=lambda i:float(rows[i]['interval_ms']))
        yield pivot, old, new, peak, tuple(b-a for a,b in zip(before, after))


def latency_report(rows):
    mean, median, tail = event_delay(rows)
    print(f"  uniform arrival to eligible display (ms), mean {mean:.2f}, median {median:.2f}, p95 {tail:.2f}")
    if "poll_wait_ms" in rows[0]:
        waits = [float(r['poll_wait_ms']) for r in rows]
        for i, (row, wait) in enumerate(zip(rows, waits)):
            if not 0 <= wait <= float(row['acquire_ms']) or (wait and row['map_visible']=='true'):
                raise ValueError(f'Invalid pre-poll wait at frame {i}')
        active = sorted(w for w in waits if w>0)
        if active:
            print(f"  deferred polls {len(active)}/{len(waits)}, actual wait (ms) "
                  f"median {statistics.median(active):.2f}, p95 {active[len(active)*95//100]:.2f}, "
                  f"max {active[-1]:.2f}")
    # Separate persistent regimes within a replay. One aggregate median
    # can conceal a full refresh of additional latency for half a course.
    runs = list(depth_runs(list(poll_depths(rows))))
    for pivot, old, new, peak, (total, render, wait) in queue_transitions(rows, runs):
        print(f"  depth {old} to {new} at frame {pivot}, median changes over 31 frames (ms)"
              f" poll to display {total:+.2f}, poll to GPU end {render:+.2f},"
              f" GPU end to display {wait:+.2f}, nearby peak interval"
              f" {float(rows[peak]['interval_ms']):.2f} at frame {peak}")
    for start, stop, depth in runs:
        if stop-start < 31:
            continue
        block = rows[start:stop]
        delays = [float(r['sample_to_present_ms']) for r in block]
        gpu = [1000*(float(r['presented_s'])-float(r['gpu_end_s'])) for r in block]
        print(f"  depth {depth}, frames {start}–{stop-1}, median sample to present "
              f"{statistics.median(delays):.2f} ms, GPU end to present {statistics.median(gpu):.2f} ms")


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
        if sites != set(range(TOUR_STOPS)) or len(camera) < 100:
            raise ValueError(f"{path}: incomplete tour")
        travel_timing(path, rows)

        def rms(errors):
            return math.sqrt(statistics.mean(x*x for x in errors))
        print(f"  {len(camera)} steady turn steps, RMS error (degrees) fixed to camera"
              f" at sampling {rms(raw):.5f} to {rms(camera):.5f},"
              f" at presentation {rms(fixed_display):.5f} to {rms(view_display):.5f}")
        if max(camera) > .001:
            raise ValueError(f"{path}: camera failed to follow sampled turn, peak {max(camera):.5f}°")


def audit_tiles(path, rows):
    """Distinguish work moved earlier from work eliminated at a crossing."""
    if 'sunlight_prepared' not in rows[0]:
        return
    groups = {'after prefetch': [], 'cached crossing': [], 'fallback crossing': []}
    totals = [0, 0, 0]
    for i, row in enumerate(rows):
        counters = [int(row['sunlight_'+key]) for key in
                    ('prepared', 'hits', 'immediate', 'updates', 'slides')]
        if min(counters)<0:
            raise ValueError(f"{path}: negative sunlight counter at {i}")
        if i:
            ahead, hits, immediate, updates, slides = [v-p for v,p in zip(counters, previous)]
            installed = hits+immediate
            # A full map installs sixteen tiles. A shifted 4 x 4 square
            # exposes at least one row and retains at least one tile.
            full = 16*(updates-slides)
            # Counters are sampled before scheduling the background work.
            # Only the preceding map preview can submit a pair of tiles.
            limit = 2 if rows[i-1].get("map_visible") == "true" else 1
            if (not 0 <= ahead <= limit or min(hits, immediate)<0 or
                    not full+4*slides <= installed <= full+15*slides):
                raise ValueError(f"{path}: inconsistent sunlight tiles at {i}")
            if ahead or updates:
                group = ('fallback crossing' if immediate else 'cached crossing') if updates else 'after prefetch'
                groups[group].append((float(row['gpu_ms']),float(row['interval_ms'])))
            totals = [t+v for t,v in zip(totals, (ahead,hits,immediate))]
        previous = counters
    print(f"  tiles: {totals[0]} prepared, {totals[1]} copied from cache, {totals[2]} drawn on demand")
    if 'prefetch_errors' in rows[0]:
        if any(int(r['prefetch_errors']) for r in rows):
            raise ValueError(f"{path}: sunlight preparation failed")
        costs = [float(r['prefetch_gpu_ms']) for r in rows]
        if not all(math.isfinite(x) and x >= 0 for x in costs) or costs != sorted(costs):
            raise ValueError(f"{path}: inconsistent sunlight GPU timings")
        completed = [b-a for a,b in zip(costs,costs[1:]) if b>a]
        if completed:
            print(f"  prefetch queue: {len(completed)} timed batches, median {statistics.median(completed):.2f} ms,"
                  f" max {max(completed):.2f} ms")
    for label, values in groups.items():
        if values:
            gpu, intervals = zip(*values)
            print(f"  {label}: {len(values)} frames, GPU median {statistics.median(gpu):.2f} ms,"
                  f" max {max(gpu):.2f} ms, {sum(x>25 for x in intervals)} intervals over 25 ms")


def presentation_modes(path, rows):
    """Report observed recovery and the first trigger for either policy.

    A busy wait on frame i affects frame i+1. Warm-up draws and discarded
    drawables during live resize are not in the CSV, so the first observable
    trigger need not be the frame on which the switch occurred.
    """
    if 'busy_acquisition' not in rows[0]:
        return
    probe = rows[0].get('cadence_probe', 'false')
    if probe not in ('true', 'false') or any(r.get('cadence_probe', 'false') != probe for r in rows):
        raise ValueError(f'{path}: inconsistent cadence probe markers')
    if probe == 'true':
        print('  Synthetic acquisition probe, exclude from normal gameplay measurements')
        if any(rows[i]['busy_acquisition'] != 'true' for i in range(8, 65, 8)):
            raise ValueError(f'{path}: missing controlled busy acquisition')
    window = streak = switch = opening_trigger = None
    opening_waits = []
    previous_open = after_open = False
    recent = 0
    for i, row in enumerate(rows):
        if any(row[key] not in ('true', 'false') for key in ('busy_acquisition', 'direct_presentation')):
            raise ValueError(f'{path}: invalid presentation mode data at {i}')
        if 'map_visible' in row:
            if row['map_visible'] not in ('true', 'false'):
                raise ValueError(f'{path}: invalid map visibility at {i}')
            if after_open and row['direct_presentation'] == 'false':
                opening_waits.append(row['busy_acquisition'] == 'true')
                if opening_trigger is None and sum(opening_waits[-3:]) >= 2:
                    opening_trigger = i+1
            visible = row['map_visible'] == 'true'
            after_open = visible and not previous_open
            previous_open = visible
        if row['direct_presentation'] == 'true':
            if switch is None:
                switch = i
        elif switch is not None:
            raise ValueError(f'{path}: returned to shared transaction at {i}')
        if window is None and bin(recent).count('1') >= 8:
            window = i
        if streak is None and recent & 255 == 255:
            streak = i
        recent = ((recent << 1) | (row['busy_acquisition'] == 'true')) & ((1 << 64)-1)
    print(f'  first direct frame {switch}, observed window trigger {window}, streak trigger {streak}')
    if opening_waits:
        print(f'  shared map openings followed by busy waits {sum(opening_waits)}/{len(opening_waits)}, '
              f'observed opening trigger {opening_trigger}')
    for label, group in [('shared', rows[:switch]), ('direct', rows[switch:] if switch is not None else [])]:
        if not group:
            continue
        delays = [1000*(float(r['presented_s'])-float(r['gpu_end_s'])) for r in group]
        busy = sum(r['busy_acquisition'] == 'true' for r in group)
        late = sum(float(r['interval_ms']) > 25 for r in group)
        print(f'  {label}: {len(group)} frames, {busy} busy waits, {late} intervals over 25 ms, '
              f'median GPU end to presentation {statistics.median(delays):.2f} ms')


def street_views(rows):
    """Group displayed intervals by the view at the end of each interval."""
    if "camera_east_m" not in rows[0]:
        return []
    groups = {}
    for i, row in enumerate(rows):
        east, south, height, pitch, yaw = (
            float(row[key]) for key in ("camera_east_m", "camera_south_m", "camera_height_m",
                                       "camera_pitch_rad", "camera_yaw_rad"))
        if not all(map(math.isfinite, (east, south, height, pitch, yaw))) or not row["street"]:
            raise ValueError(f"invalid camera location at frame {i}")
        if not i or row["map_visible"] == "true" or rows[i-1]["map_visible"] == "true":
            continue
        heading = math.floor(-yaw * 4 / math.pi + .5) % 8
        key = (row["street"], math.floor(east/20), math.floor(south/20), heading)
        groups.setdefault(key, []).append(row)
    return sorted(groups.items(), key=lambda pair: sum(float(r["interval_ms"]) > 25
                                                       for r in pair[1]), reverse=True)


def report_streets(rows):
    for (name, x, z, direction), group in street_views(rows)[:5]:
        late = [r for r in group if float(r["interval_ms"]) > 25]
        if not late:
            break
        compass = ("N", "NE", "E", "SE", "S", "SW", "W", "NW")[direction]
        gpu = statistics.median(float(r["gpu_ms"]) for r in group)
        worst = max(late, key=lambda r: float(r["interval_ms"]))
        print(f"  {name} facing {compass}, 20 m square centred at ({20*x+10}, {20*z+10}),"
              f" {len(late)}/{len(group)} intervals over 25 ms, median GPU {gpu:.2f} ms,"
              f" longest {float(worst['interval_ms']):.2f} ms at frame {worst['frame']}")


def visibility_counts(rows):
    """Distinguish occlusion at submission from missing presentation callbacks."""
    counts = Counter()
    for r in rows:
        visibility = r["window_visible"]
        if visibility not in ("true", "false"):
            raise ValueError(f"invalid window visibility at {r['frame']}")
        status = "presented" if float(r["presented_s"]) > 0 else (
            "skipped" if r["callback"] == "true" else "pending")
        counts[visibility, status] += 1
    return counts


def audit(path):
    with path.open(newline="") as stream:
        rows = list(csv.DictReader(stream))
    if len(rows) < 100:
        raise ValueError(f"{path}: incomplete run")
    if "window_visible" in rows[0]:
        counts = visibility_counts(rows)
        for visible, label in [("true", "visible"), ("false", "occluded")]:
            print(f"  window {label} at submission, " + ", ".join(
                f"{counts[visible, state]} {state}" for state in ("presented", "skipped", "pending")))
    # Preserve the combat diagnostics even if the presentation audit fails.
    combat_timing(path, rows)
    response, intervals, cadence = [], [], []
    previous_present = previous_sample = previous_maps = None
    refresh, reuse = [], []
    previous_slides = None
    shifted, rebuilt = [], []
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
        slides = int(row.get("sunlight_slides", 0))
        if not 0 <= slides <= maps:
            raise ValueError(f"{path}: impossible sunlight slide count at {i}")
        if i:
            if not 0 <= slides-previous_slides <= maps-previous_maps:
                raise ValueError(f"{path}: inconsistent sunlight slides at {i}")
            if maps > previous_maps:
                group = shifted if slides-previous_slides == maps-previous_maps else rebuilt
                group.append(float(row["gpu_ms"]))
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
        previous_slides = slides
    fps = 1000 / statistics.mean(intervals)
    print(f"{path}: {len(rows)} frames, {fps:.2f} fps, {sum(x>25 for x in intervals)} intervals over 25 ms")
    for label, group in [("redraw", refresh), ("reuse", reuse)]:
        if group:
            print(f"  sunlight {label}: {len(group)} intervals, median {statistics.median(group):.2f} ms, "
                  f"max {max(group):.2f} ms, {sum(x>25 for x in group)} over 25 ms")
    if "sunlight_slides" in rows[0]:
        for label, group in [("partial only", shifted), ("includes full map", rebuilt)]:
            if group:
                print(f"  {label}: {len(group)} frames, whole-frame GPU median {statistics.median(group):.2f} ms, "
                      f"max {max(group):.2f} ms")
    for name, values in [("sample to present", response), ("sample interval", cadence)]:
        values.sort()
        n = len(values)
        print(f"  {name} (ms): median {values[n//2]:.2f}, p95 {values[95*n//100]:.2f}, max {values[-1]:.2f}")

    report_pacing(rows)
    long_intervals(path, rows)
    report_streets(rows)
    depth = presentation_depth(rows)
    print("  earlier frames awaiting presentation at poll (frames: polls): " +
          ", ".join(f"{n}: {depth[n]}" for n in sorted(depth)))
    latency_report(rows)
    presentation_modes(path, rows)
    audit_tiles(path, rows)
    check_motion(path, rows)


if __name__ == "__main__":
    for name in sys.argv[1:] or ["build/live.csv", "build/tour.csv"]:
        audit(Path(name))
