"""Compare native material sampling with 3 × 3 pixel averages in linear light."""
import numpy as np
from check_windows import read


def frame(mode, site, phase, scale):
    rgb = read(f'build/grain-{mode}-{site}-{phase}-{scale}.png') / 255
    assert rgb.shape == (3, 480*scale, 800*scale)
    linear = np.where(rgb <= .04045, rgb / 12.92, ((rgb+.055)/1.055)**2.4)
    avg = linear.reshape(3, 480, scale, 800, scale).mean(axis=(2, 4))
    srgb = np.where(avg <= .0031308, 12.92*avg, 1.055*avg**(1/2.4)-.055)
    return np.einsum('ijk,i->jk', srgb*255, [.2126, .7152, .0722])


def rms(x):
    return np.sqrt(np.mean(x*x))


def check(site):
    errors = []
    for phase in [0, 1]:
        # All pixels count, including the silhouettes of railings, trees,
        # benches and slide. Both modes use the same material colours.
        target = frame('point', site, phase, 3)
        point = frame('point', site, phase, 1)
        filtered = frame('filtered', site, phase, 1)
        high = frame('filtered', site, phase, 3)
        raw, new = point-target, filtered-target
        errors.append((raw, new))
        cap = {'close': .62, 'mat': .93, 'park': .97, 'bank': 1.0}[site]
        assert rms(new) < cap*rms(raw), (site, phase, rms(raw), rms(new))
        assert abs(new.mean()) < 1 and rms(high-target) < 1.4
        assert abs((filtered-point).mean()) < .25
        print(site, phase, 'RMS point / filtered / high-res filtered, mean shift',
              np.round([rms(raw), rms(new), rms(high-target), new.mean()], 3))
        if site == 'mat':
            # Three areas down the central black path, away from the junction.
            for y in [135, 275, 420]:
                patch = np.s_[y-24:y+24, 370:430]
                assert 54 < filtered[patch].mean() < 60
                assert rms(new[patch]) < .82*rms(raw[patch])
                print('path', y, 'mean, std, point and filtered RMS', np.round([
                    filtered[patch].mean(), filtered[patch].std(),
                    rms(raw[patch]), rms(new[patch])], 2))
        if site == 'close':
            centre = np.s_[40:440, 100:700]
            fine = [np.std(np.diff(x[centre], axis=1)) for x in (target, point, filtered)]
            assert 2.5 < fine[0] < 4 and .78 < fine[2]/fine[0] < 1.1
            print('near relief', np.round(fine, 3))
    # A perfect result would change by the same amount as the reference
    # after a 7 mm lateral translation, including subpixel occlusion.
    old, new = (rms(a-b) for a, b in zip(*errors))
    assert new < old * (.99 if site == 'bank' else .94)
    print(site, 'change error', round(old, 3), round(new, 3))


if __name__ == '__main__':
    for name in ['close', 'mat', 'park', 'bank']:
        check(name)
