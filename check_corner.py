"""Check the Church Road junction on the exported game meshes and EA survey."""
import json
from pathlib import Path

import numpy as np
from PIL import Image
from pyproj import Transformer
import rasterio
import shapely as sh

from check_windows import height
from roofs import mesh_height


def read(name):
    return json.loads(Path(name + '.json').read_text())


def check():
    town, survey, old = read('town'), read('survey'), read('roofs')
    ids = [9000000173, 9000000174]
    plans = {b['id']: np.array(b['points']) for b in survey['buildings']}
    grid = np.array(survey['elevation']).reshape(-1,311)/100
    origin, scale = np.array(town['origin']), np.array([69060, -111260])
    with rasterio.open('build/surface.tif') as dsm:
        assert dsm.crs.to_epsg() == 27700
        centre = origin+plans[ids[0]][0]/scale
        i,j = dsm.index(*Transformer.from_crs(4326,27700,always_xy=True).transform(*centre))
        rows,cols = np.mgrid[i-70:i+70,j-70:j+70]
        east,north = dsm.transform*(cols.ravel()+.5,rows.ravel()+.5)
        geo = Transformer.from_crs(27700,4326,always_xy=True).transform(east,north)
        samples = (np.column_stack(geo)-origin)*scale
        z = dsm.read(1,window=((i-70,i+70),(j-70,j+70))).ravel()
    for key in ids:
        plan = plans[key]
        footprint = sh.Polygon(plan)
        assert sh.Polygon(town['boundary']).buffer(0).contains(footprint)
        mask = sh.contains_xy(footprint.buffer(-.74), *samples.T)
        before = mesh_height(samples[mask],old[str(key)]) + height(plan.mean(axis=0),grid)
        after = mesh_height(samples[mask],read(f'build/corner-{key}'))
        err = abs(np.column_stack([before,after])-z[mask,None])
        a,b = err.mean(axis=0)
        assert len(err) >= 90 and b<a and b < (.81 if key==ids[0] else .38)
        print(f'{key} ({len(err)}) mean absolute roof error {a:.3f} to {b:.3f} m')
    walk = sh.polygons(np.asarray(read('streets')['walk']))
    road = sh.polygons(np.asarray(read('streets')['road']))
    near = sh.Point(plans[ids[0]][0]).buffer(55)
    local = sh.union_all(walk[sh.intersects(walk,near)])
    sealed = local.union(sh.union_all(road[sh.intersects(road,near)]))
    for edge in [plans[ids[0]][:3], [*plans[ids[1]][1:],plans[9000000259][2]]]:
        line = sh.LineString(edge).offset_curve(.84)
        assert line.difference(sealed.buffer(.001)).length < .01
        # The carriageway tapers against the northern end of the brick range.
        assert line.intersection(local).length > min(line.length-.01,39)
        print(f'Footway {line.intersection(local).length:.2f} of {line.length:.2f} m')


def check_gable():
    # British Listed Buildings photo 116062 at 800 x 600. Estimate the
    # position of the two lower uprights from their fractional distance
    # across the face. The near post is taller due to perspective.
    x = np.array([413,573])
    fraction = (x-356)*140 / ((615-x)*160 + (x-356)*140)
    image = np.array(Image.open('build/north-gable.png').convert('RGB'))
    assert image.shape == (800,1200,3)
    grey = image.mean(axis=2)
    # Restrict the search to the two white panels flanking the lower light.
    found = []
    for lo,hi in [(420,507),(693,780)]:
        dark = np.where((grey[550:637,lo:hi]<84).mean(axis=0)>.83)[0]+lo
        assert 7<=len(dark)<=23, dark
        found.append(dark.mean())
    # Project the 4.5 m OS street wall at the approximate depth of the posts.
    focal = 400 / np.tan(np.deg2rad(48/2))
    span = 4.5*focal/(9.03*np.cos(.21)-.37*np.sin(.21))
    error = np.abs((np.array(found)-600)/span+.5-fraction)
    print('Lower timber offsets as fractions of gable width', np.round(error,3))
    assert error.max()<.06


def check_camera():
    # Pixel coordinates on Jerry's 800 x 600 High Street view, BLB 116062.
    # Fit the junction camera to the nine architectural points and the top
    # of St Mary's. Neither the vehicles nor the kerb constrain this fit.
    from scipy.optimize import least_squares
    survey = read('survey')
    grid = np.array(survey['elevation']).reshape(-1,311)/100
    plans = {b['id']:np.array(b['points']) for b in survey['buildings']}
    a,b = plans[9000000173][:2]
    u = (b-a)/np.linalg.norm(b-a)
    basis = np.column_stack([u,u[::-1]*[1,-1]])
    left,right = plans[9000000174][2:]
    along = (right-left)/4.5  # measured end-to-end span used in the fit
    outward = along[::-1]*[-1,1]
    controls = [(0,0,.148,351,509),(4.5,0,.148,617,488),
                (0,.33,2.52,364,333),(4.5,.33,2.52,631,343),
                (0,.33,4.43,380,199),(4.5,.33,4.43,632,231),
                (2.25,.51,6.87,520,42),(2.25,.73,3.04,522,293),(2.25,.73,4.5,521,199)]
    points = [[*(np.dot(left-a+x*along+z*outward,basis)),h,i,j] for x,z,h,i,j in controls]
    church = np.array([-236.8,-391.9])
    points.append([*np.dot(church-a,basis),26.91+height(church,grid)-height(left,grid),57,285])
    X,D,H,U,V = np.array(points).T

    def residual(pose):
        x,d,h,yaw,pitch,focal = pose
        across = (X-x)*np.cos(yaw)-(D-d)*np.sin(yaw)
        along = (D-d)*np.cos(yaw)+(X-x)*np.sin(yaw)
        depth = along*np.cos(pitch)+(H-h)*np.sin(pitch)
        top = (H-h)*np.cos(pitch)-along*np.sin(pitch)
        return np.column_stack([400+focal*across/depth-U,300-focal*top/depth-V]).ravel()

    fit = least_squares(residual,[15,-8,1.7,.45,.16,655],
                        bounds=([10,-13,1.25,0,0,320],[21,-4,2.25,1,.5,1000]))
    x,d,h,yaw,pitch,focal = fit.x
    camera = np.array([x,d,h,x-d*np.tan(yaw),pitch,np.degrees(2*np.arctan(300/focal))])
    errors = np.linalg.norm(fit.fun.reshape(-1,2),axis=1)
    print('Fitted photo camera',camera.round(4),'mean point error',round(errors.mean(),2),'px')
    assert errors.max()<15 and errors.mean()<9
    assert np.allclose(camera,[16.793,-7.805,2.032,19.476,.12715,57.88],atol=.01)


def check_reference_render():
    # Keep the original 4:3 crop. Test the pixels of the rendered silhouette
    # separately from the control-point fit, which cannot detect occlusion.
    im = Image.open('build/north-photo.png').convert('RGB')
    assert im.size==(1200,900)
    im = np.asarray(im.resize((800,600)),dtype=float)
    r,g,b = im.transpose(2,0,1)
    stone = (r>b+9)&(r>132)
    top = np.where(stone[:312,36:80].sum(1)>13)[0]
    assert len(top)>18 and abs(top[0]-283)<9
    edge = np.where(stone[293,:96])[0]
    assert abs(edge.mean()-58)<7 and len(edge)>25
    print('Rendered belfry skyline',top[0],'px versus photo 283 px')
    for row,left,right in [(240,473,564),(399,455,535)]:
        dark = np.where(im[row,440:567].mean(axis=1)<117)[0]+440
        assert len(dark)>70 and abs(dark[0]-left)<15 and abs(dark[-1]-right)<15
        print('Window span',dark[0],dark[-1],'versus photo',left,right)

    # Sample the rising double line below the first car, clear of the turn.
    # A broad search area catches a misplaced kerb as well as missing paint.
    yellow = (r>100)&(g>88)&(r>b*1.35)&(g>b*1.18)
    offsets = []
    for row,photo in [(493,66),(514,48),(535,30),(554,14),(571,11)]:
        xs = np.where(yellow[row-3:row+4,:155].mean(axis=0)>.36)[0]
        runs = [group for group in np.split(xs,np.where(np.diff(xs)>1)[0]+1) if len(group)>=4]
        assert len(runs)==2 and runs[1][0]-runs[0][-1]>=3, (row,runs)
        offsets.append((runs[0].mean()+runs[1].mean())/2-photo)
    print('Double line centre offsets in photo pixels',np.round(offsets,1))
    assert np.abs(offsets).max()<28 and np.mean(np.abs(offsets))<21
    plate = yellow[433:447,60:123]
    assert plate.sum()>65


if __name__ == '__main__':
    check()
    check_gable()
    check_camera()
    check_reference_render()
