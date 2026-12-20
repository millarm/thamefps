"""Audit --map-tour --full-hd --verify-frame and the --test --render map stills."""
import csv
from pathlib import Path
import sys
import warnings

import numpy as np
import rasterio
from rasterio.enums import Resampling
from rasterio.errors import NotGeoreferencedWarning
from rasterio.windows import Window

from check_frames import audit


def timing(path):
    audit(path)
    with path.open(newline="") as stream:
        rows = list(csv.DictReader(stream))
    assert len(rows)==48*12
    for i in range(11):
        # The preview must have actually updated static lighting. When
        # confirming, frame 28 must already have both projections ready.
        block=rows[i*48:(i+1)*48]
        updates=[int(r['sunlight_updates']) for r in block]
        assert updates[27]>updates[4] and updates[28]==updates[27]
    for label,indices in [('open',[48*i+5 for i in range(12)]),
                          ('browse',[48*i+12 for i in range(12)]+[18]),
                          ('confirm',[48*i+28 for i in range(11)]),
                          ('cancel',[48*11+28])]:
        gaps=np.array([float(rows[i]['interval_ms']) for i in indices])
        print(label,len(indices),'frames, over 25 ms',sum(gaps>25),'maximum',round(gaps.max(),2))


def read(name, crop=None):
    with warnings.catch_warnings():
        warnings.simplefilter('ignore', NotGeoreferencedWarning)
        with rasterio.open('build/'+name+'.png') as src:
            if crop is None:
                return src.read([1,2,3]).astype(float)
            return src.read([1,2,3],window=Window(*crop),out_shape=(3,36,64),
                            resampling=Resampling.average).astype(float)


def compare():
    # The profile uses a 1200 by 720 point view backed by a 1920 by 1080
    # Metal drawable. Read the actual colour attachment before HUD compositing.
    full=read('live-frame')
    assert full.shape==(3,1080,1920)
    y,x=np.where(np.ptp(full,axis=0)>6)
    rect=(x.min(),y.min(),x.max()-x.min()+1,y.max()-y.min()+1)
    print('Live preview bounds',rect)
    assert np.max(np.abs(np.array(rect)-[1324,109,558,283]))<=2
    live=read('live-frame',rect)
    brook=read('map-brook',(710,73,290,157))
    hall=read('map',(710,73,290,157))
    assert min(live.std(),brook.std(),hall.std())>24
    # The same crossing seen at slightly different aspect ratios and times
    # must match better than a different destination in the same slot.
    same,other=[np.corrcoef(live.ravel(),a.ravel())[0,1] for a in (brook,hall)]
    print('Cuttle Brook vs brook and hall',same,other)
    assert same>.65 and same>other+.25
    a,b=read('map-brook'),read('map')
    assert np.array_equal(a[:,80:470,30:180],b[:,80:470,30:180])
    assert np.mean(abs(brook-hall))>20
    for name in ['map-compact','map-centre']:
        image=read(name)
        assert image.shape==(3,540,800)
        assert image[:,75:194,530:774].std()>24


if __name__=='__main__':
    for filename in sys.argv[1:] or ['build/map-tour.csv']:
        timing(Path(filename))
    compare()
