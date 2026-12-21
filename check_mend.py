"""Cross-check No. 12 Cornmarket against the survey and fixed Metal views."""
import argparse
import json
from pathlib import Path

import numpy as np
from PIL import Image
from pyproj import Transformer
import rasterio


def check_survey():
    town = json.loads(Path("town.json").read_text())
    plan = next(b["points"] for b in town["buildings"] if b["id"] == 950078057)
    a, b = np.array(plan)[[0, -1]]
    width = np.linalg.norm(b - a)
    assert 9.85 < width < 9.86
    u = (b - a) / width
    n = np.array([-u[1], u[0]])
    depth = np.arange(1, 7)
    stations = a + np.arange(.25, width, 1)[:, None] * u - n * depth[:, None, None]
    lon, lat = town["origin"]
    gx, gy = Transformer.from_crs(4326, 27700, always_xy=True).transform(
        lon + stations[:, :, 0] / 69060, lat - stations[:, :, 1] / 111260)

    def grid(path):
        with rasterio.open(path) as src:
            assert src.crs.to_epsg() == 27700
            heights = [v[0] for v in src.sample(zip(gx.flat, gy.flat))]
            return np.float64(heights).reshape(gx.shape)

    heights = grid("build/surface.tif") - grid("build/ground.tif")
    median = np.median(heights, axis=1)
    # Centre of each metre band compared with the piecewise roof profile.
    model = np.interp(depth, [0, 3.55, 6.48], [5.84, 8.24, 5.64])
    error = abs(median - model)
    print("Survey medians", median.round(2), "profile error in metres", error.round(2))
    assert error.max() < .4 and error.mean() < .25


def spans(mask):
    return np.flatnonzero(np.diff(np.r_[False, mask, False])).reshape(-1, 2)


def read(name):
    with Image.open(f"build/{name}.png") as image:
        assert image.size == (1200, 800)
        return np.array(image.convert("RGB"), dtype=float)


def reference_posts(photo):
    # Bright strips in the 227 x 121 source, left to right. The middle
    # pair frame the closed door beyond the two angled display returns.
    expected = np.array([17.5, 86, 98.5, 126, 134.5, 213.5])
    if photo:
        with Image.open(photo) as image:
            assert image.size == (227, 121)
            rgb = np.asarray(image.convert("RGB"), float)
            light = rgb[31:71].mean(axis=2)
        measured = spans((light > 140).mean(axis=0) > .7).mean(axis=1)
        assert np.array_equal(expected, measured), measured
        print("Photo display to trim brightness", light[1:33, 23:78].mean() /
              rgb[23:26, 23:78].mean())
    return expected


def relative(x):
    return (x - x[0]) / (x[-1] - x[0])


def shop_posts(shop):
    pixels = shop[338:536]
    pale = (pixels.mean(axis=2) > 110) & (np.ptp(pixels, axis=2) < 25)
    frames = spans(pale.mean(axis=0) > .8)
    return frames[np.diff(frames, axis=1).ravel() > 5].mean(axis=1)


def check_goods():
    # Project the two display racks through the actual pavement camera.
    from check_windows import height
    town = json.loads(Path("town.json").read_text())
    plan = next(b["points"] for b in town["buildings"] if b["id"] == 950078057)
    a, b = np.array(plan)[[0, -1]]
    u = (b-a)/np.linalg.norm(b-a)
    n = np.array([-u[1], u[0]])
    grid = np.array(json.loads(Path('survey.json').read_text())['elevation']).reshape(-1, 311)/100
    floor = height((a+b)/2, grid)

    def camera(x, z, pitch):
        eye = height(a+u*x+n*z, grid)+1.67-floor
        c, s = np.cos(pitch), np.sin(pitch)
        focal = 400/np.tan(np.deg2rad(47)/2)

        def project(dx, dz, y):
            depth = (z-dz)*c+(y-eye)*s
            return (600+focal*(dx-x)/depth, 400-focal*((y-eye)*c-(z-dz)*s)/depth)
        return project

    project = camera(8.30, 2.72, -.135)
    goods = read('mend-watches').mean(axis=2)
    yy, xx = np.mgrid[:800, :1200]+.5
    def patch(x, y, radius):
        y0, x0 = int(y)-18, int(x)-18
        box = np.s_[y0:y0+37, x0:x0+37]
        r = np.hypot(xx[box]-x, yy[box]-y)
        return goods[box][r < radius].mean(), goods[box][(r > radius+2) & (r < radius+5)].mean()

    differences = []
    for i, j in np.ndindex(4, 5):
        x, y = project(8.28-.686+(j-2)*.186, -.124, .935+i*.333)
        dial, rim = patch(x, y, 9.5)
        differences.append((dial-rim)*(-1 if (i+j)%2 else 1))
    keys, spaces = [], []
    for i, j in np.ndindex(7, 8):
        x, y = project(8.28+.671-.364+j*.104, -.31, 1.091+i*.168)
        head, background = patch(x, y, 9)
        (spaces if (i*3+j*5)%11 == 0 else keys).append(head-background)
    print("Watch contrasts", np.round(differences, 1))
    print("Key contrasts", np.percentile(keys, [0, 50, 100]), "empty hooks", np.round(spaces, 1))
    assert min(differences) > 5 and min(keys) > max(spaces)+5
    project = camera(4.15, 2.56, -.155)
    leather = read('mend-leather').mean(axis=2)
    caps = []
    for j in range(7):
        x = 4.15-.983+.104*j
        y = .89+.027*(j%3)
        def sample(h):
            col, row = np.rint(project(x, .019, h)).astype(int)
            return leather[row-3:row+4, col-5:col+6].mean()
        caps.append(sample(y+.024)-sample(y-.016))
    print("Bottle cap contrasts", np.round(caps, 1))
    assert min(caps) > 12


def check_render(photo):
    front = read("mend")
    # Locate the two cool sash groups against the brick, then the painted
    # mullions separating three lights within each opening.
    row = front[345:382, 270:909].mean(axis=0)
    bays = spans(row[:, 0] - row[:, 2] < 21)
    bays = bays[np.diff(bays, axis=1).ravel() > 80]
    assert len(bays) == 2
    for start, end in bays:
        trim = spans(row[start:end].mean(axis=1) > 120)
        centres = trim.mean(axis=1) / (end - start)
        inner = centres[(centres > .1) & (centres < .9)]
        assert len(inner) == 2 and max(abs(inner - [.26, .74])) < .05
    # Find the silhouette on either side of the stack.
    sky = front[:270, 320:870, 2] > front[:270, 320:870, 0]
    skyline = np.argmax(~sky, axis=0)
    assert 210 < np.median(skyline) < 225
    stack, = spans(skyline < 190)
    assert 35 < stack[1] - stack[0] < 65 and stack.mean() < len(skyline) / 2

    shop = read("mend-shop")
    reference = reference_posts(photo)
    posts = shop_posts(shop)
    print("Display and door posts", posts)
    assert len(posts) == 6
    error = abs(relative(posts) - relative(reference))
    print("Window bays", bays + 270, "offsets as fractions of shop width", error.round(4))
    assert max(error) < .016
    # Match the upper left display to the bright trim above the glass.
    # This detects reverting to the more reflective standard shader.
    ratio = shop[300:490, 88:388].mean()/shop[263:276, 88:388].mean()
    print("Rendered display to trim brightness", ratio)
    assert .28 < ratio < .55


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--photo", help="Original Bob Denton street view, 227 by 121 pixels")
    args = parser.parse_args()
    check_survey()
    check_render(args.photo)
    check_goods()
