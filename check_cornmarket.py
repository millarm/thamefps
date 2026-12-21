"""Inspect the registered Cornmarket render and both sides of the arch."""
import sys

import numpy as np
from scipy.signal import find_peaks
from check_windows import read


def frontage(rgb):
    """Samples in figure 8's 1100 × 778 camera, without moving the crop."""
    assert rgb.shape == (3,778,1100)
    gray = rgb.mean(axis=0)
    # Use the central part of each opening to exclude most stonework.
    left = gray[525:589,262:314].mean()
    display = gray[525:589,368:421].mean()
    door = gray[551:637,482:537].mean()
    return np.array([left,display,door])


def check_display(rgb, photo=None):
    reference = np.array([100.24,146.37,33.19])
    if photo:
        observed = frontage(read(photo))
        np.testing.assert_allclose(observed,reference,atol=2)
    left,display,door = frontage(rgb)
    print("Cornmarket left window, pale display and door",frontage(rgb).round(2),
          "photo",reference)
    assert display>left>door
    contrast = (display-left)/(display-door)
    expected = (reference[1]-reference[0])/(reference[1]-reference[2])
    print("Display contrast relative to door",round(contrast,3),"photo",round(expected,3))
    assert abs(contrast-expected)<0.25


def check_sheets():
    # The paper layout is an interpretation. Verify that each suspended
    # sheet still resolves separately behind the reflective surface.
    gray = read("build/bank-display.png").mean(axis=0)
    for y,end,counts in [(210,360,[7,8]), (448,565,[5,6])]:
        for x,count in zip([490,676],counts):
            profile = gray[y:end,x-46:x+46].mean(axis=1)
            rows,_ = find_peaks(-profile,distance=11,prominence=23)
            print("Display sheet",x,y,"lines",rows+y)
            assert len(rows)==count and np.all((np.diff(rows)>=13)&(np.diff(rows)<=21))


def check_plate(rgb):
    # The green face lies between a dark downpipe and the door. Sample
    # most of its height so the pale horizontal strokes do not split it.
    r,g,b = rgb[:,441:539,350:490]
    green = (g>r+10)&(g>b+3)&(r<55)
    columns = np.flatnonzero(green.mean(axis=0)>.55)+350
    assert len(columns)>0, "Missing entrance plaque"
    print("Green plaque columns",columns[0],columns[-1],len(columns))
    assert 43<=len(columns)<=55 and np.diff(columns).max()==1, "Obstructed entrance plaque"


def check(photo=None):
    rgb = read("build/bank-photo.png")
    check_display(rgb,photo)
    check_sheets()
    red, green, blue = rgb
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
    # A single shaded brick can also cross the threshold. Only a
    # continuous dark run can span the opening between the two jambs.
    dark = np.where(profile < 78)[0] + 575
    opening = max(np.split(dark, np.where(np.diff(dark) > 1)[0]+1), key=len)
    assert len(opening) >= 132
    print("Carriage opening edges", opening.min(), opening.max())
    assert 596 <= opening.min() <= 604 and 739 <= opening.max() <= 750
    for cx, cy in [(167,353), (289,346), (399,339), (513,333), (661,322)]:
        band = green[cy-9:cy+10, cx-14:cx+14].mean(axis=1)
        assert abs(band.argmax()-9) <= 3 and band.max()-np.median(band) > 5
    # Inspect the common wall both from the street and near the back gate.
    # An automatic shop window used to break through at the second rib.
    for name, region in [("passage", (210,650,0,320)), ("bank-entry", (420,613,852,1080))]:
        frame = read("build/"+name+".png")
        assert frame.shape == (3,800,1200)
        if name=="bank-entry":
            check_plate(frame)
        t,b,l,r = region
        patch = frame[:, t:b, l:r]
        print(name, "brightest green on lining", patch[1].max())
        assert patch[1].max() < 90 and (patch[0]-patch[1]).mean() > 14


if __name__ == "__main__":
    check(sys.argv[1] if len(sys.argv)>1 else None)
