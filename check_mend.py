"""Cross-check No. 12 Cornmarket against the survey and fixed Metal views."""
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


def check_render():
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
    r, g, b = shop[502:560].mean(axis=0).T
    frames = spans((r > 110) & (b > 104) & (abs(r - b) < 20))
    jambs = frames[np.diff(frames, axis=1).ravel() > 12].mean(axis=1)
    assert len(jambs) == 4
    # Hand-read jambs in the 227 px wide Bob Denton photograph.
    # Normalize by the two outside posts to remove crop and scale.
    reference = np.array([14, 87, 127, 211])
    def relative(x):
        return (x - x[0]) / (x[-1] - x[0])
    error = abs(relative(jambs) - relative(reference))
    print("Window bays", bays + 270, "doorway offsets as fractions of shop width", error.round(3))
    assert max(error) < .045


if __name__ == "__main__":
    check_survey()
    check_render()
