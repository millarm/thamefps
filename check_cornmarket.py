"""Inspect the registered Cornmarket render and both sides of the arch."""
import numpy as np
from check_windows import read


def check():
    red, green, blue = read("build/bank-photo.png")
    assert green.shape == (778, 1100)
    y, x = np.indices(green.shape)
    # The blue panes survive the diagonal bars. Measure their centroid in
    # a neighbourhood of each manually picked centre in figure 8.
    for cx, cy in [(233, 196), (582, 157)]:
        pane = (np.hypot(x-cx, y-cy) < 22) & (blue > red+8) & (red < 80)
        assert pane.sum() > 200
        error = np.hypot(x[pane].mean()-cx, y[pane].mean()-cy)
        print("Gable window", cx, cy, "centroid error in pixels", round(error, 2))
        assert error < 5
    # Locate both inner jambs below the impost blocks. The view looks
    # obliquely into the passage, so the gate centre is not the arch centre.
    profile = red[553:605, 575:756].mean(axis=0)
    opening = np.where(profile < 78)[0] + 575
    print("Carriage opening edges", opening.min(), opening.max())
    assert 596 <= opening.min() <= 604 and 739 <= opening.max() <= 750
    assert len(opening) >= 132
    for cx, cy in [(167,353), (289,346), (399,339), (513,333), (661,322)]:
        band = green[cy-9:cy+10, cx-14:cx+14].mean(axis=1)
        assert abs(band.argmax()-9) <= 3 and band.max()-np.median(band) > 5
    # Inspect the common wall both from the street and near the back gate.
    # An automatic shop window used to break through at the second rib.
    for name, region in [("passage", (210,650,0,320)), ("bank-entry", (420,613,852,1080))]:
        frame = read("build/"+name+".png")
        assert frame.shape == (3,800,1200)
        t,b,l,r = region
        patch = frame[:, t:b, l:r]
        print(name, "brightest green on lining", patch[1].max())
        assert patch[1].max() < 90 and (patch[0]-patch[1]).mean() > 14


if __name__ == "__main__":
    check()
