"""Fit a review camera to the council design code, figure 8 (PDF page 29).

Render that page at 1100 by 778 with pdftoppm -scale-to 1100. Coordinates
are hand-picked from this view. Only the six camera parameters are fitted.
"""
import numpy as np
from scipy.optimize import least_squares

# Frontage x, height and protrusion in metres, followed by page x/y in pixels.
# Both ends of the plinth and central fascia, both gable peaks and two
# outside upper windows locate the street elevation in the photograph.
# Freeze the ORIGINAL model anchors to keep comparison renders registered
# across revisions. The current peaks are reported separately below.
anchors=np.array([
    [-6.70,.16,0,57,665],[6.70,.16,0,770,674],
    [-6.70,4.84,.12,78,428],[6.70,4.84,.12,747,389],
    [-3.48,11.94,.108,237,85],[3.48,11.94,.108,579,39],
    [-5.00,5.25,.14,151,404],[5.16,5.25,.14,674,370],
])
# These features are excluded from the camera fit. The same photo informed
# modelling, including the arch height, so this is a registration check only.
baseline=np.array([
    [-3.48,9.28,.21,233,196],[3.48,9.28,.21,582,157],
    [-2.085,5.25,.14,289,396],[0.19,5.25,.14,404,391],[2.38,5.25,.14,517,380],
    [-2.14,2.93,.09,287,519],[0,2.93,.09,397,514],[2.14,2.93,.09,513,508],
    [4.78,2.57,.09,670,530],[-4.94,2.57,.09,147,545],
])

# Visible centres at the spring line, oculi and intermediate sill centres.
# These ten points are no longer a holdout set. The photograph was used
# to refine the positions of the bays and attic.
review=baseline.copy()
review[[0,1,5,6,7,8,9],:2]=[
    [-3.55,9.38],[3.64,9.45],[-1.96,2.93],[.19,2.93],
    [2.36,2.93],[5.14,2.57],[-4.91,2.57]]
peaks=anchors[4:6].copy()
peaks[:,0]=[-3.55,3.64]

def error(camera,data,centre=(550,389),half_height=389):
    x,z,y,yaw,pitch,vfov=camera
    a,b,c=np.radians([yaw,pitch,vfov])
    dx,h,d=(data[:,0]-x,data[:,1]-y,z-data[:,2])
    right=dx*np.cos(a)-d*np.sin(a)
    ahead=dx*np.sin(a)+d*np.cos(a)
    up=h*np.cos(b)-ahead*np.sin(b)
    depth=ahead*np.cos(b)+h*np.sin(b)
    scale=half_height/np.tan(c/2)/depth
    return np.column_stack((centre[0]+right*scale,centre[1]-up*scale))-data[:,3:]


def second_view():
    # Design code figure 42 on the 1250 px wide page. Register the wall
    # plane on the four visible sash openings, fascia and right edge.
    # This leaves out the arches, gable peaks and circular windows.
    ties=np.array([
        [-2.085,5.25,657,519],[.19,5.25,739,516],[2.38,5.25,828,510],[5.16,5.25,946,505],
        [-2.085,6.977,658,449],[.19,6.977,741,447],[2.38,6.977,829,440],[5.16,6.977,945,434],
        [4.71,4.83,938,528],[4.71,4.38,938,550],
        [6.70,4.84,1022,524],[6.70,.16,1036,735],[6.70,8.05,1007,375],
    ])
    # Restrict the projection to the same upright pinhole model as in
    # figure 8. The image occupies x=580..1179 and y=243..799 on the page.
    def residual(cam,data):
        return error(cam,data,(879.5,521),278)
    tie_points=np.insert(ties,2,.14,axis=1)
    fit=least_squares(lambda v:residual(v,tie_points).ravel(),[5,14,1.67,-4,12,48],
                      bounds=([-12,9,1.3,-50,0,25],[14,27,2.1,50,35,80]))
    print('Figure 42 camera',fit.x)
    observed=np.array([[618,279],[884,248],[612,367],[885,344],
                       [648,613],[737,613],[828,613],[951,625]])
    for name,a,b in [('original',anchors[4:6],baseline),('current',peaks,review)]:
        points=np.vstack([a[:,:3],b[[0,1,5,6,7,8],:3]])
        delta=residual(fit.x,np.column_stack([points,observed]))
        d=np.linalg.norm(delta,axis=1)
        print('Figure 42',name,'median and max in pixels',np.median(d),d.max())
        print(delta.round(1))
        if name=='current':
            assert np.median(d)<5 and d.max()<9

if __name__=='__main__':
    fit=least_squares(lambda v:error(v,anchors).ravel(),[4,16,1.67,-4,12,48],
                      bounds=([-12,9,1.3,-50,0,25],[14,27,2.1,50,35,80]))
    print('Camera local x, distance, height, yaw, pitch and vertical FOV:',fit.x)
    for name,data in [('original fit',anchors),('original review',baseline),('current peaks',peaks),('current review',review)]:
        residuals=error(fit.x,data)
        dist=np.linalg.norm(residuals,axis=1)
        print(name,'median and max in pixels',np.median(dist),np.max(dist))
        print(residuals.round(1))
        if name=='current review':
            assert np.median(dist)<5 and dist.max()<8
    second_view()
