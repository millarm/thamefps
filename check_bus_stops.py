"""Check both sign faces visible from each approach camera in --test --render."""
import argparse
from pathlib import Path

import numpy as np
from check_windows import read, load


def check(csv=None):
    stops = load("stops")
    assert len({s['code'] for s in stops}) == len(stops) == 31
    if csv:
        from bus_stops import fit
        with csv.open(encoding="utf-8-sig", newline="") as src:
            assert fit(src) == stops, "NaPTAN extract or kerb fit has changed"
    shifts = []
    for stop in stops:
        code = stop['code']
        shifts.append(np.linalg.norm(np.subtract(stop['p'], stop['source'])))
        assert abs(np.linalg.norm(stop['axis'])-1) < 1e-6
        red, green, blue = read(f"build/stop-{code}.png")
        assert green.shape == (576, 768)
        # Test the green name stripe and the separate case header, then
        # check the alternating printed and plain bands on the case sheet.
        ink = (green-red > 16) & (green-blue > 4)
        if code == '340001619OUT':
            flag = ink[133:149, 343:368]
            case = ink[284:298, 335:366]
            paper = green[302:359, 350]
            # East Street's gable rises into the sky above the eaves.
            brick = (red-green > 20) & (red-blue > 18)
            assert brick[128:174, 245:320].mean() > .70
            assert brick[54:80, 310:360].mean() < .05
        else:
            flag = ink[91:112, 385:419]
            case = ink[287:300, 373:409]
            paper = green[309:375, 393]
        assert flag.sum() >= 80 and case.sum() >= 80, (code, flag.sum(), case.sum())
        assert paper.std() > 8, (code, paper.std())
    print(len(stops), "visible flags and timetable cases. Median and maximum displacement",
          np.round([np.median(shifts), max(shifts)], 3), "m")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("csv", type=Path, nargs="?")
    check(parser.parse_args().csv)
