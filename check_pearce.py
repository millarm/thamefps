"""Check Pearce Memorial Gardens against the mapped site and design code figure 14."""
import json
import xml.etree.ElementTree as ET

import numpy as np
from pyproj import Transformer
from check_windows import read


def position():
    root=ET.parse('thame.osm')
    town=json.load(open('town.json'))
    origin=np.array(town['origin'])
    nodes={n.get('id'):np.array([float(n.get('lon')),float(n.get('lat'))]) for n in root.findall('node')}
    centre=nodes['488787571']
    grid=Transformer.from_crs(4326,27700,always_xy=True).transform(*centre)
    separation=np.linalg.norm(np.array(grid)-[470908,205668])
    print('Map node to Historic England grid reference (m)',round(separation,2))
    assert separation<3
    scale=np.array([69060,-111260])
    assert np.linalg.norm((centre-origin)*scale-[276.91,264.98])<.008
    def way(key):
        return np.array([(nodes[n.get('ref')]-origin)*scale
                         for n in root.find('way[@id="%s"]'%key).findall('nd')])
    path=way('587863722')
    assert abs(path[6:8]-[[281.83,265.49],[276.08,260.40]]).max()<.0051
    assert abs(way('40409831')[1:3]-[[221.93,226.28],[288.53,282.49]]).max()<.0051


def elevation():
    # Landmarks read from the 1450 px-wide design code page 38.
    # Normalise against the cap and the bottom of the main bronze plaque.
    # The road camera position and the actual total height are estimates.
    reference=np.array([403,419,495,525,553],float)
    r,g,b=read('build/pearce.png')
    stone=(r>77)&(abs(g-r)<15)&(r-b<45)&(b>65)
    dark=(r<73)&(abs(r-g)<12)&(abs(g-b)<13)
    def extent(mask,x0,x1,y0,y1):
        rows=np.flatnonzero(mask[y0:y1,x0:x1].mean(axis=1)>.68)+y0
        assert len(rows)>=4
        return rows[0],rows[-1]
    cap=extent(stone,595,605,75,142)[0]
    arms=extent(stone,640,645,119,201)
    drum=extent(dark,592,608,405,464)[0]
    # Stop above the separate strip of bronze fixed to the lowest riser.
    panel=extent(dark,562,638,500,592)
    measured=np.array([cap,np.mean(arms),drum,*panel])
    def normalise(a):
        return (a-a[0])/(a[-1]-a[0])
    errors=abs(normalise(measured)-normalise(reference))
    print('Cap, arms, drum panel, main panel top and bottom (px)',measured)
    print('Absolute vertical differences as percentages of the measured span',np.round(errors*100,2))
    assert errors.max()<.05
    # Red field in the flag and both silhouettes against the rear wall.
    # The animated flag starts on the halyard side of the mast (x=119)
    # and extends northwest, towards the memorial in this camera.
    red=(r>90)&(r>1.6*g)&(r>1.2*b)
    assert red[95:225,125:250].sum()>620 and red[95:225,:112].sum()<50
    for x in [244,953]:
        assert (r[516:606,x-20:x+20]<45).sum()>750
    r,g,b=read('build/pearce-garden.png')
    for x in [460,746]:
        assert ((r>g*1.35)&(r>70))[544:595,x-86:x+86].sum()>300


if __name__=='__main__':
    position()
    elevation()
