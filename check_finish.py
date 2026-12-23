"""Check the finished picture against the plain one at three fixed views.

Draws both with --look. The finish may change light and colour only: edges
stay where they are, little detail is lost to black or white, and two runs
give the same picture.
"""
import subprocess

import numpy as np
import rasterio

APP = 'build/Thame.app/Contents/MacOS/Thame'
VIEWS = ['finish-hall:-60,-42,0,0,1.7,.06,70', 'finish-sun:178,330,150,350,1.7,.12,72', 'finish-street:150,155,60,82,1.7,.04,70']


def shots(*options):
    subprocess.run([APP, '--look', *options, *VIEWS], check=True, capture_output=True)
    out = []
    for view in VIEWS:
        with rasterio.open(f'build/{view.split(":")[0]}.png') as f:
            out.append(f.read([1, 2, 3]).astype(float))
    return out


def edges(image):
    grey = np.log(image.mean(0)+8)
    return np.hypot(np.diff(grey, axis=0)[:, :-1], np.diff(grey, axis=1)[:-1])


plain, finished, again = shots(), shots('--finish'), shots('--finish')
for view, p, f, g in zip(VIEWS, plain, finished, again):
    name = view.split(':')[0]
    # A few pixels on overlapping edges vary between runs, also in the plain picture.
    assert (abs(f-g).max(0) > 2).mean() < 1e-4, f'{name} differs between runs'
    assert abs(p-f).mean() > 8, f'{name} is not finished'
    ground = slice(f.shape[1]//2, None)
    dark, white = (f[:, ground].max(0) < 4).mean(), (f[:, ground].min(0) > 251).mean()
    assert dark < .02 and white < .02, f'{name} loses detail: {dark:.3f} black, {white:.3f} white'
    # Compare outlines below the skies, which are different paintings.
    a, b = edges(p)[ground], edges(f)[ground]
    match = np.corrcoef(a.ravel(), b.ravel())[0, 1]
    assert match > .75, f'{name} edges moved: {match:.2f}'
    print(f'{name}: outlines correlate {match:.3f}, {100*dark:.2f}% black, {100*white:.2f}% white')
