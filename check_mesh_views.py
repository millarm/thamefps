"""Compare fixed camera captures across renderer-only changes."""
import argparse
from pathlib import Path
from check_frames import MAP_STOPS
import warnings

import numpy as np
import rasterio
from rasterio.errors import NotGeoreferencedWarning


VIEWS = ("aggregate", "boots", "business-park", "chinnor", "flags", "gameplay",
         "hall", "kerb", "lea-park", "market", "play-castle", "rail-arch",
         "refuge", "sash-centre", "stop-3", "stop-6")


SURFACES = ("bank", "chinnor", "gameplay", "hall", "market", "meadow",
            "rail-arch", "row-photo", "sash-left", "terrace",
            *(f"stop-{i}" for i in range(1, MAP_STOPS+1)),
            *(f"wall-{kind}-{i}" for kind in ("house","old","render") for i in (0,1)))


def load(path):
    with warnings.catch_warnings():
        warnings.simplefilter("ignore", NotGeoreferencedWarning)
        with rasterio.open(path) as src:
            return src.read([1, 2, 3]).astype(np.int16)


def compare(before, after, views=VIEWS):
    if before.resolve() == after.resolve():
        raise ValueError("Supply the saved reference directory and the new capture directory")
    failed = []
    different = total = 0
    if not views:
        raise ValueError("No reference images")
    for name in views:
        old, new = (load(folder / (name + ".png")) for folder in (before, after))
        if old.shape != new.shape:
            raise ValueError(f"{name} changed dimensions from {old.shape} to {new.shape}")
        delta = np.abs(old - new)
        per_pixel = delta.max(axis=0)
        different += np.count_nonzero(per_pixel)
        total += per_pixel.size
        changed = np.count_nonzero(per_pixel > 6)
        mean, peak = delta.mean(), delta.max()
        print(f"{name}: mean {mean:.6f}, max {peak}, {changed} pixels over six levels")
        # Allow sparse differences at shadow edges and in TextKit glyphs.
        if mean > 0.01 or changed > 0.0001 * new.shape[1] * new.shape[2] or peak > 64:
            failed.append(name)
    print(f"{different} of {total} pixels changed across {len(views)} views")
    if failed:
        raise SystemExit("Check captures for " + ", ".join(failed))


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("before", type=Path)
    parser.add_argument("after", type=Path, nargs="?", default=Path("build"))
    selection = parser.add_mutually_exclusive_group()
    selection.add_argument("--all", action="store_true", help="Check every PNG in the reference directory")
    selection.add_argument("--surfaces", action="store_true",
                        help="Check all Explore stops plus material and window close-ups")
    args = parser.parse_args()
    views = SURFACES if args.surfaces else VIEWS
    if args.all:
        views = sorted(p.stem for p in args.before.glob("*.png"))
    compare(args.before, args.after, views)
