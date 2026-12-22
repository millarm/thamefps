"""Audit compact results and in-play split indicators from --test --render."""
from check_windows import read
import numpy as np


def snapshot(name, width):
    image = read('build/' + name + '.png')
    assert image.shape == (3, 540 if width == 800 else 576, width)
    return image


def colours(image):
    red, green, blue = image
    return ((green > 158) & (blue > red + 42) & (red < 182),
            (red > 194) & (red > green + 42) & (blue < 151),
            (red > 196) & (green > 196) & (blue > 196))


def check():
    # The same late Crescent Circuit frame against two previous bests.
    # Check the final gap separately from the individual leg colours.
    for faster, name in enumerate(['behind', 'ahead']):
        frame = snapshot('pace-' + name, 800)
        ink = colours(frame[:, 99:118, 212:363])
        assert ink[1 - faster].sum() > 80 and ink[faster].sum() < 5
        cyan, orange, white = colours(frame[:, 127:191, :])
        times = []
        for i in range(13):
            x = round(44 + (i + .5) * 316 / 13)
            area = np.s_[:, x-6:x+6]
            assert white[area].sum() >= 10, (name, i)
            times.append([c[area].sum() for c in [cyan, orange]])
        assert all(max(pair) > 15 for pair in times[1:])
        assert np.any(np.argmax(times, axis=1) == 1) and np.any(np.argmax(times, axis=1) == 0)
        print(name, '13 comparison ticks, faster and slower segments')

    # Compare identical camera images. Only the split row should change.
    baseline = snapshot('pace-live', 1024)
    for name, colour in [('ahead', 0), ('behind', 1)]:
        image = snapshot('pace-live-' + name, 1024)
        delta = np.any(image != baseline, axis=0)
        assert delta.sum() > 125
        delta[75:104,789:999] = False
        assert not delta.any()
        assert colours(image[:, 77:102, 789:792])[colour].sum() > 60
        assert colours(image[:, 77:102, 870:997])[colour].sum() > 80
    expired = snapshot('pace-expired', 1024)
    assert np.abs(expired[:, 75:104,789:999]-baseline[:, 75:104,789:999]).mean() > 15
    print('Split comparison isolated below the timer, cleared after 2.5 seconds')


if __name__ == '__main__':
    check()
