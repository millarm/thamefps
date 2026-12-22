"""Measure the two fitted Bertie Road ranges against OS and EA data."""
import json
from pathlib import Path

import numpy as np
from PIL import Image
import rasterio
import shapefile
import shapely as sh

from check_windows import height
from national_grid import registration
from roofs import mesh_height


def read(name):
    return json.loads(Path(name+'.json').read_text())


def check():
    town, roofs = read('town'), read('roofs')
    grid = np.array(read('survey')['elevation']).reshape(-1,311)/100
    transform = registration()
    origin, scale = np.array(town['origin']), np.array([69060,-111260])
    boundary = sh.Polygon(town['boundary']).buffer(0)
    layer = 'build/os.zip/OS OpenMap Local (ESRI Shape File) SP/data/SP_Building.shp'
    with shapefile.Reader(layer) as src, rasterio.open('build/surface.tif') as dsm:
        assert dsm.crs.to_epsg() == 27700
        for key,count in [(220455259,3773),(220455258,4057)]:
            old = np.array(next(b['points'] for b in town['buildings'] if b['id']==key))
            model = read(f'build/bertie-{key}')
            p = np.array(model['points'])
            footprint = sh.Polygon(p)
            assert footprint.is_valid and boundary.contains(footprint)
            for other in town['buildings']:
                if other['id'] != key:
                    assert footprint.intersection(sh.Polygon(other['points']).buffer(0)).area < .001, other['id']
            e,n = transform.transform(*(origin+p.mean(axis=0)/scale))
            outline, = [s for s in src.iterShapes(bbox=[e-1,n-1,e+1,n+1])
                        if sh.Polygon(s.points).contains(sh.Point(e,n))]
            lonlat = np.array(transform.transform(*np.array(outline.points).T,direction='INVERSE')).T
            reference = sh.Polygon((lonlat-origin)*scale)
            offset = footprint.hausdorff_distance(reference)
            assert offset < .01, offset
            i,j = dsm.index(e,n)
            row,col = np.mgrid[i-110:i+110,j-110:j+110]
            east,north = dsm.transform*(col.ravel()+.5,row.ravel()+.5)
            geo = np.array(transform.transform(east,north,direction='INVERSE')).T
            points = (geo-origin)*scale
            use = sh.contains_xy(footprint.buffer(-1),*points.T)
            actual = dsm.read(1,window=((i-110,i+110),(j-110,j+110))).ravel()[use]
            xy = points[use]
            predicted = mesh_height(xy,model)
            err = abs(predicted-actual)
            assert len(err)==count and np.isfinite(err).all()
            assert err.mean()<.06 and np.quantile(err,.95)<.1
            same = sh.contains_xy(sh.Polygon(old).buffer(-1),*xy.T)
            before = mesh_height(xy[same],roofs[str(key)])+height(old.mean(axis=0),grid)
            previous = abs(before-actual[same]).mean()
            assert err[same].mean()<previous
            print(f'{key} OS offset {offset:.3f} m, {count} samples, MAE {err.mean():.3f} m, '
                  f'p95 {np.quantile(err,.95):.3f} m, {same.sum()} common {previous:.3f} to {err[same].mean():.3f} m')


def cabin():
    # Fitted to the raised patch in the first returns. The OS footprint
    # used by the earlier gable covers only part of the observed flat top.
    model = read('build/bertie-cabin')
    p = sh.Polygon(model['points'])
    town, survey = read('town'), read('survey')
    old = np.array(next(b['points'] for b in survey['buildings'] if b['id']==9000000518))
    assert sh.Polygon(town['boundary']).buffer(0).contains(p)
    for b in town['buildings']+survey['buildings']:
        if b['id']!=9000000518:
            assert p.intersection(sh.Polygon(b['points']).buffer(0)).area < .001
    origin,scale = np.array(town['origin']), np.array([69060,-111260])
    transform = registration()
    with rasterio.open('build/surface.tif') as dsm:
        i,j = dsm.index(*transform.transform(*(origin+old.mean(0)/scale)))
        row,col = np.mgrid[i-14:i+14,j-14:j+14]
        east,north = dsm.transform*(col.ravel()+.5,row.ravel()+.5)
        geo = np.array(transform.transform(east,north,direction='INVERSE')).T
        points = (geo-origin)*scale
        mask = sh.contains_xy(p.buffer(-.5),*points.T)
        actual = dsm.read(1,window=((i-14,i+14),(j-14,j+14))).ravel()[mask]
    xy = points[mask]
    err = abs(mesh_height(xy,model)-actual)
    assert len(err)==26 and err.mean()<.02 and err.max()<.05, err
    both = sh.contains_xy(sh.Polygon(old).buffer(-.5),*xy.T)
    ground = height(old.mean(0),np.array(survey['elevation']).reshape(-1,311)/100)
    previous = mesh_height(xy[both],read('roofs')['9000000518'])+ground
    before = abs(previous-actual[both]).mean()
    assert both.sum()==11 and err[both].mean()<before
    print(f'Entrance building, 26 samples, MAE {err.mean():.3f} m, 11 common {before:.3f} to {err[both].mean():.3f} m')


def upper_windows():
    # Project the inner panes of the 13 windows visible from the second
    # parking aisle view. Compare the cool glazing with brick 1.8 m below.
    image = np.array(Image.open('build/bertie-gable.png').convert('RGB'),float)
    assert image.shape == (800,1280,3)
    blue = image[:,:,2]-image[:,:,0]
    plan = np.array(read('build/bertie-220455258')['points'])
    axis = plan[1]-plan[2]
    axis /= np.linalg.norm(axis)
    eye = plan[2]+33.1*axis+10.2*axis[::-1]*[-1,1]
    yard = np.array(read('yard')).reshape(86,46)/2000
    # The yard grid is sampled every two metres and split diagonally.
    q = (eye-[680,810])/2
    i,j = np.floor(q).astype(int)
    a,b = q-[i,j]
    (nw,ne),(sw,se) = yard[j:j+2,i:i+2]
    ground = ((1-a-b)*nw+a*ne+b*sw if a+b<=1 else
              (a+b-1)*se+(1-a)*sw+(1-b)*ne)
    pitch = .162
    angle = np.arctan2(24.3-33.1,10.2)
    focal = 400/np.tan(np.deg2rad(53/2))
    def sample(k,level):
        x,z = 2.21+2.4*k-33.1,10.2-.105
        y = level-ground-1.67
        right = x*np.cos(angle)-z*np.sin(angle)
        front = x*np.sin(angle)+z*np.cos(angle)
        depth = front*np.cos(pitch)+y*np.sin(pitch)
        i = round(640+focal*right/depth)
        j = round(400-focal*(y*np.cos(pitch)-front*np.sin(pitch))/depth)
        return blue[j-2:j+3,i-2:i+3].mean()
    contrast = np.array([sample(k,77.91)-sample(k,76.11) for k in range(13)])
    print('High windows, minimum blue-red contrast against wall',round(contrast.min(),1))
    assert contrast.min()>30, contrast


def openings():
    # Pixel columns read on the 1300 x 400 crop of the page-one aerial.
    # Fit the 1D perspective along the eaves with the two gables and the
    # change in roof span. Omit the obscured openings at the west tree.
    doors, entries, divisions = map(np.array, read('build/bertie-openings'))
    width = np.hypot(138.63, 32.33)
    t = (822-53)/(1212-53)
    k = (99.70/t-width)/(width-99.70)

    def column(x):
        return 53 + 1159*x/(width+(width-x)*k)

    old = np.array([0,15.95,32.01,44.38,56.99,70.99,84.97,99.70,121.03,width])
    side = np.where(np.arange(9)%2, 1, -1)
    previous = np.where(side==1, old[:-1]+3.13, old[1:]-3.13)
    for label, pixels, before, actual in [
            ('Large openings', [267,302,450,493,672,722,976,1033], previous[1:], doors[1:]),
            ('Entries', [238,340,410,538,626,770,927,1084], (previous+4.1*side)[1:], entries[1:])]:
        a = np.abs(column(before)-pixels)
        b = np.abs(column(actual)-pixels)
        print(label, 'old/new mean absolute offset (px)', round(a.mean(),2), round(b.mean(),2),
              'new max', round(b.max(),2))
        assert b.max()<3 and b.mean()<a.mean()*.10
    for i, centres in enumerate(zip(doors, entries)):
        assert all(divisions[i] < p < divisions[i+1] for p in centres)
        assert abs(centres[0]-centres[1]) > 3.46


def glazing():
    grid = np.array(read('survey')['elevation']).reshape(-1,311)/100
    axis = np.array([138.63,32.33])
    axis /= np.linalg.norm(axis)
    doors = read('build/bertie-openings')[0]
    focal = 400/np.tan(np.deg2rad(51/2))

    def level(x, z):
        return height([608.35,784.42]+axis*x+axis[::-1]*[-z,z],grid)

    def sample(x, rise):
        h = level(door,0)+rise-level(camera,10.6)-1.67
        depth = (10.6-inset)*np.cos(.158)+h*np.sin(.158)
        i = round(640+focal*(x-camera)/depth)
        j = round(400-focal*(h*np.cos(.158)-(10.6-inset)*np.sin(.158))/depth)
        return image[j-3:j+4,i-7:i+8].mean((0,1))

    for unit, camera, offsets in [(12,56.99,[-1.326,-.442,.442,1.326]),
                                  (16,120.30,[-1.42,0,1.42]),
                                  (17,120.30,[-1.61,-.805,0,.805,1.61])]:
        name = 'glazed' if unit==12 else 'lights'
        image = np.array(Image.open(f'build/bertie-{name}.png').convert('RGB'),float)
        door = doors[unit-9]
        inset = .163 if unit==12 else .186
        for offset in offsets:
            x = door+offset
            pane = sample(x,1.54)
            assert pane.max()<115 and pane[2]>pane[0], (unit,offset,pane)
            if unit==12:
                assert sample(x,1.9).max()<115 and sample(x,2.94).min()>190
            else:
                paint = sample(x,1.9)
                assert paint[2]-pane[2]>85
                assert (paint[0]>135)==(unit==16)
        print('Unit',unit,'verified',len(offsets),'panes and surrounding finish')


def forecourt():
    # Project the five bay centres at Units 15–16. Look through the
    # empty pair to the hedge, then lower the sample to the tarmac.
    image = np.array(Image.open('build/bertie-parking.png').convert('RGB'),float)
    assert image.shape == (800,1280,3)
    focal = 400/np.tan(np.deg2rad(25.5))
    for x in [98.175,101.225,103.775,106.325,108.875]:
        centre = round(640+focal*(x-103.1)/(13.4-4.6))
        strip = image[:,centre-44:centre+44]
        r,g,b = strip[530:570].transpose(2,0,1)
        leaves = ((g>1.08*r)&(g>1.3*b)).mean()
        tarmac = strip[610:650].mean(axis=2)
        # Separate the high-frequency aggregate from the larger edges of
        # bodywork and wheels by averaging over small patches of the image.
        contrast = tarmac.reshape(5,8,11,8).mean(axis=(1,3)).std()
        if x in (101.225,103.775):
            assert leaves>.85 and contrast<6 and np.diff(tarmac,axis=1).std()>3, (x,leaves,contrast)
        else:
            assert leaves<.08 and contrast>15, (x,leaves,contrast)
    print('Verified three parked cars and two clear views of the hedge')


def shutters():
    # Measure both visible shutters at the boundary of Units 14 and 15.
    image = np.array(Image.open('build/bertie-pair.png').convert('RGB'),float)
    assert image.shape == (800,1280,3)
    r,g,b = image.transpose(2,0,1)
    blue = (b>r*1.65) & (g>r*1.35) & (b>77)
    focal = 400/np.tan(np.deg2rad(51/2))
    for y in [555,585,610]:
        mask = blue[y-5:y+5].mean(axis=0)>.8
        runs = np.flatnonzero(np.diff(np.r_[False,mask,False])).reshape(-1,2)
        pair = runs[runs[:,1]-runs[:,0]>50]
        assert len(pair)==2, pair
        depth = (10.6-.142)/(np.cos(.158)-(400-y)/focal*np.sin(.158))
        x = 85.0+(pair-640)*depth/focal
        widths = x[:,1]-x[:,0]
        centres = x.mean(axis=1)
        assert np.allclose(widths,4.59,atol=.06), widths
        assert np.allclose(centres,[82.01,87.99],atol=.05), centres
    print('Visible blue shutter widths (m)',widths.round(2),'centres',centres.round(2))


if __name__ == '__main__':
    check()
    openings()
    glazing()
    shutters()
    forecourt()
    cabin()
    upper_windows()
