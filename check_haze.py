"""Check the hazy skyline, distant leaf edges and nearby canopy coverage."""
from pathlib import Path

import numpy as np
from scipy.ndimage import median_filter

from check_windows import read


def check():
    fog=np.array([200,215,220])
    sky=read('Daylight.png').transpose(1,2,0)
    assert np.all(sky[760:]==fog)
    assert np.std(sky[100:650,::16,0])>20
    for name in ['business-park','estate','terraces','roofs','hall']:
        image=read(Path('build')/(name+'.png')).transpose(1,2,0)
        # Avoid passing by washing the middle distance out completely.
        if name in ('business-park','terraces'):
            if name=='business-park':
                patch=image[145:226,697:1024]
            else:
                patch=image[114:183,650:940]
            contrast=patch.mean(axis=2).std()
            print(name,'middle distance contrast',round(contrast,2))
            assert contrast>(21 if name=='business-park' else 12)
        if name=='hall':
            # Across the street behind the lights, above the misty roofline.
            strip=image[518:561,1068:1140]
        else:
            strip=image[:92]
            assert np.max(abs(strip[0]-fog))<=2
        y=strip.mean(axis=2)
        # A thin dark rim stands out against its 5 x 5 neighbourhood.
        dark=np.count_nonzero(median_filter(y,size=5)-y>20)
        print(name,dark,'dark outliers in',y.size,'pixels')
        assert dark<.002*y.size
    r,g,b=read('build/stop-7.png')[:,258:313,347:425]
    leaves=(g>r*1.04)&(g>b*1.18)&(g<150)
    print('Near foliage',leaves.mean(),'contrast',g[leaves].std())
    assert leaves.mean()>.35 and g[leaves].std()>8


if __name__=='__main__':
    check()
