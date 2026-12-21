"""Image checks for High Street tracers after a horizontal mouse drag."""
from pathlib import Path
import numpy as np
from PIL import Image


def pulse(side, tick, prefix="tracer"):
    with Image.open(Path("build") / f"{prefix}-{side}-{tick}.png") as image:
        assert image.size == (1024, 576)
        red, green, blue = np.asarray(image.convert("RGB"), float).transpose(2, 0, 1)
    return (green > 210) & (blue > 220) & (blue-red > 37)


def check(side):
    # Both views show the same road strike. A left turn places the
    # strike to the right of the gun. Reverse this for the right turn.
    # Avoid the glowing cell, foregrip, portal and HUD in both regions.
    if side == "left":
        path, gap = slice(648, 698), slice(599, 638)
    else:
        path, gap = slice(365, 443), slice(464, 528)
    fade = []
    for tick in (0, 2, 4, 6):
        frame = pulse(side, tick)
        reference = pulse(side, tick, "no-beam")
        # Reject the contact glow and debris shared by both images.
        trace = (frame & ~reference)[312:371, path]
        count = int(trace.sum())
        bridge = int(frame[312:365, gap].sum())
        print(side, tick, "trail pixels", count, "between trail and barrel", bridge)
        # A beam anchored to the rotated barrel crosses this gap.
        assert bridge < 6
        if tick < 4:
            assert trace.any(axis=0).sum() > 10
            assert frame[321:376, 535:594].sum() > 25
        if tick == 6:
            assert frame[321:376, 535:594].sum() == 0
            assert np.array_equal(frame, reference)
        fade.append(count)
    assert fade[0] > fade[1] > fade[2] >= fade[3] == 0


if __name__ == "__main__":
    check("left")
    check("right")
