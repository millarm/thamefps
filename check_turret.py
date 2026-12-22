"""West elevation of Thame Town Hall. See README for the photograph credit.

Reference clicks are in a 1137 x 890 preview. Only use the case and dial
to fit a local camera. The photograph has been cropped, so permit the
principal point to move. The scale comes from the model's existing case.
"""
import numpy as np
from scipy.optimize import least_squares
from scipy.ndimage import map_coordinates

from check_windows import height, load, read


def project(cam, x, z, y):
    distance, angle, pitch, focal, cx, cy = cam
    right = z*np.sin(angle) - x*np.cos(angle)
    forward = distance + x*np.sin(angle) + z*np.cos(angle)
    h = y-1.65
    depth = forward*np.cos(pitch) + h*np.sin(pitch)
    return np.array([cx+focal*right/depth,
                     cy-focal*(h*np.cos(pitch)-forward*np.sin(pitch))/depth])


def fit():
    # Coordinates relative to the turret axis in Hall.across and Hall.along.
    marks = [(-1.26,-1.26,15.2,498,191), (-1.26,-1.26,12.95,498,264),
             (-1.26,1.26,12.95,551,288), (1.26,-1.26,12.95,442,279),
             (0,-1.30,14.12,469,236), (-1.30,0,14.12,525,242),
             (0,-1.3,15.13,469,209), (0,-1.3,13.11,469,266),
             (-1.3,0,15.13,525,215), (-1.3,0,13.11,525,270)]

    def errors(cam):
        residuals = [project(cam,x,z,y)-[u,v] for x,z,y,u,v in marks]
        return np.r_[np.concatenate(residuals), (cam[4]-568)/18,
                     (cam[5]-445)/25, (cam[0]-27)/5]

    cam = least_squares(errors, [27,.8,.2,850,568,445]).x
    rmse = np.sqrt(np.mean(np.sum(errors(cam)[:20].reshape(-1,2)**2,axis=1)))
    print(f'Case and dial fit, ten marks, RMS {rmse:.2f} px')
    assert rmse < 4
    for name, row, y in [('tip',5,23.65), ('bar',38,22.26),
                         ('finial',75,20.78), ('cap',90,20.13)]:
        estimate = least_squares(lambda h: project(cam,0,0,h[0])[1:]-row,[20]).x[0]
        delta = project(cam,0,0,y)[1]-row
        print(f'{name} estimated {estimate:.2f} m, model {y:.2f} m, row error {delta:+.1f} px')
        assert abs(delta)<3


along = np.array([16.06,15.66])
along /= np.linalg.norm(along)
across = along[::-1]*[1,-1]
centre = [-1.99,-1.94]-9.6*along
terrain = np.array(load('survey')['elevation']).reshape(-1,311)/100


def camera(eye, pitch, fov, target=centre):
    rise = height(eye,terrain)+1.67-height(np.zeros(2),terrain)
    forward = (target-eye)/np.linalg.norm(target-eye)
    right = forward[::-1]*[-1,1]
    focal = 400/np.tan(np.radians(fov/2))

    def pixel(p, y):
        r, f = np.dot(p-eye,right), np.dot(p-eye,forward)
        up = y-rise
        depth = f*np.cos(pitch)+up*np.sin(pitch)
        return np.array([599.5+focal*r/depth,
                         399.5-focal*(up*np.cos(pitch)-f*np.sin(pitch))/depth])
    return pixel


def dial():
    grey = read('build/turret.png').mean(axis=0)
    pixel = camera(np.array([-32,-12]),.49,15)
    for normal, tangent in [(-along,across),(-across,along)]:
        def sample(angle):
            x = .722*np.sin(angle)
            y = 14.12+.722*np.cos(angle)
            p = centre+normal*1.281+tangent*x
            return pixel(p,y)
        ring = np.array([sample(a) for a in np.arange(360)*np.pi/180])
        values = map_coordinates(grey,ring.T[::-1],order=1)
        bars = values[::30]
        panes = values[15::30]
        contrast = panes-bars
        print(f'12 dial divisions, minimum brightness difference {contrast.min():.1f}')
        assert contrast.min()>85 and bars.max()<100


def vane():
    r,g,b = read('build/hall-vane.png')
    iron = ((b-r)<45) & (r<145)
    pixel = camera(centre+[-23.14,-3.36],.70,10.5)
    # The N/S bar recedes rightward, the E/W bar nearly faces the lens.
    points = [pixel(centre+[0,t],22.26) for t in np.linspace(-.87,.87,121)]
    cols, rows = np.rint(points).astype(int).T
    coverage = np.mean(iron[rows,cols])
    assert coverage>.95, coverage
    # Finial width and the open sky around both scrolls.
    x,y = np.rint(pixel(centre,20.78)).astype(int)
    width = np.count_nonzero(iron[y,x-60:x+60])
    assert 55<=width<=70, width
    for side in (-1,1):
        x,y = np.rint(pixel(centre+[0,.24*side],21.53)).astype(int)
        patch = iron[y-16:y+16,x-16:x+16]
        assert .12<patch.mean()<.65, patch.mean()
    # The central pin must remain visible above the crossbar.
    x,y = np.rint(pixel(centre,23.65)).astype(int)
    assert iron[y:y+9,x-3:x+3].mean()>.8
    assert not iron[:y-10,x-5:x+5].any()
    print(f'Compass bar {coverage:.1%} covered, paired scrolls, {width} px finial and clear pin')


def street():
    # Keep the whole silhouette inside the northwest street photograph.
    r,_,b = read('build/hall.png')
    assert r.shape==(800,1200)
    pixel = camera(np.array([-34,-13]),.281,53,np.array([-5,-5]))
    x,y = np.rint(pixel(centre,23.65)).astype(int)
    dark = (r<115) & (b-r<60)
    tip = np.where(dark[:80,x-2:x+3])[0].min()
    assert abs(tip-y)<=3 and not dark[:10,x-40:x+40].any(), (tip,y)
    print(f'West street view, pin at row {tip}, expected {y}')


if __name__ == '__main__':
    fit()
    dial()
    vane()
    street()
