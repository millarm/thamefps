"""Fit the southwest view of St Mary’s to Basher Eyre's Geograph 3990900.

Measurements refer to the 640 × 480 photograph on Wikimedia Commons.
Church-local east, height, south (metres), followed by pixel x and y.
"""
import numpy as np
from scipy.optimize import least_squares
from bank_camera import error


def points(rows):
    a=np.array(rows,dtype=float)
    a[:,3:]=(a[:,3:]-[320,240])*389/240+[550,389]
    return a


anchors=points([
    [-4.55,25.31,4.55,375,50],[4.55,25.31,4.55,477,86],
    [-4.55,25.31,-4.55,320,118],[-4.55,19.03,-4.55,317,187],
    [-4.55,19.03,4.55,377,123],[4.55,19.03,4.55,485,155],
    [-4.55,12.4,4.55,381,231],[-4.55,26.92,4.55,374,27],
    [-14.88,3.62,14.6,178,397],[-14.88,6.27,14.6,193,241],
    [-17.09,6.27,14.6,87,242],[-12.67,6.27,14.6,294,263],
])
review=points([
    [0,17.24,4.83,437,162],[-1.39,24.12,4.55,412,74],[1.39,24.12,4.55,442,86],
    [-1.39,21.1,4.43,413,108],[1.39,21.1,4.43,445,120],
    [3.35,22.76,4.56,467,106],[0,15.34,4.65,439,187],
])

if __name__=='__main__':
    fit=least_squares(lambda v:error(v,anchors).ravel(),[-24,26,1.67,23,23,53],
                      bounds=([-49,16,1.3,0,0,24],[-14,58,2.1,62,55,90]))
    print('Local x, south, height, yaw, pitch and vertical FOV:',fit.x)
    for name,data in [('fit',anchors),('review',review)]:
        residuals=error(fit.x,data)*240/389
        dist=np.linalg.norm(residuals,axis=1)
        print(name,'median and max in pixels',np.median(dist),np.max(dist))
        print(residuals.round(1))
