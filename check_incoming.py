"""Check the launch, near miss and recovery in renderIncoming's High Street views."""
import numpy as np

from check_lighting import read


def contrast(name):
    # Compare solid glyphs with the brightest background in the two
    # gutters. Use linear relative luminance, not raw sRGB differences.
    rgb = read(name)[215:237, 446:578] / 255
    linear = np.where(rgb <= .04045, rgb / 12.92, ((rgb + .055)/1.055)**2.4)
    luminance = linear @ [.2126, .7152, .0722]
    r, g, b = rgb.transpose(2, 0, 1)
    glyph = ((r > .97) & (g > .55) & (b < .45)) | ((r < .60) & (g > .88) & (b > .85))
    assert glyph.sum() > 35
    background = np.hstack((luminance[:, 2:10], luminance[:, -10:-2]))
    ratio = (np.median(luminance[glyph]) + .05)/(background.max() + .05)
    print(name, 'label contrast', round(ratio, 2))
    assert ratio >= 4.5


def measure(stage):
    red, green, blue = read('incoming-' + stage).transpose(2, 0, 1)
    warm = (red > 244) & (green > 120) & (blue < 150) & (green > blue + 55)
    # The warning bar is centred above the sight. Exclude the drone itself
    # from the band where the shot moves left during a rightward sidestep.
    cyan = (red < 155) & (green > 215) & (blue > 210)
    bar = np.s_[235:240, 446:578]
    widths = [np.count_nonzero(mask[bar].any(axis=0)) for mask in (warm, cyan)]
    width = max(widths)
    if stage in ('flight', 'pass'):
        assert widths[0] == 0 and widths[1] > 0, (stage, widths)
        assert cyan[215:233, 460:564].sum() > 55
    if stage == 'clear':
        # The next charge starts at the left edge, without a flight label.
        assert widths[0] == 0 and 41 <= widths[1] <= 49
        assert cyan[215:233, 460:564].sum() < 5
    if stage == 'warning':
        assert widths[1] == 0
    _, x = np.where(warm[260:350, 100:500])
    print(stage, 'bar width', width, 'pulse pixels', len(x))
    return width, x + 100


if __name__ == '__main__':
    for stage in ['warning', 'flight', 'pass']:
        contrast('incoming-'+stage)
    warning, start = measure('warning')
    flight, distant = measure('flight')
    near, streak = measure('pass')
    end, clear = measure('clear')
    assert warning >= 128 and 62 <= flight <= 75 and 7 <= near <= 18 and 41 <= end <= 49
    assert len(start) < 10 and len(clear) < 10
    assert 20 < len(distant) < 125 and 475 < distant.mean() < 495
    assert 2000 < len(streak) < 4500 and np.ptp(streak) > 140 and streak.max() < 370

    # Compare matched frames after eliminating the drone with a pulse still
    # in flight. Its launch point must remain distinct from the next target.
    y, x = np.indices((576, 1024))
    x, y = x+0.5-512, 288-y-0.5
    radius = np.hypot(x, y)
    for name, dx, dy in [('front',0,1), ('right',1,0), ('rear',0,-1), ('left',-1,0)]:
        contrast('threat-'+name)
        image = read('threat-'+name)
        control = read('threat-'+name+'-clear')
        changed = np.max(np.abs(image-control), axis=2) > 5
        red, green, blue = image.transpose(2, 0, 1)
        along, across = x*dx+y*dy, x*dy-y*dx
        orange = (red>235) & (green>130) & (green<185) & (blue<130)
        arc = changed & orange & (radius>105)
        assert not changed[radius<45].any(), 'Threat indicator obscures sight'
        assert not changed[radius>122].any(), 'Unexpected change beyond arc'
        assert along[arc].min()>105 and abs(across[arc].mean())<1.5
        wings = arc & (np.abs(across)>8)
        assert all((wings & (across*s>0)).sum()>65 for s in (-1, 1))
        assert (arc & (np.abs(across)<5) & (along<114)).sum()>8
        assert orange[215:233, 460:564].sum()>55
        print(name, 'threat arc pixels', arc.sum())
        image = read('shield-'+name)
        control = read('shield-'+name+'-clear')
        changed = np.max(np.abs(image-control), axis=2) > 5
        red, green, blue = image.transpose(2, 0, 1)
        ring = changed & (radius>110) & (radius<122)
        paint = ring & (red>235) & (green<105) & (blue<95)
        along, across = x*dx+y*dy, x*dy-y*dx
        assert not changed[radius<110].any(), 'Shield arc obscures the sight'
        assert 210 < paint.sum() < 370 and along[paint].min() > 104
        assert abs(across[paint].mean()) < 2 and np.ptp(across[paint]) > 75
        stripe = ring & (np.abs(across)<5) & (along>113) & (green>213) & (blue>210)
        assert stripe.sum() >= 25
        print(name, 'shield arc pixels', paint.sum(), 'centre highlight', stripe.sum())
