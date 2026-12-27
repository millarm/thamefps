"""Compare projected near-field hits with sunlit and shaded bark in --render."""
from pathlib import Path
import json

import numpy as np
from check_windows import read


def check(name, bottom):
    base = Path('build') / ('wood-' + name)
    image = read(base.with_suffix('.png'))
    assert image.shape == (3, 800, 1200)
    rows = json.loads(base.with_name(base.name + '-hits.json').read_text())
    assert [row[0] for row in rows] == list(range(140, 641, 20))
    # Bark is warmer than the grass and leaves behind it. Distant trees
    # and foreground leaves are also visible, so expect some disagreement.
    expected, observed, edges = [], [], []
    canopy_hits = canopy_green = 0
    for y, *hits in rows:
        if y > bottom:
            continue
        mask = np.isin(np.arange(450, 751), hits)
        r, g, _ = image[:, y, 450:751]
        warm = r > g
        # Above the exposed fork, leaves obscure solid branches. Verify
        # that these sight lines still reach wood through green pixels.
        if name == 'fork' and y < 480:
            canopy_hits += sum(mask)
            canopy_green += sum(mask & (g > r))
            assert np.all(mask[warm])
            continue
        expected.extend(mask)
        observed.extend(warm)
        transitions = np.flatnonzero(np.diff(warm))
        for edge in np.flatnonzero(np.diff(mask)):
            edges.append(min(abs(transitions - edge), default=301))
    if canopy_hits:
        print(f'{canopy_green} green pixels over {canopy_hits} upper branch hits')
        assert canopy_green > .75 * canopy_hits > 500
    close = np.mean(np.array(edges) <= 2)
    print(f'{len(edges)} edges, {close:.1%} within two pixels of a colour transition')
    # A hedge with brown twigs now stands close behind the first trunk.
    assert len(edges) >= 15 and close > (.6 if name == 'flare' else .75)
    overlap = np.count_nonzero(np.logical_and(expected, observed))
    recall = overlap / sum(expected)
    precision = overlap / sum(observed)
    print(f'{name}: {sum(expected)} hits among {len(expected)} rays, '
          f'{recall:.1%} warm pixels at hits, {precision:.1%} of warm pixels hit')
    assert min(recall, precision) > .80


if __name__ == '__main__':
    check('flare', 580)
    check('bole', 640)
    check('fork', 640)
