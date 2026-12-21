"""Verify the High Street low-cover sequence in native 1024 × 576 captures."""
from check_windows import read


def check(name, fraction):
    red, green, blue = read(f'build/stance-{name}.png')
    assert red.shape == (576, 1024)
    cyan = (green > 159) & (green - red > 43) & (blue > 150)
    amber = (red > 170) & (red - green > 60) & (blue < 120)
    label = cyan[468:491, 34:128].sum()
    gauge = cyan[468:491, 25:28].sum()
    warning = amber[308:329, 460:564].sum()
    sight = cyan[268:308, 492:532].sum()
    assert abs(gauge - fraction * 69) < 6, (name, gauge)
    if fraction:
        assert label > 210 and warning > 190 and sight < 5, name
    else:
        assert label < 15 and warning < 110, name
    if name == 'peek':
        # The orange core must remain visible through the cyan sight arcs.
        assert amber[280:296, 504:520].sum() > 45 and 25 < sight < 90
    if name == 'fire':
        assert sight > 100, 'Missing diagonal hit marks'
    print(f'{name}: gauge {gauge}, crouch label {label}, warning {warning}, sight {sight}')


if __name__ == '__main__':
    for frame, amount in zip(('stand', 'half', 'low', 'peek', 'fire'), (0, .5, 1, 0, 0)):
        check(frame, amount)
