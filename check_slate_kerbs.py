"""Measure material detail in the two Wellington Street camera matches."""
import argparse
from pathlib import Path
import numpy as np
from scipy.ndimage import gaussian_filter1d, map_coordinates
from scipy.signal import find_peaks
from check_windows import read


def texture(path):
    """Band-pass along the eave to separate slate variation from sharp laps."""
    grey=read(path).astype(float).mean(0)
    assert grey.shape==(768,1024)
    values=[]
    for x0,x1,y0,y1,h in [(446,605,63,89,25),(153,296,29,53,24)]:
        x=np.arange(x0,x1)
        y=np.linspace(y0,y1,len(x))
        patch=map_coordinates(grey,[y+np.arange(h)[:,None],np.broadcast_to(x,(h,len(x)))],order=1)
        variation=(gaussian_filter1d(patch,3)-gaussian_filter1d(patch,13)).std()
        print(path,x0,'mean, variation and relative variation',np.round([patch.mean(),variation,variation/patch.mean()],4))
        values.append(variation/patch.mean())
    return np.array(values)


def joints(path):
    rgb=read(path).astype(float)
    assert rgb.shape==(3,922,1380)
    x=np.arange(1380)
    # Follow the brightest cap in a band clear of the houses and markings.
    # A quadratic absorbs the height change along the surveyed road.
    y=np.polyval(np.polyfit(x,np.argmax(rgb[1,820:885],axis=0)+820,2),x)
    def strip(dy):
        return np.array([map_coordinates(c,[y+dy,x],order=1) for c in rgb])
    cap=strip(0)
    face=strip(7)
    for line in (cap,face):
        warmth=line[0]-line[2]
        print('Kerb red minus blue, 5th and 95th percentiles',np.percentile(warmth,[5,95]))
        assert 8<np.percentile(warmth,5)<np.percentile(warmth,95)<36
    top=find_peaks(-cap[1],distance=48,prominence=32)[0]
    front=find_peaks(-face[1],distance=48,prominence=32)[0]
    print('Kerb joints on top and front',top,front)
    assert len(front)==13 and np.allclose(np.diff(front),np.linspace(75,130,12),atol=6)
    # Perspective displaces the back of each stone relative to its face.
    assert len(top)>=11 and np.sum(np.min(abs(front[:,None]-top),axis=1)<9)>=11


if __name__=='__main__':
    args=argparse.ArgumentParser()
    args.add_argument('--before',type=Path)
    args.add_argument('--photo',type=Path)
    options=args.parse_args()
    current=texture('build/wellington-doors.png')
    assert np.all((current>0.019)&(current<0.06))
    if options.photo:
        target=texture(options.photo)
        assert np.all(np.abs(current-target)<0.016)
    if options.before:
        old=texture(options.before/'wellington-doors.png')
        assert np.all(current>old*2)
    joints('build/wellington-photo.png')
