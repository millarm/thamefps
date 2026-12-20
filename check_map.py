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


def check_overlay():
    # Visit 4 previews Cuttle Brook while the player remains at the museum.
    with warnings.catch_warnings():
        warnings.simplefilter('ignore', NotGeoreferencedWarning)
        with rasterio.open('build/map-overlay.png') as src:
            rgba=src.read().astype(float)
    assert rgba.shape==(4,720,1200)
    red,green,blue,alpha=rgba
    assert alpha[:,:809].min()==255 and alpha[85:245,840:1164].max()==0
    assert green[120:545,90:720].std()>15
    arrow=(red>220)&(green<185)&(blue<125)
    assert arrow[265:304,340:380].sum()>40
    for i in range(11):
        y=288+i*36
        r,g=rgba[:2,y-10:y+10,835:1065]
        accent=((g-r>40)&(g>180)).sum()
        if i==3:
            assert accent>100 and green[y,834]>45
        else:
            assert accent==0 and (r>200).sum()>100 and green[y,834]<35
    crop=(1345,130,515,240)
    preview,combined=[read(n,crop) for n in ('live-frame','map-composite')]
    agreement=np.corrcoef(preview.ravel(),combined.ravel())[0,1]
    print('Map overlay and 11 rows verified, preview correlation',agreement)
    assert agreement>.99


if __name__=='__main__':
    files=[arg for arg in sys.argv[1:] if arg!='--overlay']
    for filename in files or ['build/map-tour.csv']:
        timing(Path(filename))
    compare()
    if '--overlay' in sys.argv:
        check_overlay()
