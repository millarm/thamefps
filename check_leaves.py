"""Measure fine detail and coverage on a lateral camera pass under Cuttle Brook trees."""
from pathlib import Path
import numpy as np
from scipy.ndimage import gaussian_filter
from check_windows import read


def coverage(frame):
    r,g,b=frame
    return (g>r*1.04)&(g>b*1.18)&(g<205)


def streak(frame):
    # The tall sliver immediately above the fork used to compress leaf
    # shapes horizontally. Compare horizontal and vertical green changes.
    patch=frame[1,:230,476:561]
    return np.abs(np.diff(patch,axis=1)).mean()/np.abs(np.diff(patch,axis=0)).mean()


def detail(frame):
    g=frame[1]
    return abs(g-gaussian_filter(g,1.35))[coverage(frame)].mean()


def check(folder):
    for name,minimum,contrast in [('wood-fork',.87,5.7),('wood-bank',.79,5.1),('wood-path',.90,5.1)]:
        frame=read(folder/(name+'.png'))
        assert frame.shape==(3,800,1200)
        green=coverage(frame).mean()
        high=detail(frame)
        print(name,'coverage, detail',round(green,4),round(high,3))
        assert minimum<green<minimum+.07 and contrast<high<8
    original=read(folder/'wood-fork.png')
    areas,sky,ratios,levels=[],[],[],[]
    previous=None
    motion=[]
    for i in range(21):
        frame=read(folder/f'leaf-step-{i}.png')
        assert frame.shape==original.shape
        if i==10:
            print('Revisited centre, max channel difference',abs(frame-original).max())
            assert np.array_equal(frame,original)
        # Exclude ground, distant rooflines and the exposed trunk. Count
        # actual sky openings separately from brown twigs in the canopy.
        top=frame[:,:310,260:1050]
        r,g,b=top
        areas.append(coverage(top).mean())
        sky.append(((b>g)&(g>r)&(b>150)).mean())
        levels.append(g.mean())
        if previous is not None:
            motion.append(abs(g-previous).mean())
        previous=g.copy()
        ratios.append(streak(frame))
    for label,values in [('green',areas),('sky',sky),('light',levels),
                         ('motion',motion),('gradient ratio',ratios)]:
        print(label,'min, max, largest step',np.round([min(values),max(values),max(abs(np.diff(values)))],4))
    print('Centre ratio',round(streak(original),3))
    # Limit new holes, bright flashes and concentrated vertical streaks.
    assert min(areas)>.97 and max(sky)<.005
    assert max(abs(np.diff(areas)))<.003 and max(abs(np.diff(levels)))<1.5
    # Reject duplicate frames and single-frame jumps on this fixed path.
    assert min(motion)>8 and max(motion)<1.2*np.median(motion)
    assert max(ratios)<1.8 and max(abs(np.diff(ratios)))<.25


if __name__=='__main__':
    check(Path('build'))
