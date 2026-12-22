"""Northwest Town Hall, council survey page 2. Scale page to 3000 px high.
Clicks measured after cropping at (450,625). Local x runs right facing the door.
"""
import sys

import numpy as np
from scipy.optimize import least_squares

# x, projection out from front, height above building datum, column, row
# Preserve the original registration across revisions. check_hall_roof.py
# projects the revised roof through this same camera.
anchors = np.array([
    [-4.85,-.135,.16, 5,1163],[4.85,-.135,.16,1338,1098],
    [-5.05,.05,8.45,227,133],[5.05,.05,8.45,1141,241],
    [0,.05,12.7,708,32],
    [-4.85,.02,3.94,147,575],[4.85,.02,3.94,1221,623],
    [-3.13,.14,1.08,305,972],[3.13,.14,1.08,1123,948],
    [-3.13,.14,4.92,368,489],[3.13,.14,4.92,1064,528],
    [0,.26,7.88,710,289],[0,.16,9.85,709,153],
    [0,.09,.18,751,1111],
])

def project(cam, pts):
    x,z,y,yaw,pitch,roll,focal = cam
    u,d,h = (pts[:,:3]-[x,z,y]).T
    r = np.cos(yaw)*u + np.sin(yaw)*d
    a = np.sin(yaw)*u - np.cos(yaw)*d
    b = h*np.cos(pitch) - a*np.sin(pitch)
    scale = focal / (a*np.cos(pitch) + h*np.sin(pitch))
    return np.c_[654 + scale*(r*np.cos(roll)+b*np.sin(roll)),
                 604 - scale*(b*np.cos(roll)-r*np.sin(roll))]

def fit():
    return least_squares(lambda c:(project(c,anchors)-anchors[:,3:]).ravel(),
                         [-1,8,1.7,.1,.33,0,1000]).x

# These details were not used to fit the camera. Some of these clicks informed
# the new dimensions. This measures registration, not independent validation.
clicks = np.array([
    [525,966],[993,958],[528,661],[953,677],[740,782],[743,690],
    [590,952],[900,952],[592,833],[881,833],[550,181],[557,83],
    [348,527],[1083,563],
])

# Column base, capital, arch crowns, notice and council plaque, sidelights,
# left pinnacle base and tip, centre of each iron bracket. The old lettering
# was misplaced, so measure the backing plate on both versions.
before = np.array([
    [-1.41,.405,1.08],[1.41,.405,1.08],[-1.41,.405,3.36],[1.41,.405,3.36],
    [0,.085,2.83],[0,.14,3.495],[-.952,.141,1.455],[.952,.141,1.455],
    [-.977,.092,2.31],[.977,.092,2.31],[-1.41,.355,8.585],[-1.41,.259,9.40],
    [-3.13,.63,4.76],[3.13,.63,4.76],
])
after = np.array([
    [-1.56,.371,1.2],[1.56,.371,1.2],[-1.56,.371,3.26],[1.56,.371,3.26],
    [0,.194,2.494],[0,.205,3.10],[-1.081,.149,1.28],[1.081,.149,1.28],
    [-1.081,.187,2.136],[1.081,.187,2.136],[-1.56,.415,8.585],[-1.56,.275,10.06],
    [-3.16,.39,4.4],[3.16,.39,4.4],
])

def check_frame(cam):
    """Check that the actual raster follows the fitted camera, including depth."""
    from check_windows import read
    rgb = read('build/hall-market.png')
    assert rgb.shape == (3, 1218, 1780)
    red, green, blue = rgb
    stone = ((red > 150) & (green > 126) & (blue > 107) &
             (red > blue) & (red-blue < 79))
    # The render includes the margins outside the smaller click crop.
    offset = np.array([236, 5])
    # The right shaft receives the hanging baskets' shadow. Separate
    # limestone from red brick by relative colour, then verify both
    # silhouette edges against the projected 290 mm cylinder.
    # Deep shade removes the warm direct light. Accept the darker
    # neutral edge only if all three channels are close together.
    lit_or_shaded = ((red > 123) & (blue > 105)) | (
        (blue > 82) & (red-blue < red*.11) & (red-green < red*.055))
    shaft = (lit_or_shaded & (red > blue) &
             (red-blue < red*.235) & (red-green < red*.13))
    theta = np.arange(64) * (2*np.pi/64)
    for side in (-1, 1):
        for h in (1.45, 1.93, 2.45, 2.88):
            x, y = np.rint(project(cam, np.array([[side*1.56, .371, h]]))[0]+offset).astype(int)
            section = np.c_[side*1.56+.145*np.cos(theta), .226+.145*np.sin(theta),
                            np.full_like(theta, h)]
            rim = project(cam, section)[:,0]+offset[0]
            row = shaft[y, x-48:x+49]
            assert row[48], (x, y)
            left = x - np.flatnonzero(~row[48::-1])[0] + 1
            right = x + np.flatnonzero(~row[48:])[0] - 1
            assert abs(left-rim.min()) < 6 and abs(right-rim.max()) < 6, (x, y, left, right)
    # Centre of the dark door head below the pale inner arch.
    x, y = np.rint(project(cam, after)[4]+offset).astype(int)
    edge = np.where((blue[:, x] > red[:, x]) & (red[:, x] < 60) &
                    (np.arange(len(red)) > y-25))[0][0]
    assert abs(edge-y) < 9 and stone[y-5, x]
    notice, plaque = np.rint(project(cam, after)[6:8]+offset).astype(int)
    for (x,y), paper in [(notice, True), (plaque, False)]:
        r,g,b = rgb[:,y-25:y+25,x-12:x+12]
        if paper:
            assert np.mean((b>155) & (b>r)) > .55
        else:
            assert np.mean((r>b+25) & (r<145)) > .5
    print('Rendered shaft profiles, arch crown, notice and bronze plaque verified')


if __name__ == '__main__':
    c=fit()
    print('Pose, focal length and vertical field of view', c, np.degrees(2*np.arctan(609/c[-1])))
    errors = []
    for name,points,pixels in [('camera',anchors,anchors[:,3:]),
                               ('original',before,clicks),('revised',after,clicks)]:
        error = np.linalg.norm(project(c,points)-pixels,axis=1)
        print(name, 'median', round(np.median(error),1), 'max', round(max(error),1))
        print(error.round(1))
        errors.append(error)
    assert np.all(errors[2] < errors[1])
    assert np.median(errors[2]) < 22
    if '--render' in sys.argv:
        check_frame(c)
