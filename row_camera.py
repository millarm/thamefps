"""Fit the three High Street façades in figure 35 of the council design code.

pdftoppm -f 49 -l 49 -scale-to 3000 -x 196 -y 203 -W 1026 -H 867 \
    -png -singlefile build/design.pdf build/sash/fig35
"""
from pathlib import Path

import numpy as np
from scipy.ndimage import gaussian_filter
from scipy.optimize import least_squares
from check_windows import height, load, read
from bank_camera import error

plans = {b['id']: np.array(b['points']) for b in load('town')['buildings']}
elev = np.array(load('survey')['elevation']).reshape(-1,311)/100
house, jetty, bay = 152495463, 152665091, 152495183
origin = plans[jetty][5]
axis = plans[jetty][6]-origin
axis /= np.linalg.norm(axis)
out = np.array([-axis[1],axis[0]])
ground = height(plans[jetty].mean(axis=0),elev)


def mark(key,x,y,z,px,py):
    i,j = {house:(0,5), jetty:(5,6), bay:(3,0)}[key]
    pts = plans[key]
    u = pts[j]-pts[i]
    u /= np.linalg.norm(u)
    d = pts[i]+x*u+z*np.array([-u[1],u[0]])-origin
    return [d@axis,y+height(pts.mean(axis=0),elev)-ground,d@out,px,py]


w = np.linalg.norm(plans[house][0]-plans[house][5])
b = np.linalg.norm(plans[bay][3]-plans[bay][0])
anchors = np.array([
    mark(house,0,8.71,.12,103,397),mark(house,w,8.71,.12,382,310),
    mark(house,0,.16,.08,96,731),mark(house,w,.16,.08,385,734),
    mark(jetty,4.16,7.74,.34,563,317),mark(jetty,2.28,2.74,.32,483,594),
    mark(jetty,2.28,.16,.05,487,736),mark(jetty,6.8,2.74,.32,711,568),
    mark(bay,b*.574,8.26,.094,836,250),mark(bay,b,.16,.01,956,727)
])
review = np.array([
    mark(house,w*.205,4.20,.08,154,562),mark(house,w*.50,4.20,.08,225,554),
    mark(house,w*.769,4.20,.08,307,538),mark(jetty,.99,4,.4,423,527),
    mark(jetty,4.49,4.325,.4,570,493),mark(jetty,4.77,1.765,.08,593,632),
    mark(bay,3.20,6.76,.17,845,330),mark(bay,3.17,4.325,.1,853,467),
    mark(bay,3.34,1.885,.58,854,622)
])


# Previous window centres in the same three frontage frames. Evaluate
# both sets from one pose so camera changes cannot improve the score.
previous = np.array([
    mark(key,x,y,z,px,py)
    for (key,x,y,z),(_,_,_,px,py) in zip([
        (house,w*.17,4.66,.08), (house,w*.50,4.66,.08), (house,w*.83,4.66,.08),
        (jetty,.99,4,.4), (jetty,4.13,4.255,.4), (jetty,4.44,1.655,.08),
        (bay,2.94,6.67,.17), (bay,2.89,4.225,.1), (bay,2.90,1.635,.58)
    ],review)
])


def residuals(v,points):
    centre = np.array([513,433.5])
    scale = 389/centre[1]
    normalised = points.copy()
    normalised[:,3:] = (points[:,3:]-centre)*scale+[550,389]
    return error(v,normalised)/scale


def skyline(path):
    # Both skies are bright blue. Blur out fine details, then locate the
    # first dark or warm surface in every column across the three houses.
    rgb = read(path)
    assert rgb.shape == (3,867,1026)
    signal = gaussian_filter(rgb[2]-.37*rgb[0],1.3)
    edge = np.argmax(signal[:,110:965] < 130,axis=0)
    assert 100 < edge.min() and edge.max() < 500, 'Check the figure 35 crop or sky'
    return edge


if __name__ == '__main__':
    # 20 m keeps the camera in front of the opposite range. The 1.04 m
    # lower bound uses the jetty datum. The road falls towards the eye.
    fit = least_squares(lambda v:residuals(v,anchors).ravel(),[7,15,1.67,-22,13,51],
                        bounds=([-12,6,1.04,-65,0,20],[24,20,2.1,50,35,90]))
    print('Camera local x, distance, height, yaw, pitch and vertical FOV',fit.x)
    for name,data in [('fit',anchors),('previous',previous),('review',review)]:
        diff = residuals(fit.x,data)
        dist = np.linalg.norm(diff,axis=1)
        print(name,'median and max in pixels',np.median(dist),np.max(dist))
        print(diff.round(1))

    reference = Path('build/sash/fig35.png')
    if reference.is_file():
        delta = abs(skyline(reference)-skyline('build/row-photo.png'))
        print('Roof silhouette in pixels, mean, median, 95th percentile, max',
              delta.mean(), *np.percentile(delta,[50,95,100]))
        assert delta.mean() < 15 and np.percentile(delta,95) < 35
