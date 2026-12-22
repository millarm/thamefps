"""Measure the Birdcage roof and façade in the exported game geometry."""
import json
from pathlib import Path

import numpy as np
from PIL import Image
from national_grid import registration
import rasterio
import shapely as sh

from check_windows import height
from roofs import mesh_height


def read(name):
    return json.loads(Path(name + '.json').read_text())


def check():
    town = read('town')
    plan = np.array(next(b['points'] for b in town['buildings'] if b['id'] == 950078075))
    footprint = sh.Polygon(plan)
    assert sh.Polygon(town['boundary']).buffer(0).contains(footprint)
    a, b = plan[0], plan[-1]
    u = (b-a) / np.linalg.norm(b-a)
    n = np.array([-u[1], u[0]])
    # Use the actual positions of the EA pixel centres. Exclude boundary
    # returns that can include both roof and street in a single metre.
    grid = np.array(read('survey')['elevation']).reshape(-1,311)/100
    origin = np.array(town['origin'])
    scale = np.array([69060, -111260])
    transform = registration()
    with rasterio.open('build/surface.tif') as dsm:
        assert dsm.crs.to_epsg() == 27700
        centre = origin+plan.mean(axis=0)/scale
        i,j = dsm.index(*transform.transform(*centre))
        rows,cols = np.mgrid[i-40:i+40,j-40:j+40]
        east,north = dsm.transform*(cols.ravel()+.5,rows.ravel()+.5)
        geo = transform.transform(east,north,direction='INVERSE')
        samples = (np.column_stack(geo)-origin)*scale
        returns = dsm.read(1,window=((i-40,i+40),(j-40,j+40))).ravel()
    old = max(5.85, read('roofs')['950078075']['base']) + height(plan.mean(axis=0), grid)
    model = read('build/bird-roof')
    mask = sh.contains_xy(footprint.buffer(-.74), *samples.T)
    points = samples[mask]
    current = mesh_height(points, model)
    assert np.isfinite(current).all()
    errors = abs(np.column_stack([np.full(len(current),old),current])-returns[mask,None])
    x,depth = (points-a)@u, (a-points)@n
    # Use the same registered cells in both models, without a local shift.
    for group, select, limit in [('Gable',(depth<7.36)&(x<4.64),.8),
                                 ('Steps',(depth<7.36)&(x>=4.64),.35),
                                 ('Rear',depth>=7.36,.40), ('All',depth>0,.45)]:
        before,after = errors[select].mean(axis=0)
        print(f'{group} ({sum(select)}) mean error {before:.3f} to {after:.3f} m')
        assert after < before and after < limit
    assert len(current) == 150


def check_front():
    with Image.open('build/bird-front.png') as frame:
        assert frame.size == (1200,800)
        dark = np.asarray(frame.convert('RGB')).max(axis=2) < 100
    # Compare the vertical proportions of the gable and storeys with
    # Colin Smith's 634 x 430 view. Read the centreline at the peak,
    # eaves beam, jetty and beam above the entrance canopy. This only
    # approximates a common plane because the upper floor projects.
    observed = np.array([8,93,163,245])
    peak = np.flatnonzero(dark[:95,340:420].sum(axis=1)>2)[0]
    coverage = dark[:,265:510].mean(axis=1)
    def beam(lo,hi):
        rows = np.flatnonzero(coverage[lo:hi]>.85)+lo
        assert len(rows) >= 6
        return rows[0]+5
    rendered = np.array([peak,beam(155,225),beam(315,390),beam(485,545)])
    def fractions(y):
        return (y[1:3]-y[0])/(y[3]-y[0])
    difference = abs(fractions(rendered)-fractions(observed))
    print('Gable landmarks', rendered, 'relative height differences', difference.round(3))
    assert difference[0]<.025 and difference[1]<.04
    # Both crossed braces must have a dark centre and open infill to
    # either side. Sample each diagonal away from the crossing as well.
    mid = int(round(np.mean(rendered[2:]))) + 6
    for x in (289,483):
        def patch(dx,dy):
            return dark[mid+dy-4:mid+dy+5,x+dx-4:x+dx+5].mean()
        assert patch(0,0)>.7
        for sign in (-1,1):
            assert patch(sign*21,0)<.1
            for dy in (-38,38):
                assert patch(sign*17,dy)>.5


def check_corner():
    # Keep both baskets separate from the window box and the door.
    with Image.open('build/bird-corner.png') as frame:
        assert frame.size == (1200,800)
        r,g,b = np.asarray(frame.convert('RGB'),dtype=float).transpose(2,0,1)
    petals = (r>g+45) & (b>g+18) & (r>105)
    leaves = (g>r+6) & (g>b+18)
    for x,y,w,h in [(403,545,96,98), (644,544,100,98), (726,665,173,50)]:
        region = np.s_[y:y+h,x:x+w]
        assert petals[region].sum()>130 and leaves[region].sum()>300
    assert petals[565:711,540:610].sum()<10
    # From the lane the near return reflects sky, the second looks
    # towards the other bay. Both have fine dark leading across the glass.
    with Image.open('build/bird-lane.png') as frame:
        assert frame.size == (1200,800)
        for rect in [(552,228,566,334), (666,337,676,420)]:
            patch = np.asarray(frame.crop(rect).convert('RGB'),dtype=float)
            grey = patch.mean(axis=2)
            assert grey.std()>12 and (grey>55).mean()>.40
    print('Checked two glazed returns, two hanging baskets and front sill planter')


def terrace():
    # Recover the clear gap between the two runs of oak boxes from
    # the 48 degree vertical field of view of the street-facing camera.
    with Image.open('build/bird-front.png') as frame:
        assert frame.size == (1200,800)
        r,g,b = np.asarray(frame.convert('RGB'),dtype=float).transpose(2,0,1)
    wood = (r-b>40) & (r>120) & (g-b>18)
    focal = 400 / np.tan(np.deg2rad(24))
    widths = []
    for row in (729,746,761):
        mask = wood[row-4:row+5].mean(axis=0)>.55
        # A trestle visible through the gap can produce a few isolated
        # wood pixels. Require a continuous board on each side.
        spans = np.flatnonzero(np.diff(np.r_[False,mask,False])).reshape(-1,2)
        boards = spans[(spans[:,1]-spans[:,0])>=20]
        left = boards[boards[:,1]<600,1].max()-1
        right = boards[boards[:,0]>600,0].min()
        assert mask[111:492].mean()>.84 and mask[753:1145].mean()>.84
        depth = (14.4-4.87+.2375)/(np.cos(.251)+(row-400)/focal*np.sin(.251))
        widths.append((right-left-1)*depth/focal)
    print('Rendered terrace entrance width in metres',np.round(widths,3))
    assert np.max(np.abs(np.array(widths)-2.338))<.08
    # Check that flowers grow along both runs, leaving the aisle open.
    flowers=(r>g+40)&(b>g+15)&(r>105)
    for x in [173,307,444,805,942,1079]:
        assert flowers[648:700,x-55:x+55].sum()>24
    assert flowers[648:700,530:696].sum()<8

    # Stonegate photograph at 960 x 720. Remove the additional width
    # of the 3:2 game camera, keeping its vertical field of view.
    with Image.open('build/bird-photo.png') as frame:
        assert frame.size == (1200,800)
        r,g,b = np.asarray(frame.convert('RGB'),dtype=float).transpose(2,0,1)
    white = (r>177)&(g>170)&(b>150)&(abs(r-b)<58)
    post = np.flatnonzero(white[365:552,480:650].mean(axis=0)>.92)+480
    assert 18<=len(post)<=34 and np.all(np.diff(post)==1)
    column = 480+(post.mean()-600)*.9
    print('White post on reference scale',round(column,1),'vs approximately 451')
    assert abs(column-451)<15


if __name__ == '__main__':
    check()
    check_front()
    check_corner()
    terrace()
