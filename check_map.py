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

from check_frames import audit, MAP_STOPS as STOPS


def actions(quick=False):
    if quick:
        end = 48*(STOPS+1)-5
        return {'open': [5], 'browse': list(range(11,end,6)), 'confirm': [end]}
    return {
        'open': [48*i+5 for i in range(STOPS+1)],
        'reopen for waypoint': [48*STOPS+32,48*STOPS+41],
        'browse': sorted([48*i+12 for i in range(STOPS+1)]+[18]),
        'confirm': [48*i+28 for i in range(STOPS)],
        'cancel': [48*STOPS+28],
        'mark and unmark': [48*STOPS+36,48*STOPS+45],
    }


def response(rows, quick=False):
    """Time the first presentation of each action before rejecting skipped frames."""
    # A later action supersedes the image. Never credit a subsequent
    # selection or closed map for a preview that was never displayed.
    events = sorted((i, label) for label, indices in actions(quick).items() for i in indices)
    for (i, label), end in zip(events, [n for n, _ in events[1:]]+[len(rows)]):
        row = rows[i]
        shown = next((j for j in range(i, end) if float(rows[j]['presented_s'])>0), None)
        if shown is None:
            print(f"{label} frame {i} never displayed before frame {end}")
            continue
        sample = float(row['draw_s'])*1000 + float(row['acquire_ms'])
        delay = float(rows[shown]['presented_s'])*1000 - sample
        yield label, i, shown, delay


def report_response(rows, quick=False):
    samples = list(response(rows, quick))
    for label in actions(quick):
        times = [ms for name, _, _, ms in samples if name==label]
        if times:
            print(f"{label} sample to first presentation (ms), {len(times)} shown,"
                  f" median {np.median(times):.2f}, max {max(times):.2f}")
    for label, i, shown, delay in samples:
        if i==shown and float(rows[i]['interval_ms'])<=25 and delay<55:
            continue
        row = rows[i]
        cpu = float(row['encode_ms'])-float(row['acquire_ms'])
        print(f"  {label} frame {i} first shown at {shown}, {delay:.2f} ms,"
              f" original CPU after acquisition {cpu:.2f} ms, GPU {float(row['gpu_ms']):.2f} ms")


def timing(path):
    with path.open(newline="") as stream:
        rows = list(csv.DictReader(stream))
    assert len(rows)==48*(STOPS+1)
    report_response(rows)
    audit(path)
    if 'map_visible' in rows[0]:
        for i,row in enumerate(rows):
            stop,step=divmod(i,48)
            visible=5<=step<28 or (stop==STOPS and (32<=step<36 or 41<=step<45))
            assert row['map_visible']==str(visible).lower(), (i,row['map_visible'])
    # Verify the confirmed ground location, separately from the preview.
    for i,landmark in [(19,'CHURCH MEADOW'),(20,'TENNIS COURTS')]:
        for row in rows[48*i+28:48*(i+1)]:
            assert row['street']==landmark, (row['frame'], row['street'], landmark)
    first=rows[5]
    cpu=float(first['encode_ms'])-float(first['acquire_ms'])
    print('First opening after drawable acquisition, CPU and GPU ms',
          round(cpu,2),round(float(first['gpu_ms']),2))
    for i in range(STOPS):
        # The preview must have actually updated static lighting. When
        # confirming, frame 28 must already have both projections ready.
        block=rows[i*48:(i+1)*48]
        updates=[int(r['sunlight_updates']) for r in block]
        assert updates[27]>updates[4] and updates[28]==updates[27]
    for label,indices in actions().items():
        gaps=np.array([float(rows[i]['interval_ms']) for i in indices])
        print(label,len(indices),'frames, over 25 ms',sum(gaps>25),'maximum',round(gaps.max(),2))
        if 'sunlight_hits' in rows[0]:
            for i,gap in zip(indices,gaps):
                if gap<=25:
                    continue
                cached,drawn=[int(rows[i][k])-int(rows[i-1][k])
                              for k in ('sunlight_hits','sunlight_immediate')]
                print(f"  visit {i//48+1}, frame {i}, {gap:.2f} ms,"
                      f" {cached} cached squares, {drawn} drawn on demand,"
                      f" GPU {float(rows[i]['gpu_ms']):.2f} ms")


def read(name, crop=None):
    with warnings.catch_warnings():
        warnings.simplefilter('ignore', NotGeoreferencedWarning)
        with rasterio.open('build/'+name+'.png') as src:
            if crop is None:
                return src.read([1,2,3]).astype(float)
            return src.read([1,2,3],window=Window(*crop),out_shape=(3,36,64),
                            resampling=Resampling.average).astype(float)


def check_limits():
    # In the player-facing diagram, town is on the left going east on
    # the bridge, behind us on approach, and right going north on the bypass.
    for name, y in [('bridge',49),('trail',49),('road',105)]:
        r,g,b=read('edge-'+name)[:,y-21:y+21,796:840]
        arrow=(r>195)&(g>195)&(b>195)
        assert arrow[14:28,17:27].sum()>30
        if name=='road':
            line=(g>130)&(g>r+35)&(b>r+35)
            assert line[:,15:19].sum()>55 and g[:,-10:].mean()>g[:,:10].mean()+20
        else:
            line=(r>150)&(r>g+40)&(g>b+20)
            if name=='bridge':
                assert line[:,19:24].sum()>30 and g[:,:10].mean()>g[:,-10:].mean()+20
            else:
                assert line[3:9].sum()>50 and g[-10:].mean()>g[:3].mean()+15
    print('Verified boundary direction, playable side and player arrow in three views')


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
    brook=read('map-brook',(710,63,290,157))
    hall=read('map',(710,63,290,157))
    assert min(live.std(),brook.std(),hall.std())>24
    # The same crossing seen at slightly different aspect ratios and times
    # must match better than a different destination in the same slot.
    same,other=[np.corrcoef(live.ravel(),a.ravel())[0,1] for a in (brook,hall)]
    print('Cuttle Brook vs brook and hall',same,other)
    assert same>.65 and same>other+.25
    a,b=read('map-brook'),read('map')
    assert np.array_equal(a[:,80:470,30:180],b[:,80:470,30:180])
    assert np.mean(abs(brook-hall))>20
    # Sky, paving and vegetation recur across town. Each card must match
    # its own arrival more closely than every other destination.
    names = {1:'map', 4:'map-brook'}
    cards = [read(names.get(i, f'map-stop-{i}'), (710,63,290,157)).ravel()
             for i in range(1,STOPS+1)]
    arrivals = [read(f'stop-{i}', (0,0,1024,576)).ravel() for i in range(1,STOPS+1)]
    scores = np.corrcoef(cards+arrivals)[:STOPS,STOPS:]
    for i, row in enumerate(scores):
        print('Preview vs arrival',i+1,round(row[i],3),
              'next best',round(np.delete(row,i).max(),3))
        assert row[i]>.7 and row[i]>np.delete(row,i).max(), (i+1,row)
    # Orange waypoint dots on the pin and list row, plus the walking arrow.
    def orange(name):
        r,g,b=read(name)
        return (r>218)&(g>90)&(g<182)&(b<130)
    # The football pin stays visible as the right stick moves to rugby.
    for name in ['map-pin','map-cursor']:
        ink=orange(name)
        assert ink[284:304,77:94].sum()>65
        # The route to the football pitch bends south by the brook.
        # The old straight bearing only reached ten pixels in this strip.
        assert ink[281:319,125:209].sum()>105
        assert ink[240:315,88:253].sum()>310
        assert ink[82:111,375:485].sum()>90
        white=read(name)[:,286:312,110:137].min(axis=0)>200
        assert white.sum()>25 if name=='map-cursor' else white.sum()==0
    marked=orange('map-marked')
    assert marked[278:288,307:317].sum()>15
    assert marked[246:292,267:299].sum()>20
    row=round(204+11*(479-204)/(STOPS-1))
    assert marked[row-5:row+6,555:565].sum()>15
    assert orange('waypoint')[34:64,416:439].sum()>100
    turn=orange('waypoint-turn')
    assert turn[34:64,416:439].sum()>100 and turn[48:67,510:599].sum()>65
    for name,selected in [('map-compact',STOPS-1),('map-centre',7)]:
        image=read(name)
        assert image.shape==(3,540,800)
        assert image[:,65:184,530:774].std()>24
        # The smallest supported window must show number, name and
        # distance for every stop. Only the chosen row has cyan ink.
        for i in range(STOPS):
            y=round(204+275*i/(STOPS-1))
            r,g,_=image[:,y-5:y+6,532:771]
            counts=[(part>180).sum() for part in (g[:,:28],g[:,34:183],g[:,185:])]
            assert min(counts)>25 and counts[1]>100, (name,i,counts)
            accent=((g-r>40)&(g>180)).sum()
            assert accent>100 if i==selected else accent==0, (name,i,accent)


def check_overlay():
    # The first live preview must already show the Town Hall. This crop
    # comes directly from the first map drawable before AppKit composites it.
    opening=read('map-opening')
    assert opening.shape==(3,283,558)
    first=read('map-opening',(0,0,558,283))
    hall=read('map',(710,63,290,157))
    brook=read('map-brook',(710,63,290,157))
    same,other=[np.corrcoef(first.ravel(),a.ravel())[0,1] for a in (hall,brook)]
    print('Opening frame vs Town Hall and Cuttle Brook',same,other)
    assert first.std()>24 and same>.65 and same>other+.25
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
    for i in range(STOPS):
        y=round(288+i*360/(STOPS-1))
        r,g=rgba[:2,y-8:y+8,835:1065]
        accent=((g-r>40)&(g>180)).sum()
        if i==3:
            assert accent>100 and green[y,834]>45
        else:
            assert accent==0 and (r>200).sum()>100 and green[y,834]<35
    crop=(1345,130,515,240)
    preview,combined=[read(n,crop) for n in ('live-frame','map-composite')]
    agreement=np.corrcoef(preview.ravel(),combined.ravel())[0,1]
    print('Map overlay and',STOPS,'rows verified, preview correlation',agreement)
    assert agreement>.99


if __name__=='__main__':
    files=[arg for arg in sys.argv[1:] if arg!='--overlay']
    for filename in files or ['build/map-tour.csv']:
        timing(Path(filename))
    compare()
    check_limits()
    if '--overlay' in sys.argv:
        check_overlay()
