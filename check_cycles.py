"""Town Hall cycle stands. Check the mapped point and the design-code view."""
import json
from pathlib import Path
import xml.etree.ElementTree as ET

import numpy as np
from scipy.optimize import least_squares

from check_windows import read


def mapped_point():
    node=ET.parse('thame.osm').find('node[@id="6763792194"]')
    tags={tag.get('k'):tag.get('v') for tag in node.findall('tag')}
    assert tags['bicycle_parking']=='stands' and int(tags['capacity'])==16
    lon,lat=json.loads(Path('town.json').read_text())['origin']
    point=np.array([(float(node.get('lon'))-lon)*69060,(lat-float(node.get('lat')))*111260])
    along=np.array([16.06,15.66])
    along/=np.linalg.norm(along)
    across=np.array([along[1],-along[0]])
    local=(point+[1.99,1.94])@np.array([across,along]).T
    print('OSM position in Hall coordinates',local.round(3))
    assert np.linalg.norm(local-[5.85,4])<.015


# Council design code p.49, figure 37. The page is 1450 px wide and
# the photograph spans x 618..1357, y 99..924. The points below are
# architectural anchors on the gable, annex, eaves, sills and arches.
points=np.array([[0,8.47,12.7,774,109],[5.05,8.47,8.45,1024,192],[4.85,8.34,.16,1034,826],
 [4.85,11.215,.16,841,863],[4.85,11.215,3.12,841,582],[4.85,8.34,3.12,1032,600],
 [0,8.47,9.65,765,232],[0,8.47,6.32,770,417],[4.85,6.382,7.68,1086,293],
 [4.85,2.47,7.68,1190,354],[4.85,-1.44,7.68,1260,392],[4.85,-5.35,7.68,1329,418],
 [4.85,6.382,1.07,1100,735],[4.85,2.47,1.07,1216,723],[4.85,-1.44,1.07,1296,710]])


def project(t,xyz):
    x,z,y,yaw,pitch,fov=t
    u,v,w=(xyz-[x,z,y]).T
    side=u*np.cos(yaw)-v*np.sin(yaw)
    ahead=-u*np.sin(yaw)-v*np.cos(yaw)
    depth=ahead*np.cos(pitch)+w*np.sin(pitch)
    up=w*np.cos(pitch)-ahead*np.sin(pitch)
    return np.array([987.5,511.5])+np.column_stack([side,-up])*(412.5/np.tan(fov/2)/depth)[:,None]


def camera():
    def residual(t):
        return (project(t,points[:,:3])-points[:,3:]).ravel()
    fit=least_squares(residual,[12,17,1.7,.76,.19,1],
                      bounds=([7,12,1.,.1,0,.4],[28,35,5.,1.55,.65,1.75]))
    error=np.linalg.norm(fit.fun.reshape(-1,2),axis=1)
    print('Camera',fit.x.round(5),'median and max anchor residual',np.median(error).round(2),error.max().round(2))
    assert np.median(error)<15 and error.max()<46
    # Invert the fit for the two outer hoops on a local pavement plane.
    feet=[]
    for mark in [[1054,863],[1001,855],[1136,841],[1094,835]]:
        def floor(x):
            return project(fit.x,np.array([[*x,.16]]))[0]-mark
        feet.append(least_squares(floor,[5.85,6.5]).x)
    centres=np.array(feet).reshape(2,2,2).mean(1)
    print('Outer silver stands from photograph',centres.round(2))
    assert np.max(abs(centres-[[6.05,9.55],[6.05,8.05]]))<.2


def rendered():
    r,g,b=read('build/cycle-photo.png')
    assert r.shape==(825,739)
    # Detect six pale vertical tubes against the brickwork. These x positions
    # were marked at mid-height on the 1450 px page, relative to the crop.
    pale=(b>100)&(r>90)&(b>r-3)&(abs(b-r)<25)
    cols=np.flatnonzero(pale[701:721,375:524].mean(0)>.74)+375
    spans=np.split(cols,np.flatnonzero(np.diff(cols)>1)+1)
    centres=np.array([v.mean() for v in spans if len(v)>=2])
    assert len(centres)==6, centres
    delta=centres-[383,426,440,464,483,518]
    print('Stand leg horizontal offsets against figure 37 (px)',delta)
    assert abs(delta).max()<13 and abs(delta).mean()<6
    # Independent checks of the plate and green bin, neither used for
    # the camera fit. Exclude the dark blue door to the left of the sign.
    for name,mask,x0,x1,y0,y1,expected in [
        ('one-way sign',(b>r*1.35)&(b>65)&(g<110),80,160,470,545,[134,524]),
        ('bin',(g>1.3*r)&(g>25)&(b<g),20,145,625,780,[78,712])]:
        y,x=np.where(mask[y0:y1,x0:x1])
        assert len(y)>600
        observed=np.array([np.percentile(x,[1,99]).mean()+x0,np.percentile(y,[1,99]).mean()+y0])
        print(name,'centre offset (px)',observed-expected)
        assert np.linalg.norm(observed-expected)<30


if __name__=='__main__':
    mapped_point()
    camera()
    rendered()
