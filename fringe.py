"""Generate distant terrain, roof silhouettes and vegetation outside play."""
import json
from pathlib import Path

import mapbox_earcut as ear
import numpy as np
from pyproj import Transformer
import rasterio
from rasterio.features import rasterize
from scipy.ndimage import gaussian_filter, maximum_filter, uniform_filter
import shapefile
import shapely as sh
from shapely.ops import transform

from verges import read

bounds = (468750, 204400, 472550, 207250)
X = np.arange(-1850, 1851, 10)
Z = np.arange(-1270, 1481, 10)


def inputs():
    town = read('town')
    lon, lat = town['origin']
    to_os = Transformer.from_crs(4326, 27700, always_xy=True)
    from_os = Transformer.from_crs(27700, 4326, always_xy=True)

    def en(x, z):
        return to_os.transform(lon+np.asarray(x)/69060, lat-np.asarray(z)/111260)

    def local(e, n):
        a, b = from_os.transform(e, n)
        return (np.asarray(a)-lon)*69060, (lat-np.asarray(b))*111260

    layers = []
    for name in ('ground', 'first', 'surface'):
        with rasterio.open('build/fringe/'+name+'.tif') as ds:
            assert tuple(ds.bounds) == bounds and ds.crs.to_epsg() == 27700 and ds.res == (1, 1)
            layers.append(ds.read(1))
            grid = ds.transform
    assert 50 < layers[0].min() < layers[0].max() < 100
    return town, en, local, grid, layers


def ground_grid(en, ground):
    e, n = en(*np.meshgrid(X, Z))
    i, j = (bounds[3]-n).astype(int), (e-bounds[0]).astype(int)
    assert i.min() >= 0 and j.min() >= 0
    cm = np.rint(gaussian_filter(ground, 4)[i, j]*100).astype(int)
    # The central grid stays authoritative, including its shared rim.
    old = np.array(read('survey')['elevation']).reshape(225,311)
    assert np.abs(cm[17:242,30:341]-old).max() <= 1
    cm[17:242,30:341] = old
    return cm


def buildings(zone):
    outlines = []
    with shapefile.Reader('build/os.zip/OS OpenMap Local (ESRI Shape File) SP/data/SP_Building.shp') as src:
        for record in src.iterShapes(bbox=bounds):
            poly = sh.geometry.shape(record.__geo_interface__)
            if poly.area < 18 or not zone.contains(poly):
                continue
            for part in sh.get_parts(poly.buffer(0)):
                if part.area >= 18:
                    outlines.append(part)
    return outlines


def silhouette(poly, local, ground, surface):
    a,b,c,d = poly.bounds
    i,j = int(bounds[3]-d), int(a-bounds[0])
    rows, cols = np.mgrid[i:int(bounds[3]-b)+1,j:int(c-bounds[0])+1]
    mask = sh.contains_xy(poly.buffer(-.55), cols+bounds[0]+.5, bounds[3]-rows-.5)
    heights = surface[rows,cols][mask]
    if len(heights) < 8:
        return
    floor = float(np.median(ground[rows,cols][mask]))
    eave, median, ridge = np.percentile(heights, [17,50,92])
    if not (1.9 < median-floor < 23 and ridge-median < 6 and eave > floor+1.4):
        return
    return gable(transform(local, poly), eave, ridge)


def gable(plan, eave, ridge):
    # Cut the footprint at the long axis of its minimum rectangle. Interpolate
    # height from eaves to ridge on each half to preserve non-convex plans.
    shape = plan.simplify(.25)
    rect = np.array(shape.minimum_rotated_rectangle.exterior.coords)
    arms = np.diff(rect, axis=0)
    lengths = np.linalg.norm(arms, axis=1)
    n = arms[np.argmin(lengths)]/lengths.min()
    u = n[::-1]*[1,-1]
    mid = rect[:4].mean(axis=0)
    extent = lengths.max()+2
    if ridge-eave < .75:
        eave = ridge = median
    roof = []
    for sign in (-1, 1):
        half = sh.Polygon([mid+u*x*extent+n*y*extent*sign for x,y in [(-1,0),(1,0),(1,1),(-1,1)]])
        for piece in sh.get_parts(shape.intersection(half)):
            if piece.area < .1:
                continue
            rings = [np.array(r.coords)[:-1] for r in [piece.exterior,*piece.interiors]]
            xy = np.vstack(rings)
            ends = np.cumsum(list(map(len, rings))).astype('uint32')
            ids = ear.triangulate_float64(xy,ends).reshape(-1,3)
            fraction = np.abs(((xy-mid)*n).sum(axis=1))/(lengths.min()/2)
            xyz = np.column_stack((xy[:,0], ridge+(eave-ridge)*fraction, xy[:,1]))
            roof.extend(xyz[ids[:,::-1]].round(2).tolist())
    if roof:
        return roof


def generate():
    town, en, local, grid, (ground, first, surface) = inputs()
    cm = ground_grid(en, ground)
    town_poly = transform(en, sh.Polygon(town['boundary']))
    zone = town_poly.buffer(360).difference(town_poly.buffer(18))
    sh.prepare(zone)
    outlines = buildings(zone)
    roofs = [r for p in outlines if (r := silhouette(p, local, ground, surface))]
    print(len(outlines), 'OS footprints,',len(roofs),'roof fits')
    roads = [transform(en,sh.LineString(r['points'])).buffer(r['width']/2+1) for r in town['roads']]
    holes = [p.buffer(1) for p in outlines]+roads
    for x,z,h,r,*_ in read('verges'):
        holes.append(sh.Point(*en(x,z)).buffer(r+1))
    mask = rasterize([(zone,1)]+[(p,0) for p in holes],out_shape=ground.shape,transform=grid,dtype='uint8')
    height = first-ground
    penetration = uniform_filter((first-surface > .7).astype('f'),5)
    live = (penetration >= .13) & (height > 1.4) & (height < 32) & (mask>0)
    peaks = gaussian_filter(np.where(live, np.minimum(height,22),0),.8)
    yy,xx = np.where(live & (peaks == maximum_filter(peaks, 5)) & (peaks > 1.2))
    filled = np.zeros_like(mask)
    trees = []
    for k in np.argsort(-peaks[yy,xx],kind='stable'):
        i,j = yy[k],xx[k]
        if filled[i,j]:
            continue
        top = float(np.percentile(height[i-1:i+2,j-1:j+2],90))
        if not 1.6 < top < 31:
            continue
        # Estimate crown width from supported returns in an 11 m neighbourhood.
        nearby = height[i-5:i+6,j-5:j+6]
        count = np.count_nonzero((nearby>max(1.2,top*.4)) & live[i-5:i+6,j-5:j+6])
        radius = min(5.8, .39*top+1.03, np.sqrt(count/np.pi))
        if radius < 1:
            continue
        reach = max(2.4,radius*1.14)
        dy,dx = np.ogrid[-7:8,-7:8]
        filled[i-7:i+8,j-7:j+8] |= (dx*dx+dy*dy < reach*reach)
        x,z = local(bounds[0]+j+.5,bounds[3]-i-.5)
        trees.append([round(float(v),2) for v in (x,z,top,radius)])
    print(len(trees),'canopies,',int(live.sum()),'candidate cells')
    data = dict(ground=cm.ravel().tolist(),groves=trees,roofs=roofs)
    Path('fringe.json').write_text(json.dumps(data,separators=(',',':'))+'\n')


if __name__ == '__main__':
    generate()
