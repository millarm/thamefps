"""Reproject the park routes into the native overhead view from --test --render."""
import json
import numpy as np
import shapely as sh
from check_windows import read, height

survey=json.load(open('survey.json'))
grid=np.array(survey['elevation']).reshape(-1,311)/100
routes=json.load(open('crescent.json'))['paths']
view=read('build/crescent-overview.png')
assert view.shape==(3,800,1200)
eye=np.array([183,312])
y=height(eye,grid)+114
angle=np.pi/2-1.558
focal=400/np.tan(np.deg2rad(27))

def pixels(points):
    # Looking south almost straight down, so east is screen left.
    dx,dz=(points-eye).T
    drop=y-.05-np.array([height(p,grid) for p in points])
    distance=drop*np.cos(angle)+dz*np.sin(angle)
    x=600-focal*dx/distance
    z=400+focal*(drop*np.sin(angle)-dz*np.cos(angle))/distance
    assert min(x)>0 and max(x)<1200 and min(z)>0 and max(z)<800
    return view[:,z.astype(int),x.astype(int)].T

for r in routes:
    line=sh.LineString(r['points'])
    samples=np.arange(4,line.length-4,.4)
    # Keep both verges within the render near its southern clipping edge.
    samples=samples[sh.get_y(sh.line_interpolate_point(line,samples))<367]
    def stations(ds):
        return sh.get_coordinates(sh.line_interpolate_point(line,ds))
    axis=stations(samples)
    tangent=(stations(samples+.05)-stations(samples-.05))/.1
    normal=tangent[:,::-1]*[1,-1]
    core=pixels(axis)
    edges=np.stack([pixels(axis+normal*side) for side in (-2.35,2.35)])
    # Compare each station with the mean across its two verges. Lighting
    # changes along a route as paths pass into shadow beneath the trees.
    bright=core.mean(axis=1)>edges.mean(axis=(0,2))+10
    assert len(axis)>=25 and bright.mean()>.90, (r['parkWalk'],bright.mean())
    print(r['parkWalk'],len(axis),'median path / verges',np.median(core,axis=0),np.median(edges,axis=(0,1)),
          'fraction brighter',bright.mean())
