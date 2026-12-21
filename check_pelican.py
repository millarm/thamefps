"""Measure both Cornmarket posts in the fixed --test --render views."""
from pathlib import Path

import numpy as np
from PIL import Image


def read(view, phase):
    with Image.open(Path("build") / f"pelican-{view}-{phase}.png") as image:
        assert image.size == (1024, 576)
        return np.array(image.convert("RGB"), dtype=np.int16)


def lit(image, box, colour, minimum):
    x, y, w, h = box
    r, g, b = image[y:y+h, x:x+w].transpose(2, 0, 1)
    masks = {
        "red": (r > 225) & (g < 105) & (b < 96),
        "amber": (r > 225) & (g > 145) & (g < 212) & (b < 110),
        "green": (g > 225) & (r < 130) & (b > 110),
    }
    return np.count_nonzero(masks[colour]) >= minimum


def check():
    idle = read("post", "idle")
    for phase, traffic, pedestrian, wait in [
        ("idle", "green", "red", False),
        ("wait", "green", "red", True),
        ("amber", "amber", "red", True),
        ("stop", "red", "red", True),
        ("walk", "red", "green", False),
        ("dark", None, None, False),
        ("flash", "amber", "green", False),
        ("reset", "green", "red", False),
    ]:
        road, post = read("road", phase), read("post", phase)
        for colour, y in (("red", 140), ("amber", 213), ("green", 286)):
            assert lit(road, (460, y, 52, 55), colour, 850) == (colour == traffic), (phase, colour)
        # The road view faces the opposite pole from the post close-up.
        for colour, y, far_y in (("red", 102, 367), ("green", 190, 433)):
            for image, box, minimum in [(post, (480, y, 64, 76), 650),
                                        (road, (562, far_y, 24, 60), 65)]:
                assert lit(image, box, colour, minimum) == (colour == pedestrian), (phase, colour)
        delta = np.max(np.abs(post - idle), axis=2)
        text = np.count_nonzero(delta[370:395, 531:568] > 30)
        cap = np.count_nonzero(delta[407:450, 531:568] > 30)
        assert (text > 80) == wait, (phase, text)
        assert (cap > 20) == (phase == "wait"), (phase, cap)
        print(f"{phase:6}  traffic {str(traffic):5}  pedestrian {str(pedestrian):5}  WAIT {text}  cap {cap}")


if __name__ == "__main__":
    check()
