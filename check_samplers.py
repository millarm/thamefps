"""Run from the repo root with build/geo/bin/python after bash build.sh."""
from pathlib import Path
import shlex
import subprocess
import tempfile

import numpy as np
from check_windows import read


def compile_audit(root):
    # Reuse the production source list and packaged resources, without
    # adding test hooks to the shipping binary or writing into its bundle.
    app = root / 'Audit.app'
    subprocess.run(['cp', '-cR', 'build/Thame.app', app], check=True)
    command, = [shlex.split(line) for line in Path('build.sh').read_text().splitlines()
                if line.startswith('swiftc ')]
    command[command.index('Look.swift')] = 'Tests/SamplerAudit.swift'
    exe = app / 'Contents/MacOS/Thame'
    command[command.index('-o') + 1] = exe
    subprocess.run(command, check=True)
    subprocess.run(['codesign', '--force', '--sign', '-', app], check=True)
    return exe


def capture(root, name, exe, views):
    for mode in ('native', 'debug'):
        folder = root / f'{name}-{mode}'
        (folder / 'build').mkdir(parents=True)
        cmd = [exe, '--look', *views]
        if mode == 'debug':
            cmd = ['lldb', '-b', '-o', 'run', '--', *cmd]
        with (folder / 'log').open('w') as log:
            subprocess.run(cmd, cwd=folder, stdout=log, stderr=subprocess.STDOUT, check=True)
        print(name, mode, (folder / 'log').read_text().count('Too many uniform custom samplers'),
              'sampler diagnostics')


def changed(a, b):
    return int(np.count_nonzero(np.max(np.abs(a-b), axis=0) > 2))


def verify(root, views):
    effects = {}
    worst = 0
    for view in views:
        name, _, slots = view.split(':')
        def pair(group, stem):
            nonlocal worst
            a, b = [read(root / f'{group}-{mode}/build/{stem}.png') for mode in ('native', 'debug')]
            assert a.shape == b.shape == (3, 675, 1200)
            delta = changed(a, b)
            assert delta < 100, (stem, delta)
            worst = max(worst, delta)
            return a, b

        reference = pair('current', name)
        base = pair('layers', name+'-base')
        restored = pair('layers', name+'-restored')
        for original, before, after in zip(reference, base, restored):
            assert changed(original, before) < 100 and changed(before, after) < 100, name
        for slot in slots.split(','):
            probe = pair('layers', name+'-'+slot)
            minimum = min(changed(a, b) for a, b in zip(base, probe))
            effects[slot] = max(minimum, effects.get(slot, 0))
    print('Maximum native vs LLDB pixel difference count', worst)
    print('Changed pixels in strongest view per slot (smaller of both runs)', effects)
    assert all(n > 100 for n in effects.values()), effects


if __name__ == '__main__':
    root = Path(tempfile.mkdtemp(dir='build', prefix='sampler-')).resolve()
    print('Captures and logs in', root, flush=True)
    views = Path('Tests/sampler-views.txt').read_text().splitlines()
    audit = compile_audit(root)
    capture(root, 'current', Path('build/Thame.app/Contents/MacOS/Thame').resolve(),
            [v.rsplit(':', 1)[0] for v in views])
    capture(root, 'layers', audit, views)
    verify(root, views)
