"""Measure two scenery revisions on one Mac using identical 1080p camera sweeps."""
import argparse
import csv
from pathlib import Path
import shutil
import statistics
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parent
SITES = [
    ('Church Meadow', -163, -286, -178, -316, 0.03),
    ('Tennis Courts', 874, 454, 886, 432, -0.092),
    ('North', 219.81, -403.71, 231.82, -419.04, 0.22),
    ('East', 808.63, 32.35, 801.87, 12.73, 0.21),
    ('South', 1035.54, 630.48, 1044.74, 620.05, 0.25),
]


def prepare(folder, ref):
    rev = subprocess.check_output(['git', 'rev-parse', '--verify', '--end-of-options',
                                   ref+'^{commit}'], cwd=ROOT, text=True).strip()
    print(folder.name, rev, flush=True)
    folder.mkdir()
    with tempfile.TemporaryFile() as archive:
        subprocess.run(['git', 'archive', rev], cwd=ROOT, stdout=archive, check=True)
        archive.seek(0)
        subprocess.run(['tar', '-xf', '-'], cwd=folder, stdin=archive, check=True)
    source = folder/'LiveProfile.swift'
    code = source.read_text()
    # Bypass numbered travel. The baseline predates the two sports stops.
    views = ',\n'.join(f'Viewpoint("{name}",P({x},{z}),P({tx},{tz}),{pitch})'
                       for name, x, z, tx, tz, pitch in SITES)
    for old, new in [('private var sites:[Viewpoint] {Self.tourStops}',
                      'private let sites = [\n'+views+'\n]'),
                     ('if site<viewpoints.count {run.travel(to:site)}\n            else {', 'do {')]:
        if code.count(old) != 1:
            raise ValueError(f'Unsupported tour implementation at {rev}')
        code = code.replace(old, new)
    source.write_text(code)
    # The historical checker hard-codes 60 stops in two completeness checks.
    checker = folder/'check_frames.py'
    audit = checker.read_text()
    if audit.count('range(60)') == 2:
        checker.write_text(audit.replace('range(60)', f'range({len(SITES)})'))
    elif audit.count('TOUR_STOPS = MAP_STOPS + 41') == 1:
        checker.write_text(audit.replace('TOUR_STOPS = MAP_STOPS + 41', f'TOUR_STOPS = {len(SITES)}'))
    else:
        raise ValueError(f'Unsupported frame checker at {rev}')
    with (folder/'compile.log').open('w') as log:
        subprocess.run(['bash', 'build.sh'], cwd=folder, check=True,
                       stdout=log, stderr=subprocess.STDOUT)


def capture(folder, index):
    name = f'{index}-{folder.name}'
    print('Profiling', name, flush=True)
    with (folder.parent/(name+'.log')).open('w') as log:
        subprocess.run(['build/Thame.app/Contents/MacOS/Thame', '--live-profile',
                        '--full-hd', '--tour'], cwd=folder, stdout=log,
                       stderr=subprocess.STDOUT, check=True)
    result = folder.parent/(name+'.csv')
    shutil.copyfile(folder/'build/tour.csv', result)
    with (folder.parent/(name+'.audit')).open('w') as audit:
        subprocess.run(['python3', '-B', 'check_frames.py', result], cwd=folder,
                       check=True, stdout=audit)
    with result.open() as stream:
        frames = list(csv.DictReader(stream))
    if any(f['window_visible'] != 'true' or float(f['presented_s']) <= 0 or
           (f['width_px'], f['height_px']) != ('1920', '1080') for f in frames):
        raise ValueError(f'Incomplete or obscured run in {result}')
    return frames


def summarize(label, runs):
    for i, (name, x, z, *_) in enumerate(SITES):
        groups = [[f for f in run if int(f['site']) == i] for run in runs]
        if any(len(g) < 2 for g in groups) or any(
                abs(float(f['camera_east_m'])-x) > .01 or abs(float(f['camera_south_m'])-z) > .01
                for g in groups for f in g):
            raise ValueError(f'Unexpected camera position at {name}')
        # Count entry stalls separately from the continuous rotations.
        intervals = sorted(float(f['interval_ms']) for g in groups for f in g[1:])
        gpu = sorted(float(f['gpu_ms']) for g in groups for f in g[1:])
        entry = max(float(g[0]['interval_ms']) for g in groups)
        print(label, name, len(gpu), round(statistics.median(gpu), 2),
              round(gpu[len(gpu)*95//100], 2), round(intervals[len(gpu)*95//100], 2),
              round(max(intervals), 2), sum(t > 25 for t in intervals), round(entry, 2))


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('before')
    parser.add_argument('after')
    args = parser.parse_args()
    (ROOT/'build').mkdir(exist_ok=True)
    out = Path(tempfile.mkdtemp(prefix='scenery-', dir=ROOT/'build'))
    print(out, flush=True)
    a, b = out/'before', out/'after'
    prepare(a, args.before)
    prepare(b, args.after)
    runs = {a: [], b: []}
    for i, folder in enumerate([a, b, b, a]):
        runs[folder].append(capture(folder, i))
    print('revision site intervals gpu_median_ms gpu_p95_ms interval_p95_ms worst_ms over_25 entry_max_ms')
    for folder, frames in runs.items():
        summarize(folder.name, frames)
