"""Register the model with figure 55 of the Thame design code, PDF page 60.

pdftoppm -f 60 -l 60 -scale-to 4000 -x 253 -y 1450 -W 1130 -H 1100 \
    -singlefile -png build/design.pdf build/mary
sips -Z 670 build/mary.png --out build/mary-sm.png
Coordinates below refer to that 670 by 652 crop. Features are hand identified.
"""
import numpy as np
from scipy.optimize import least_squares
from bank_camera import error

# Church-local east, height, south (metres), photograph pixels.
def observations(rows):
    data=np.array(rows,dtype=float)
    # Reuse the pinhole projection's 778 px image height and centred origin.
    data[:,3:]=(data[:,3:]-[335,326])*389/326+[550,389]
    return data

anchors=observations([
    [-4.55,26.92,4.55,224,158],[4.55,26.92,4.55,305,168],
    [-4.55,18.97,4.55,217,232],[4.55,18.97,4.55,306,240],
    [0.885,12.15,12.39,278,300],[5.77,10.06,12.39,326,321],
    [21.85,8.65,3.91,475,356],[21.85,0,3.91,481,444],
])
review=observations([
    [0,17.24,4.83,263,252],[-1.39,22.93,4.55,251,198],[1.39,22.93,4.55,277,201],
    [0,12.76,4.56,261,301],[17.85,6.78,3.91,433,382],[12.95,6.78,3.91,384,380],
])
if __name__=='__main__':
    fit=least_squares(lambda v:error(v,anchors).ravel(),[-8,49,1.67,17,11,65],
                      bounds=([-30,28,1.3,-25,-10,27],[10,80,2.1,50,35,90]))
    print('Local x, south, height, yaw, pitch and vertical FOV:',fit.x)
    for name,data in [('fit',anchors),('review',review)]:
        residuals=error(fit.x,data)*326/389
        dist=np.linalg.norm(residuals,axis=1)
        print(name,'median and max in pixels',np.median(dist),np.max(dist))
        print(residuals.round(1))
