"""Street-level clarity and motion checks for the two scanned roof materials."""
from pathlib import Path
import numpy as np
from PIL import Image
from scipy.ndimage import map_coordinates
from scipy.signal import find_peaks


def read(root, step, scale):
    with Image.open(root/f'tile-{step}-{scale}.png') as im:
        assert im.size==(1200*scale,800*scale)
        rect=(80*scale,320*scale,1120*scale,560*scale)
        pixels=np.asarray(im.crop(rect).convert('RGB'),float)
    return pixels.reshape(240,scale,1040,scale,3).mean(axis=(1,3))


def check(root):
    rgb=read(root,0,1)
    grey=rgb.mean(axis=2)
    reference=read(root,0,3).mean(axis=2)
    error=abs(grey-reference)
    # The long uninterrupted north range faces the camera squarely.
    # Average along the eave to isolate the lower edges of tile courses.
    troughs=find_peaks(-grey.mean(axis=1),distance=4,prominence=3)[0]
    print('Barns Centre courses, contrast and mean RGB',len(troughs),round(grey.std(),2),
          rgb.mean(axis=(0,1)).round(2))
    print('Mean absolute and p95 error against 3x samples',np.round([error.mean(),np.percentile(error,95)],2))
    # Plane intersection at each row gives the depth of the tile seen
    # through that pixel. Translate along the eave by 45 mm per frame.
    y,x=np.mgrid[:240,24:1016]
    focal=400/np.tan(np.deg2rad(19))
    c,s=np.cos(.231),np.sin(.231)
    v=(400-320-y-.5)/focal
    slope=(4.67-2.21)/(22.21-19.5)
    depth=(6.4*slope-.54)/(slope*(c-s*v)-s-c*v)
    shift=.045*focal/depth
    for j in (1,2,3):
        live=read(root,j,1).mean(axis=2)[y,x]
        expected=map_coordinates(grey,[y,x+shift*j],order=1)
        corr=np.corrcoef(live.ravel(),expected.ravel())[0,1]
        delta=abs(live-expected).mean()
        print(f'Strafe {j}: {delta:.3f} mean error, {corr:.4f} correlation')
        assert delta<2 and corr>.985
    assert 30<=len(troughs)<=34 and 14<grey.std()<35
    assert error.mean()<2 and np.percentile(error,95)<7


if __name__=='__main__':
    check(Path('build'))
