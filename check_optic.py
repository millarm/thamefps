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


if __name__ == '__main__':
    check()
