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
    # The red sign below the left basket also has more blue than green.
    # Require the same blue fraction as the Buttermarket flower check.
    y,x=np.where((r>g+27)&(b>g+12)&(r>b+4)&(b>r*.38))
    x,y=x/scale,y/scale
    centres=[]
    for i,(cx,cy,w,h) in enumerate(regions):
        keep=(abs(x-cx)<w)&(abs(y-cy)<h)
        assert keep.sum() >= (10 if scale==1 else 250), (i,keep.sum())
        centres.append([np.median(x[keep]),np.median(y[keep])])
    return np.array(centres)


def frontage(cam, path):
    """Measure the dark shafts against the same camera as the baskets."""
    from check_windows import read
    from scipy.ndimage import map_coordinates
    image = read(path).mean(axis=0)
    # Endpoints and light centre picked on the original Mynt Image portrait.
    # These points informed the dimensions but did not determine the pose.
    clicks = np.array([[204,371],[155,330],[314,364],[276,322],[363,267]])
    points = [[x,z,h] for x in (-1.56,1.56)
              for z,h in ((.39,4.68),(2.77,5.73))] + [[3.16,.35,7.75]]
    projected = project(cam,points)
    errors = np.linalg.norm(projected-clicks,axis=1)
    print('Flagstaff endpoints and light, distances in reference pixels',errors.round(2))
    assert max(errors)<18
    for a,b in projected[:4].reshape(2,2,2):
        # The render is twice the reference size. Avoid the bracket and
        # pale finial, then sample normal to the shaft through the window.
        normal = (b-a)[::-1]*[1,-1]/np.linalg.norm(b-a)
        mid = 2*(a+(b-a)*np.linspace(.15,.94,68)[:,None])-.5
        def scan(offset):
            return map_coordinates(image,(mid+offset*normal).T[::-1],order=1)
        # Search within six reference pixels of the predicted line. Use a
        # single offset along the full shaft to reject isolated dark edges.
        offsets = np.arange(-12,13)
        lines = np.array([scan(j) for j in offsets])
        best = offsets[np.argmin(np.median(lines,axis=1))]
        core = scan(best)
        edges = np.mean([scan(best+j) for j in (-9,-8,-7,7,8,9)],axis=0)
        contrast = np.median(edges-core)
        print('Flagstaff offset (px), median contrast, dark samples',
              best/2, round(contrast,2), (core<56).sum())
        assert contrast>25 and (core<56).sum()>=55
    # The wall light has a bright reflector with a dark lower lip.
    x,y = np.rint(projected[-1]*2).astype(int)
    strip = image[y-24:y+20,x-10:x+10].mean(axis=1)
    bright = np.argmax(strip)
    assert bright+8<len(strip) and strip[bright]-strip[bright+8:bright+16].min()>68


def bench_position(cam):
    # Intersect a ray through the apparent seat centre with an assumed
    # horizontal seat plane. This does not identify a particular OSM node.
    x,z = least_squares(lambda p: project(cam,[[*p,.64]])[0]-[276,553], [1,5]).x
    along = np.array([16.06,15.66])
    along /= np.linalg.norm(along)
    right = along[::-1]*[-1,1]
    seat = [-1.99,-1.94]+right*x-along*(11.35+z)
    print('Photo seat east/south (m)',seat.round(2),
          'distance to mapped seat (m)',round(np.linalg.norm(seat-[-14.29,-16.38]),2))


if __name__ == '__main__':
    c=fit()
    print("Camera and vertical field of view",c,np.degrees(2*np.arctan(384/c[-1])))
    errors=np.linalg.norm(project(c,anchors)-anchors[:,3:],axis=1)
    print("Building anchors median and max (px)",np.median(errors),max(errors))
    assert np.median(errors)<7 and max(errors)<35
    if len(sys.argv)>1:
        measured=flowers(sys.argv[1],1)
        assert np.allclose(measured,reference,atol=1),measured
    frontage(c,'build/hall-flowers.png')
    bench_position(c)
    centres=flowers('build/hall-flowers.png',2)
    offsets=np.linalg.norm(centres-reference,axis=1)
    print("Flower centres in reference pixels",centres)
    print("Centre distances (px)",offsets.round(2))
    assert np.max(offsets)<10 and np.median(offsets)<6
