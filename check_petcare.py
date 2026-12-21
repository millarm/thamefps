"""Audit No. 15 in the figure 8 camera and sample the native roof collision mesh."""
import json
from pathlib import Path

import numpy as np
import rasterio
from scipy.interpolate import RegularGridInterpolator

from check_windows import read
from national_grid import registration


def frontage_cells(a, b):
    """EA surface above ground in local metres for a short Cornmarket frontage."""
    origin = json.loads(Path('town.json').read_text())['origin']
    a, b = np.array([a, b])
    centre = (a+b)/2
    along = (b-a)/np.linalg.norm(b-a)
    back = along[::-1]*[1, -1]
    tx = registration()
    with rasterio.open('build/ground.tif') as ground, rasterio.open('build/surface.tif') as top:
        assert top.transform == ground.transform and top.crs.to_epsg() == 27700
        e, n = tx.transform(*(centre/[69060, -111260]+origin))
        i, j = ground.index(e, n)
        y, x = np.mgrid[i-12:i+13, j-12:j+13]
        e, n = ground.transform*(x+.5, y+.5)
        lon, lat = tx.transform(e, n, direction='INVERSE')
        q = (np.stack([lon, lat], axis=-1)-origin)*[69060, -111260]-centre
        z = (top.read(1)-ground.read(1))[y, x]
    return q@back, q@along, z


def roofs():
    depth, offset, z = frontage_cells([50.35, 91.8], [45.46, 87.03])
    data = np.loadtxt('build/pet-roof.csv', delimiter=',', skiprows=1).reshape(57, 69, 3)
    sample = RegularGridInterpolator((data[:, 0, 1], data[0, :, 0]), data[:, :, 2])
    for name, left, right, count in [('upper', -3.4, 1.52, 28), ('lower', 1.52, 3.4, 12)]:
        mask = (depth > 0) & (depth < 5.7) & (offset >= left) & (offset < right)
        assert mask.sum() == count
        measured = z[mask]
        old = np.interp(depth[mask], [-.25, 3.22, 6.14], [8.05, 9.52, 7.36])
        current = sample((depth[mask], offset[mask]))
        errors = abs(np.array([old, current])-measured)
        print(name, count, 'cells, previous/current mean absolute differences (m)', errors.mean(1).round(3),
              'medians', np.median(errors, axis=1).round(3))
        assert errors[1].mean() < .58 and errors[1].mean() < .6*errors[0].mean()



def openings(path):
    im = read(path)
    assert im.shape == (3, 778, 1100)
    centres = []
    # Use red to distinguish the blue sky reflection from the pale frame.
    # Cut above the attic rails and below the lower transoms. Ignore the
    # next building beyond the second upper sash.
    for top, bottom, left, right, count in [(242, 248, 790, 1100, 2), (395, 415, 837, 1073, 3)]:
        dark = im[0, top:bottom, left:right].mean(axis=0) < 125
        edges = np.flatnonzero(np.diff(np.r_[False, dark, False])).reshape(-1, 2)
        spans = [(a+b-1)*.5+left for a, b in edges if b-a > 20]
        assert len(spans) >= count, (path, spans)
        centres.extend(spans[:count])
    return np.array(centres)


def photo():
    target = openings('build/figure8.png')
    # Identical strips in the render from 10d7f73.
    previous = np.array([863, 1062.5, 917.5, 974, 1032])
    actual = openings('build/bank-photo.png')
    errors = abs(actual-target)
    print('Window centre columns, photo / render', target, actual)
    print('Mean absolute horizontal difference (px), previous / current',
          abs(previous-target).mean(), errors.mean())
    assert errors.max() < 7 and errors.mean() < 4
    edges = []
    for path in ['build/figure8.png', 'build/bank-photo.png']:
        red = read(path)[0, 135:151, 980:1070].mean(axis=0)
        stack = np.flatnonzero(red < 126)+980
        assert 32 <= len(stack) <= 44 and np.max(np.diff(stack)) == 1
        edges.append([stack.min(), stack.max()])
    print('Chimney edges, photo / render', np.array(edges))
    assert np.max(abs(np.diff(edges, axis=0))) < 5


def logos(path):
    from scipy.ndimage import label, find_objects

    r,g,b = read(path)
    y,x = np.indices(r.shape)
    # Segment the teal paw in the lower fascia by its largest connected
    # area, excluding the line of lettering beneath the pad.
    mid = (x>895)&(x<975)&(y>=488)&(y<=525)&(g>r+11)&(g>b-8)&(g>52)
    blobs, count = label(mid)
    assert count>0, path
    biggest = np.argmax(np.bincount(blobs.ravel())[1:])+1
    pad = blobs==biggest
    assert pad.sum()>400, path
    # Small end panels are enclosed by blue. Ignore the pale rendered wall.
    centres=[]
    mask = (g>112)&(b>112)&(r>110)
    for left, top in [(814, 309), (974, 299)]:
        shapes, _ = label(mask[top:top+37, left:left+39])
        for sy,sx in find_objects(shapes):
            if 14<=sx.stop-sx.start<=26 and 6<=sy.stop-sy.start<=13:
                centres.append([left+(sx.start+sx.stop-1)/2, top+(sy.start+sy.stop-1)/2])
    assert len(centres)==2, centres
    return np.array([x[pad].mean(),y[pad].mean()]),np.array(centres)


def signs():
    target, ends = logos('build/figure8.png')
    actual, panels = logos('build/bank-photo.png')
    # Centre of the same colour mask in the previous c583c87 render.
    previous = np.array([918.729, 506.5])
    error = np.linalg.norm(actual-target)
    print('Main paw centre, photo / render', target.round(2), actual.round(2))
    print('Centre displacement in pixels, previous / current',
          np.round([np.linalg.norm(previous-target), error], 2))
    print('Upper panel centres, photo / render', ends, panels)
    assert error<6 and np.max(np.linalg.norm(panels-ends, axis=1))<5


def displays():
    """Compare two viewpoints with shelves occupied, simplified and empty."""
    from check_windows import height, load

    terrain = np.array(load('survey')['elevation']).reshape(-1, 311)*.01
    a, b, c = np.array(next(v['points'] for v in load('town')['buildings'] if v['id']==950078059)[:3])
    u = (c-a)/np.linalg.norm(c-a)
    n = u[::-1]*[-1, 1]
    target = (a+c)*.5-u*.945
    # The central bowl sits in bay two, behind the glass on the first OSM edge.
    along = (b-a)/np.linalg.norm(b-a)
    out = along[::-1]*[-1, 1]
    centre = a+(b-a)*.75
    observed = []
    for name, depth, shift, fov, pitch in [('pet-display', 4.12, 0, 35, -.05),
                                           ('pet-side', 3.13, -2.35, 39, -.048)]:
        full, flat, empty = [read(f'build/{name}-{mode}.png') for mode in ('full', 'flat', 'empty')]
        assert full.shape == flat.shape == empty.shape == (3, 512, 1024)
        delta = abs(full-empty).max(0)>6
        error = abs(full-flat).sum()/abs(full-empty).sum()
        correlation = np.corrcoef((full-empty)[:, delta].ravel(), (flat-empty)[:, delta].ravel())[0, 1]
        print(name, 'visible pixels', delta.sum(), 'relative colour error and correlation',
              np.round([error, correlation], 3))
        assert delta.sum()>110000 and error<.32 and correlation>.80
        eye = target+n*depth+u*shift
        look = (target-eye)/np.linalg.norm(target-eye)
        right = look[::-1]*[-1, 1]
        focal = 256/np.tan(np.deg2rad(fov/2))

        def project(z, y):
            ray = centre+out*z-eye
            ahead = ray@look
            h = height((a+b)/2, terrain)+y-height(eye, terrain)-1.58
            return np.array([512+focal*(ray@right)/(ahead*np.cos(pitch)+h*np.sin(pitch)),
                             256-focal*np.tan(np.arctan2(h, ahead)-pitch)])

        x, y = project(-.297, 1.09)
        row = round(y)
        band = delta[row-3:row+4].mean(0)>.55
        spans = np.flatnonzero(np.diff(np.r_[False, band, False])).reshape(-1, 2)
        left, right_edge = next((lo, hi) for lo, hi in spans if lo<x<hi)
        actual = (left+right_edge-1)/2
        glass = project(.174, 1.09)[0]
        print(name, 'middle bowl centre, projection and glass plane', np.round([actual, x, glass], 2))
        assert right_edge-left>38 and abs(actual-x)<4
        observed.append(actual-glass)
    # A flat graphic fixed to the pane would stay at zero in both views.
    assert abs(observed[0])<4 and observed[1]<-40


if __name__ == '__main__':
    roofs()
    photo()
    displays()
    signs()
