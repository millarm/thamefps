"""Verify Cuttle Brook captures, the two crossings and moving water in Explore."""
from pathlib import Path
import json
import warnings

import numpy as np
import rasterio
from rasterio.errors import NotGeoreferencedWarning


def read(name):
    with warnings.catch_warnings():
        warnings.simplefilter('ignore', NotGeoreferencedWarning)
        with rasterio.open(name) as src:
            return src.read([1, 2, 3]).astype(np.int16)


def check_atlas():
    positions = np.array(json.loads(Path('Water.json').read_text()))
    assert positions.ndim == 2 and positions.shape[1] == 3 and np.isfinite(positions).all()
    # Four Watkins reaches use surveyed cross-sections. Validate every
    # mapped start and end against its fitted section and camera position.
    banks = json.loads(Path('banks.json').read_text())
    fitted = {}
    for run in banks['runs']:
        a,b = np.array(run['a']),np.array(run['b'])
        rows = np.array(run['rows'])
        centres = rows[:,:2]
        reference = np.linspace(a,b,len(rows))
        normal = rows[:,2:4]
        assert np.allclose(np.linalg.norm(normal,axis=1),1)
        assert np.max(np.linalg.norm(centres-reference,axis=1)) < 3.5
        assert np.all((np.abs(np.diff(centres,axis=0)) < .5))
        assert np.all(np.diff(rows[:,5])<0)
        assert rows[:,4].min() >= 1.34 and rows[:,4].max() <= 2.52
        for sign in (-1,1):
            bank = centres + sign*normal*(rows[:,4]+rows[:,6]*.68)[:,None]
            assert np.all(np.diff(bank,axis=0)@(b-a)>0)
        fitted[tuple(a),tuple(b)] = (centres[0],centres[-1])
    assert len(fitted)==4
    town = json.loads(Path('town.json').read_text())
    planar = positions[:,[0,2]]
    reaches = 0
    for stream in town['streams']:
        for a,b in zip(stream,stream[1:]):
            if abs(a[0]) >= 1550 or not -1100 < a[1] < 1140 or a == [-660.65,510.08]:
                continue
            for point in fitted.pop((tuple(a),tuple(b)),(a,b)):
                assert np.linalg.norm(planar-point,axis=1).min() < .001, point
            reaches += 1
    assert not fitted and reaches==255
    print(reaches, 'mapped reaches outside the separate railway channel')
    # Find the camera nearest the mapped deck centre at each bridge.
    ids = []
    for bridge in [(-483.735,380.06), (-656.365,502.87)]:
        dist = np.linalg.norm(positions[:,[0,2]]-bridge,axis=1)
        assert dist.min() < 1.65
        ids.append(dist.argmin())
    # The five still-water camera centres share one level. Check the
    # captures as well as coordinates, including the final atlas row.
    pond = np.array([[-367,174+3.5*i] for i in range(5)])
    pond_ids = []
    for point in pond:
        dist = np.linalg.norm(planar-point,axis=1)
        assert np.count_nonzero(dist<.001)==1
        pond_ids.append(dist.argmin())
    assert np.ptp(positions[pond_ids,1])<.0001
    ids.extend(pond_ids)
    ids.append(len(positions)-1)
    with warnings.catch_warnings():
        warnings.simplefilter('ignore', NotGeoreferencedWarning)
        with rasterio.open('Water.jpg') as src:
            assert src.shape == (96*((len(positions)+11)//12),96*5*12)
            for i in ids:
                region = rasterio.windows.Window(int(i%12)*480,int(i//12)*96,480,96)
                cells = src.read(window=region).mean(axis=0).reshape(96,5,96)
                print('Waterline station',i,'mean levels',cells.mean(axis=(0,2)).round(1))
                assert np.ptp(cells) > 40 and cells.std() > 5
    print(len(positions),'waterline stations,',len(positions)*5,'views')


def check_motion():
    still, drift, bed = (read('build/'+name+'.png') for name in ['brook','brook-motion','brook-bed'])
    assert still.shape == drift.shape == bed.shape == (3,800,1280)
    following = read('build/brook-frame.png')
    step = np.max(abs(following-still),axis=0)
    changed = np.max(abs(still-drift),axis=0)
    reflection = np.max(abs(still-bed),axis=0)
    # Interior of the channel. The projected rail and upper canopy must
    # stay fixed while the reflected banks and highlights move.
    for name,y,x in [('channel',slice(380,630),slice(550,720)),
                     ('rail',slice(715,795),slice(400,900)),
                     ('canopy',slice(0,100),slice(0,350))]:
        motion = changed[y,x]
        surface = reflection[y,x]
        print(name,'mean motion, surface difference',round(motion.mean(),2),round(surface.mean(),2))
        if name == 'channel':
            print('Mean one-frame change',round(step[y,x].mean(),3))
            assert 0.1 < step[y,x].mean() < motion.mean()
            assert np.mean(motion>2) > .18 and surface.mean() > 3
        else:
            assert max(step[y,x].mean(),motion.mean(),surface.mean()) < .1


if __name__ == '__main__':
    check_atlas()
    check_motion()
