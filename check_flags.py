"""Measure aliasing against supersampled kerb views on the Town Hall island."""
from pathlib import Path
import numpy as np
from check_windows import read


def measure(root,phase):
    def luminance(scale):
        rgb=read(root/f'flags-{phase}-{scale}.png')
        assert rgb.shape==(3,600*scale,900*scale)
        y=.2126*rgb[0]+.7152*rgb[1]+.0722*rgb[2]
        return y.reshape(600,scale,900,scale).mean(axis=(1,3))

    native,reference=luminance(1),luminance(3)
    # The upper strip misses the bin, bench and foot of the hall. The
    # lower strip stays above the kerb, including both sun and shade.
    for name,rows,cols in [('grazing',slice(186,250),slice(285,865)),
                           ('near',slice(262,336),slice(157,752))]:
        a=native[rows,cols]
        b=reference[rows,cols]
        residual=a-b
        rms=np.sqrt(np.mean(residual**2))
        tail=np.percentile(np.abs(residual),99)
        contrast=np.std(np.diff(b,axis=0))
        assert rms<2.1 and tail<8, (phase,name,rms,tail)
        assert 5<contrast<12, (phase,name,contrast)
        print(f'{phase} {name} RMS {rms:.3f}, p99 {tail:.2f}, reference contrast {contrast:.2f}')


def check_bond(root,phase):
    # Recover the staggered pattern in metres from the overhead cameras.
    # Check that the middle of a slab stays intact between the short joints.
    image=read(root/f'registration-stone-{phase}.png').mean(axis=0)
    y,x=np.indices(image.shape)
    step=3.2*np.tan(np.deg2rad(28.5))/800
    east=-18+(x-599.5+32*phase)*step
    south=-5+(y-399.5)*step
    across=-.732*east+.681*south
    along=.681*east+.732*south+.381*np.floor(across/.508)
    for name,d,pitch,mask in [('course',across,.508,np.ones_like(x,dtype=bool)),
                              ('end',along,.762,abs(across%.508-.254)<.22)]:
        edge=abs((d+.5*pitch)%pitch-.5*pitch)
        centre=image[mask & (edge<.003)].mean()
        lip=image[mask & (abs(edge-.012)<.003)].mean()
        face=image[mask & (abs(edge-.5*pitch)<.02)].mean()
        print(f'{phase} {name} joint {centre:.1f}, lip {lip:.1f}, face {face:.1f}')
        assert face-centre>23 and lip-centre>30


if __name__=='__main__':
    for phase in range(2):
        measure(Path('build'),phase)
        check_bond(Path('build'),phase)
