"""Measure shelf rendering at fixed High Street poses, in matching GPU rounds."""
import csv
from pathlib import Path
import numpy as np
from check_mesh_views import load


def audit(folder):
    views = [f'route-{i}' for i in range(6)] + ['shop', 'across']
    modes = ['current', 'early', 'empty']
    times = np.full((len(views), 36, 3), np.nan)
    with (folder / 'shelves.csv').open() as stream:
        for row in csv.DictReader(stream):
            view = views.index(row['view'])
            n = int(row['round'])
            mode = modes.index(row['mode'])
            assert 0 <= n < 36 and np.isnan(times[view, n, mode])
            times[view, n, mode] = float(row['gpu_ms'])
    assert np.isfinite(times).all() and (times > 0).all()
    changed = []
    for view, samples in zip(views, times):
        images = [load(folder / f'shelves-{view}-{m}.png') for m in modes]
        assert all(im.shape == (3, 1080, 1920) for im in images)
        delta, missing = [np.abs(im-images[0]).max(axis=0) for im in images[1:]]
        count = (delta > 6).sum()
        removed = (missing > 6).sum()
        changed.append(count)
        print(view, 'median GPU ms', np.median(samples, axis=0).round(3),
              'pixels over six levels for early and empty', count, removed,
              'peak change', delta.max())
        if view == 'shop':
            assert removed > 10000 and count < 10
    assert sum(changed) > 0, 'No visible change in any view, check LOD selection'
    # Report differences within rounds. Negative values mean a shorter render.
    for i, mode in enumerate(modes[1:], 1):
        diff = times[:6, :, i] - times[:6, :, 0]
        print(mode, 'route GPU difference ms, quartiles',
              np.percentile(diff, [25, 50, 75]).round(3), 'faster rounds',
              (diff < 0).sum(), 'of', diff.size)


if __name__ == '__main__':
    audit(Path('build'))
