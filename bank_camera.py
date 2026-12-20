"""Fit a review camera to the council design code, figure 8 (PDF page 29).

Render that page at 1100 by 778 with pdftoppm -scale-to 1100. Coordinates
are hand-picked from this view. Only the six camera parameters are fitted.
"""
import numpy as np
from scipy.optimize import least_squares

# Frontage x, height and protrusion in metres, followed by page x/y in pixels.
# Both ends of the plinth and central fascia, both gable peaks and two
# outside upper windows locate the street elevation in the photograph.
anchors=np.array([
    [-6.70,.16,0,57,665],[6.70,.16,0,770,674],
    [-6.70,4.84,.12,78,428],[6.70,4.84,.12,747,389],
    [-3.48,11.94,.108,237,85],[3.48,11.94,.108,579,39],
    [-5.00,5.25,.14,151,404],[5.16,5.25,.14,674,370],
])
# These features are excluded from the camera fit. The same photo informed
# modelling, including the arch height, so this is a registration check only.
review=np.array([
    [-3.48,9.28,.21,233,196],[3.48,9.28,.21,582,157],
    [-2.085,5.25,.14,289,396],[0.19,5.25,.14,404,391],[2.38,5.25,.14,517,380],
    [-2.14,2.93,.09,287,519],[0,2.93,.09,397,514],[2.14,2.93,.09,513,508],
    [4.78,2.57,.09,670,530],[-4.94,2.57,.09,147,545],
])

def error(camera,data):
    x,z,y,yaw,pitch,vfov=camera
    a,b,c=np.radians([yaw,pitch,vfov])
    dx,h,d=(data[:,0]-x,data[:,1]-y,z-data[:,2])
    right=dx*np.cos(a)-d*np.sin(a)
    ahead=dx*np.sin(a)+d*np.cos(a)
    up=h*np.cos(b)-ahead*np.sin(b)
    depth=ahead*np.cos(b)+h*np.sin(b)
    scale=389/np.tan(c/2)/depth
    return np.column_stack((550+right*scale,389-up*scale))-data[:,3:]

if __name__=='__main__':
    fit=least_squares(lambda v:error(v,anchors).ravel(),[4,16,1.67,-4,12,48],
                      bounds=([-12,9,1.3,-50,0,25],[14,27,2.1,50,35,80]))
    print('Camera local x, distance, height, yaw, pitch and vertical FOV:',fit.x)
    for name,data in [('fit',anchors),('review',review)]:
        residuals=error(fit.x,data)
        dist=np.linalg.norm(residuals,axis=1)
        print(name,'median and max in pixels',np.median(dist),np.max(dist))
        print(residuals.round(1))
