"""Check southwest vegetation against unused cells and camera-space first returns."""
import argparse
from pathlib import Path

import numpy as np
from rasterio.features import rasterize
from scipy.ndimage import uniform_filter
import shapely as sh

from check_windows import height, read as image
from fringe import bounds, inputs, read
from scrub import data, fit


def coverage():
    args = data()
    grid, en, _, h, split, hold, zone, covered, keep = args
    roots = np.array(read('scrub'))
    assert np.array_equal(roots, fit(*args))
    points = sh.points(*en(*roots[:, :2].T))
    assert np.all(sh.distance(points, keep) > roots[:, 3]*1.35+.64)
    inside = sh.contains_xy(sh.Polygon(read('town')['boundary']), *roots[:, :2].T)
    print('Clumps inside, outside and taller than 5 m inside', inside.sum(),
          (~inside).sum(), (inside & (roots[:, 2]>5)).sum())
    extra = rasterize([(p, 1) for p in sh.buffer(points, roots[:, 3])],
                      out_shape=h.shape, transform=grid, dtype='uint8') > 0
    test = zone & hold
    vegetation = (h>.9) & (uniform_filter(split.astype(float), 5)>.115)
    goal = (test & vegetation).sum()
    print('Reserved candidate cells', goal)
    for mask in [covered, covered | extra]:
        print('Covered, spill', (mask & vegetation & test).sum(), (mask & ~vegetation & test).sum())
    gain = extra & ~covered & test
    assert (gain & vegetation).sum() > .15*goal
    assert (gain & vegetation).sum() > 4*(gain & ~vegetation).sum()


def cameras(before):
    _, en, local, _, (_, first, _) = inputs()
    elevation = np.array(read('survey')['elevation']).reshape(-1,311)/100
    focal = 400/np.tan(np.deg2rad(53/2))
    plans = read('build/fields')
    for name, field, along, side, aim, pitch in [
        ('rugby', 1, 31, -7, 50, .098),
        ('scrub-south', 1, 43, 12, 96, .015),
        ('scrub-west', 0, -12, -27, -12, .016)]:
        a, b, d, c = np.array(plans[field])
        u, v = (c-a)/np.linalg.norm(c-a), (b-a)/np.linalg.norm(b-a)
        p = (a+d)/2+u*along+v*side
        forward = (a+d)/2+u*aim-p
        forward /= np.linalg.norm(forward)
        right = forward[::-1]*[-1, 1]
        e,n = en(*p)
        i,j = int(bounds[3]-n), int(e-bounds[0])
        rows,cols = np.mgrid[i-355:i+356,j-355:j+356]
        x,z = local(bounds[0]+cols+.5,bounds[3]-rows-.5)
        delta = np.stack((x-p[0],z-p[1]),axis=-1)
        dist = np.linalg.norm(delta,axis=-1)
        rise = first[rows,cols]-height(p,elevation)-(1.7 if name=='rugby' else 1.67)
        axis = np.sum(delta*forward, axis=-1)
        depth = axis*np.cos(pitch)+rise*np.sin(pitch)
        up = rise*np.cos(pitch)-axis*np.sin(pitch)
        lateral = np.sum(delta*right, axis=-1)
        ok = (dist<350)&(dist>10)&(depth>0)&(np.abs(lateral)*focal < depth*600)
        bins = ((600+focal*lateral[ok]/depth[ok])/10).astype(int)
        skyline = np.full(120,np.inf)
        np.minimum.at(skyline,bins,399.5-focal*up[ok]/depth[ok])
        errors = []
        for directory in ([before] if before else [])+[Path('build')]:
            rgb = image(directory/(name+'.png'))
            assert rgb.shape == (3,800,1200)
            crest = np.argmax((rgb[2]<185)&(rgb[0]<189),axis=0).reshape(120,10).min(axis=1)
            error = np.abs(crest-skyline)
            errors.append(error.mean())
            print(name, directory, 'mean, median, p90 pixel error',
                  np.round([error.mean(), *np.percentile(error,[50,90])],2))
        # The rugby goal crosses the sky and is absent from much of the
        # scan, so retain the occlusion error rather than masking the posts.
        assert errors[-1] < (13 if name == 'rugby' else 8.5)
        if before:
            assert errors[-1] < errors[0], name


if __name__ == '__main__':
    parser = argparse.ArgumentParser()
    parser.add_argument('--before',type=Path)
    coverage()
    cameras(parser.parse_args().before)
