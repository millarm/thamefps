"""Fit John Lord's Geograph 3877459 and 3877470 at 960 x 720 pixels.
Local X points to the east end, Y is above the model datum, Z points south.
"""
import numpy as np
from scipy.optimize import least_squares
from scipy.ndimage import find_objects, label
from bank_camera import error
from check_windows import read

# South-east followed by north-east. Use the existing tower and chancel plan.
marks = np.array([
    [4.55,26.92,4.55,407,138,416,136],
    [4.55,26.92,-4.55,519,160,518,119],
    [4.55,19.03,4.55,406,245,414,229],
    [4.55,12.40,4.55,405,345,416,315],
    [21.85,9.96,-.33,644,334,354,303],
    [21.85,8.91,3.91,565,346,280,326],
    [21.85,8.91,-4.57,720,364,434,313],
    [21.85,0,3.91,560,560,280,488],
    [21.85,0,-4.57,730,554,440,488],
])
details = np.array([
    [4.73,17.24,0,468,274,467,244],
    [4.55,22.93,1.39,448,202,455,176],
    [4.55,22.93,-1.39,481,207,484,172],
    [21.96,7.18,-.33,646,390,355,351],
    [21.96,8.34,-.33,646,365,355,329],
    [21.96,3.31,-.33,650,479,355,427],
    [5.10,23.40,-5.34,541,206,535,161],
])

def residual(cam, data, i):
    return error(cam,np.c_[data[:,:3],data[:,3+2*i:5+2*i]],(480,360),360)

def fit(i):
    camera = least_squares(lambda cam: residual(cam,marks,i).ravel(),
                           [63,28 if i==0 else -25,1.6,-68 if i==0 else -110,9,47],
                           bounds=([31,-65,.7,-155,0,22],[100,65,2.8,-30,25,72])).x
    print(camera)
    for description, data in [('anchors', marks), ('detail', details)]:
        d = residual(camera, data, i)
        distance = np.linalg.norm(d, axis=1)
        print(description, 'median and maximum pixels', np.median(distance), distance.max())
        assert np.median(distance) < 5 and distance.max() < 12
    old_sill = details[5:6].copy()
    old_sill[0,1] = 2.2
    print('Sill offset before and after (pixels)',
          residual(camera,old_sill,i)[0,1], residual(camera,details[5:6],i)[0,1])
    return camera

def check_dial(i, name):
    red, green, blue = read('build/' + name + '.png')
    assert green.shape == (1080,1440)
    y,x = np.indices(green.shape)/1.5
    u,v = details[0, 3+2*i:5+2*i]
    dial = (x-u)**2 + (y-v)**2 < 26**2
    brass = dial & (red > 117) & (red-blue > 48) & (green-blue > 20)
    assert brass.sum() > 200 and (dial & (green < 54)).sum() > 1850
    centre = np.array([x[brass].mean(),y[brass].mean()])
    print(name, 'gold pixels', brass.sum(), 'centre', centre.round(2))
    assert np.linalg.norm(centre-[u,v]) < 8


def check_window():
    green = read('build/east-window.png')[1]
    # Require five continuous runs of dark glass and four thin stone dividers.
    for y in range(580,800,15):
        spans = [s[0] for s in find_objects(label(green[y,453:988] < 66)[0])
                 if s[0].stop-s[0].start > 9]
        assert len(spans) == 5 and all(60 < s.stop-s.start < 85 for s in spans), (y,spans)
        assert all(9 < b.start-a.stop < 17 for a,b in zip(spans,spans[1:]))
    print('Verified five east lights through 15 horizontal sections')
    # Sample the stone petal edges and the glass between them in the window plane.
    camera = (33.5, -.33, 1.75, -90, 20, 48)
    angle = np.arange(120)*np.pi/60
    def wheel(radius):
        points = np.zeros((len(angle),5))
        points[:,0] = 21.995
        points[:,1] = 7.18 + radius*np.sin(angle)
        points[:,2] = -.33 + radius*np.cos(angle)
        uv = error(camera,points,(720,540),540)
        x,y = np.floor(uv).astype(int).T
        return green[y,x]

    # Each petal crosses this circle twice. Allow for subpixel rasterization.
    samples = np.maximum.reduce([wheel(r) for r in (.829, .837, .845)])
    assert np.all(samples[3::6] > 54) and np.all(samples[::6] < 50)
    print('Verified both stone edges of ten rose petals')


if __name__ == '__main__':
    for i, name in enumerate(['chancel-se','chancel-ne']):
        fit(i)
        check_dial(i,name)
    check_window()
