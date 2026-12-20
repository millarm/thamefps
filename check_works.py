"""Reproject the December 2026 council photograph and audit Southern Road."""
import json
from pathlib import Path

import numpy as np
from scipy.optimize import least_squares
from check_windows import read


def camera(t):
    x,z,h,yaw,pitch,f=t
    u=np.array([np.cos(yaw),np.sin(yaw),0])
    d=np.array([np.sin(yaw),-np.cos(yaw),0])
    v=np.array([0,0,1.])
    return np.array([x,z,h]),u,np.cos(pitch)*d-np.sin(pitch)*v,np.sin(pitch)*d+np.cos(pitch)*v,f


def project(t,p):
    c,u,d,v,f=camera(t)
    a=np.asarray(p)-c
    return np.array([750+f*(a@u)/(a@d),422-f*(a@v)/(a@d)]).T


# Hand-marked pixels on the council aerial rescaled to 1500 by 844.
# Positions are relative to the Scout Hall ground level. This small number
# of controls supports a visual alignment, not a measured site survey.
buildings={b['id']:b for b in json.loads(Path('town.json').read_text())['buildings']}
hall=buildings[322648554]['points']
points=[[*hall[i],2.7] for i in [3,2,1]]+[[*hall[2],0],[-236.8,-391.9,18]]
marks=np.array([[587,520],[779,548],[860,514],[779,575],[1404,315]])


def residual(t):
    horizon=422-t[5]*np.tan(t[4])
    return np.r_[(project(t,points)-marks).flatten(),(horizon-292)*.5]


t=least_squares(residual,[-212,208,27,-.55,.14,960]).x
error=np.linalg.norm(project(t,points)-marks,axis=1)
print('Camera', t.round(3), 'control errors',error.round(1))
assert error.max()<6
# Ground positions chosen using this alignment, not independent samples.
corners=[[-238.3,146,0],[-238.3,133.8,0],[-267.1,133.8,0],
         [-231,160.8,0],[-204,125,0],[-225,149,0]]
pixels=np.array([[869,699],[941,648],[648,592],[862,820],[1490,711],[1047,762]])
fit=np.linalg.norm(project(t,corners)-pixels,axis=1)
print('Foundation and fence reprojection errors',fit.round(1))
assert fit.max()<8

# Compare the actual rendered timber edges to five marks on the same photo,
# allowing for the imperfect camera estimate, ground slope and form height.
r,g,b=read('build/works-air.png')
assert r.shape==(844,1500)
y,x=np.where((r>g*1.2)&(g>b*1.4)&(r>140))
distances=[np.hypot(x-a,y-c).min() for a,c in
           [(869,699),(941,648),(648,592),(712,573),(571,558)]]
print('Rendered formwork distances to aerial marks',np.round(distances,2))
assert max(distances)<16
assert ((r[610:680,845:945]>1.45*g[610:680,845:945])).sum()<500
# Banner on the road, glazed Scout entrance, and the two foreground machines.
r,g,b=read('build/works-road.png')[:,330:470,540:840]
assert ((r>1.45*g)&(b>1.4*g)&(r>40)).sum()>18000
r,g,b=read('build/works-hall.png')[:,390:585,265:535]
assert ((g>1.3*r)&(b>1.25*r)).sum()>25000
r,g,b=read('build/works-field.png')
red=(r>1.55*g)&(r>1.4*b)&(r>95)
gold=(r>g*1.2)&(g>b*1.4)&(r>140)
assert red[265:430,680:910].sum()>4200
assert gold[340:430,110:240].sum()>500
print('Verified Southern Road banner, Scout entrance, formwork and both foreground excavators')
