"""Croft Cottage registration against Fig. 33 in the Thame Design Code.

pdftoppm -f 47 -l 47 -scale-to 2500 -x 1250 -y 480 -W 1210 -H 1110 \
    -singlefile -png build/design.pdf build/bell-frames
Resize the crop to 760 x 697. Only the six camera parameters are fitted.
"""
import numpy as np
from scipy.optimize import least_squares
from bank_camera import error

# Local frontage distance, height, normal offset, photograph pixel x and y.
anchors=np.array([
    [0,4.39,.19,14,330],[9.31,4.39,.19,757,312],
    [0,7.51,-3.17,145,108],[9.31,7.51,-3.17,747,51],
    [0,.15,.038,3,632],[9.31,.15,.038,755,677],
    [4.74,.174,.18,373,652],[4.74,2.32,.19,376,477],
])
review=np.array([
    [2.81,1.64,.15,224,530],[6.36,1.64,.15,505,538],
    [1.00,3.695,.18,85,371],[3.79,3.695,.18,298,363],
    [7.29,3.695,.18,583,362],[3.79,1.65,.153,298,535],
])

def residuals(v,points):
    # Express both pixel axes in the coordinate system of bank_camera.error.
    centre=np.array([380,348.5])
    scale=389/centre[1]
    normalised=points.copy()
    normalised[:,3:]=(points[:,3:]-centre)*scale+[550,389]
    return error(v,normalised)/scale

if __name__=='__main__':
    fit=least_squares(lambda v:residuals(v,anchors).ravel(),[3,9,1.4,4,12,50],
                      bounds=([-12,4,1.2,-50,0,20],[14,27,2.1,50,35,90]))
    print('Camera local x, distance, height, yaw, pitch and vertical FOV',fit.x)
    for name,data in [('fit',anchors),('review',review)]:
        diff=residuals(fit.x,data)
        dist=np.linalg.norm(diff,axis=1)
        print(name,'median and max in pixels',np.median(dist),np.max(dist))
        print(diff.round(1))
