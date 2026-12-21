"""Measure the camera-aligned Cornmarket sight and its first confirmed shot."""
import numpy as np

from check_lighting import read


def check():
    aim, bare = read('aim'), read('aim-bare')
    hud, hit = read('sights'), read('sights-recoil')
    y, x = np.mgrid[:576, :1024]
    dx, dy = abs(x-511.5), abs(y-287.5)
    radius = np.hypot(dx, dy)
    delta = abs(aim-bare).max(axis=2)
    assert 4700 < (delta > 1).sum() < 6100
    assert delta[radius > 58].max() < 2
    assert 1 < delta[radius < 15].mean() < 12

    def orange(frame):
        r, g, b = frame.transpose(2, 0, 1)
        return (r > 200) & (g < 160) & (b < 100)

    core = orange(aim) & (radius < 9)
    visible = core & orange(hud)
    assert core.sum() > 90 and visible.sum() > .80*core.sum()
    print('Orange core pixels visible through HUD', visible.sum(), 'of', core.sum())
    for view in (hud, hit):
        assert np.allclose(view[287:289, 511:513], [135, 232, 226], atol=4)
    # The four arcs give way to diagonal hit markers on confirmed impact.
    for sx in (-1, 1):
        for sy in (-1, 1):
            sector = ((x-511.5)*sx > 0) & ((y-287.5)*sy > 0)
            arc = sector & (radius > 10) & (radius < 15)
            assert (abs(hud-aim).max(axis=2)[arc] > 30).sum() > 23
            cross = sector & (radius > 9) & (radius < 20) & (abs(dx-dy) < 2)
            assert orange(hit)[cross].sum() >= 8 and not orange(hud)[cross].any()

    for rounds in (0, 3, 7, 11, 12):
        image = aim if rounds == 12 else read(f'aim-{rounds}')
        r, g, b = image.transpose(2, 0, 1)
        lit = (r > 225) & (g < 180) & (b < 96) & (y > 355) & (y < 383) & (dx < 53)
        columns = lit.sum(axis=0) >= 4
        starts = np.where(columns & ~np.roll(columns, 1))[0]
        assert len(starts) == rounds
        # The strip empties from the right and changes hue at low charge.
        assert np.allclose(starts, 473+np.arange(rounds)*6.6, atol=1.5)
        if rounds:
            assert (g[lit].mean() < 95) == (rounds <= 3)
        print('Charge', rounds, 'lit segments', len(starts))


def check_confirmation():
    # Keep the lens, world and weapon fixed. Each pair differs only in
    # whether the HUD knows about the most recent drone breakup.
    names = ('armour', 'settled', 'fade', 'clear', 'miss', 'core')
    shots = {name: read('confirm-' + name) for name in names}
    delta = {name: abs(image-read('plain-' + name)).max(2)
             for name, image in shots.items()}
    y, x = np.mgrid[:576, :1024]
    radius = np.hypot(x-511.5, y-287.5)
    for name in names:
        assert not delta[name][(radius < 6) | (radius > 30)].any(), name
    for name in ('clear', 'miss'):
        assert not delta[name].any(), name
    for sx in (-1, 1):
        for sy in (-1, 1):
            # Each sampled pixel is on the centreline of a diagonal.
            d = np.arange(6, 21)
            ray = (np.where(sy > 0, 288+d, 287-d), np.where(sx > 0, 512+d, 511-d))

            def stroke(name, rgb):
                return d[np.max(abs(shots[name][ray] - rgb), axis=1) < 14]

            cyan = [135, 232, 226]
            start = stroke('armour', cyan)
            settled = stroke('settled', cyan)
            core = stroke('core', [255, 157, 96])
            for pair in (start, settled):
                assert len(pair) >= 4 and np.count_nonzero(np.diff(pair) > 2) == 1, pair
            assert 2 < start.mean()-settled.mean() < 4
            assert len(core) >= 7 and np.all(np.diff(core) == 1)
            mask = (d >= 7) & (d <= 10)
            assert 0 < delta['fade'][ray][mask].sum() < delta['settled'][ray][mask].sum()
    print('Four split armour strokes, core strokes, contraction, fade and clean follow-up miss')


if __name__ == '__main__':
    check()
    check_confirmation()
