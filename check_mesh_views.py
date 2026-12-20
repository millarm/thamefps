"""Compare fixed camera captures across renderer-only changes."""
import argparse
from pathlib import Path
import warnings

import numpy as np
import rasterio
from rasterio.errors import NotGeoreferencedWarning


VIEWS = ("aggregate", "boots", "business-park", "chinnor", "flags", "gameplay",
         "hall", "kerb", "lea-park", "market", "play-castle", "rail-arch",
         "refuge", "sash-centre", "stop-3", "stop-6")


def load(path):
    with warnings.catch_warnings():
        warnings.simplefilter("ignore", NotGeoreferencedWarning)
        with rasterio.open(path) as src:
            return src.read([1, 2, 3]).astype(np.int16)


def compare(before, after):
    if before.resolve() == after.resolve():
        raise ValueError("Supply the saved reference directory and the new capture directory")
    failed = []
    for name in VIEWS:
        old, new = (load(folder / (name + ".png")) for folder in (before, after))
        if old.shape != new.shape:
            raise ValueError(f"{name} changed dimensions from {old.shape} to {new.shape}")
        delta = np.abs(old - new)
        changed = np.count_nonzero(delta.max(axis=0) > 6)
        mean, peak = delta.mean(), delta.max()
        print(f"{name}: mean {mean:.6f}, max {peak}, {changed} pixels over six levels")
        # Allow sparse differences at shadow edges and in TextKit glyphs.
        if mean > 0.01 or changed > 0.0001 * new.shape[1] * new.shape[2] or peak > 64:
            failed.append(name)
    if failed:
        raise SystemExit("Check captures for " + ", ".join(failed))


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("before", type=Path)
    parser.add_argument("after", type=Path, nargs="?", default=Path("build"))
    args = parser.parse_args()
    compare(args.before, args.after)
