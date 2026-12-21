"""Town Hall from Mynt Image's Thame page. Clicks in the 576 × 768 portrait.
https://www.myntimage.co.uk/s/cc_images/cache_40510944.jpg
Use the same axes as the council survey fit, with the original optical centre.
"""
import sys

import numpy as np
from scipy.optimize import least_squares
from market_camera import project as market_project

def project(cam, xyz):
    return market_project(cam, np.asarray(xyz)) + [288-654,384-604]

# The flowers and ironwork are excluded from the camera fit.
# Preserve the original registration across revisions. check_hall_roof.py
# projects the revised roof through this same camera.
anchors = np.array([
    [0,.05,12.7,274,151], [5.05,.05,8.45,427,232],
    [-1.56,.275,10.06,210,204],[1.56,.275,10.06,317,187],
    [-3.16,.14,4.92,166,376],[3.16,.14,4.92,365,368],
    [-3.16,.14,1.08,160,509],[3.16,.14,1.08,367,511],
    [0,.09,.18,249,543], [0,.26,7.88,265,285],
    [-1.56,.371,3.26,198,425],[1.56,.371,3.26,310,424],
    [-1.56,.371,1.2,194,507],[1.56,.371,1.2,311,507],
    [4.85,-.135,3.94,428,403], [4.85,-.135,8.3,424,252],
    [4.85,-19.69,8.45,498,353],
])

def fit():
    return least_squares(lambda c:(project(c,anchors)-anchors[:,3:]).ravel(),
                         [8,17,1.65,-.4,.22,0,660],loss='soft_l1',f_scale=3).x


# Four regions identified on the reference. The last two pairs are seen
# obliquely, so two bowls can overlap almost completely.
regions = [(151,413,39,24),(361,409,39,25),(470,426,21,28),(506,448,18,16)]
reference = np.array([[151.5,406],[354,400],[482,420],[512,440]])

def flowers(path, scale):
    from check_windows import read
    rgb=read(path)
    assert rgb.shape == (3,768*scale,576*scale)
    r,g,b=rgb
    y,x=np.where((r>g+27)&(b>g+12)&(r>b+4))
    x,y=x/scale,y/scale
    centres=[]
    for i,(cx,cy,w,h) in enumerate(regions):
        keep=(abs(x-cx)<w)&(abs(y-cy)<h)
        assert keep.sum() >= (10 if scale==1 else 250), (i,keep.sum())
        centres.append([np.median(x[keep]),np.median(y[keep])])
    return np.array(centres)

if __name__ == '__main__':
    c=fit()
    print("Camera and vertical field of view",c,np.degrees(2*np.arctan(384/c[-1])))
    errors=np.linalg.norm(project(c,anchors)-anchors[:,3:],axis=1)
    print("Building anchors median and max (px)",np.median(errors),max(errors))
    assert np.median(errors)<7 and max(errors)<35
    if len(sys.argv)>1:
        measured=flowers(sys.argv[1],1)
        assert np.allclose(measured,reference,atol=1),measured
    centres=flowers('build/hall-flowers.png',2)
    offsets=np.linalg.norm(centres-reference,axis=1)
    print("Flower centres in reference pixels",centres)
    print("Centre distances (px)",offsets.round(2))
    assert np.max(offsets)<10 and np.median(offsets)<6
