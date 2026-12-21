"""Measure the Marston Road blocks and the passage in the exported scene."""
from pathlib import Path
import argparse
import json

import numpy as np
from pyproj import Transformer
import rasterio
import shapely as sh

from check_windows import read
from marston import sections
from roofs import mesh_height


def compare(folder=Path('.'), original=False):
    town = json.loads(Path('town.json').read_text())
    survey = json.loads((folder/'survey.json').read_text())
    roofs = json.loads((folder/'roofs.json').read_text())
    ids = {key for _,key,_ in sections()}
    blocks = {b['id']:sh.Polygon(b['points']) for b in survey['buildings'] if b['id'] in ids}
    assert len(blocks) == (4 if original else 13)
    area = sh.union_all(list(blocks.values()))
    ends = [[812.69,-231.67], [794.18,-208.68]]
    route = next(r for r in town['roads'] if [r['points'][0],r['points'][-1]]==ends)
    assert route['width']==1.8 and len(route['points'])==4
    path = sh.LineString(ends if original else route['points'])
    print(folder, 'path obstructed (m)', round(area.intersection(path).length,2),
          'nearest wall (m)', round(area.distance(path),2))
    if not original:
        assert area.distance(path) > 1.00
        obstacles = [sh.Polygon(b['points']).buffer(0) for b in town['buildings']+survey['buildings']
                     if b['id'] not in ids]
        obstacles.extend(sh.LineString(r['points']).buffer(r['width']/2) for r in town['roads'])
        assert not len(sh.STRtree(obstacles).query(area, predicate='intersects'))
        assert abs(area.area-sum(p.area for p in blocks.values())) < .001
        assert sh.Polygon(town['boundary']).buffer(0).contains(area)
    with rasterio.open('build/ground.tif') as ground, rasterio.open('build/surface.tif') as top:
        assert ground.transform == top.transform and top.crs.to_epsg()==27700
        origin = np.array(town['origin'])
        e,n = Transformer.from_crs(4326,27700,always_xy=True).transform(
            origin[0]+780/69060, origin[1]+210/111260)
        i,j = ground.index(e,n)
        window = ((i-85,i+85),(j-100,j+100))
        z = (top.read(1,window=window)-ground.read(1,window=window)).ravel()
        yy,xx = np.mgrid[i-85:i+85,j-100:j+100]
        e,n = ground.transform*(xx.ravel()+.5,yy.ravel()+.5)
        lon,lat = Transformer.from_crs(27700,4326,always_xy=True).transform(e,n)
        xy = (np.column_stack((lon,lat))-origin)*[69060,-111260]
    # The roof survey itself informed these estimates.
    heights = np.full(len(z),np.nan)
    for k,p in blocks.items():
        valid = sh.contains_xy(p,*xy.T)
        heights[valid] = mesh_height(xy[valid],roofs[str(k)])
        assert np.isfinite(heights[valid]).all()
    interior = sh.contains_xy(area.buffer(-.8),*xy.T)
    samples = abs(z[interior]-heights[interior])
    along = sh.contains_xy(path.buffer(.55,cap_style='flat'),*xy.T)
    print('Path cells, above 4 m',along.sum(),(z[along]>4).sum())
    print('Roof interior',len(samples),'median, mean, p90 error (m)',
          np.round([np.median(samples),samples.mean(),np.percentile(samples,90)],3))
    if not original:
        assert along.sum() >= 28 and not np.any(z[along] > 4)
        assert len(samples)>950 and np.median(samples)<.24 and samples.mean()<.42
    return heights,z,xy,area


def rendered():
    from check_windows import height
    grid = np.array(json.loads(Path('survey.json').read_text())['elevation']).reshape(225,311)/100
    path = np.array([[794.18,-208.68],[798.89,-212.59],[808.92,-225.06],[812.69,-231.67]])
    for route, name, pitch, fov in [(path,'path',.13,63), (path[::-1],'return',.1,61)]:
        frame = read('build/marston-'+name+'.png')
        assert frame.shape == (3,800,1200)
        origin = route[0]
        u = route[-1]-origin
        u /= np.linalg.norm(u)
        right = u[::-1]*[-1,1]
        focal = 400/np.tan(np.deg2rad(fov/2))
        def point(p, y):
            depth = (p-origin)@u
            rise = height(p,grid)+y-height(origin,grid)-1.72
            scale = focal/(depth*np.cos(pitch)+rise*np.sin(pitch))
            x = 600+scale*((p-origin)@right)
            row = 400-scale*(rise*np.cos(pitch)-depth*np.sin(pitch))
            return frame[:,int(row)-2:int(row)+3,int(x)-2:int(x)+3].mean(axis=(1,2))
        # Sample the path through the former building in both directions.
        # Each line of sight starts at an unchanged junction.
        strip = np.linspace(route[1],route[2],21)
        pavement = np.array([point(p,.04) for p in strip])
        red,green,blue = pavement.T
        visible = (abs(red-green)<19)&(abs(blue-green)<25)&(green>47)
        print(name, 'visible paving samples', visible.sum(), 'of', len(strip))
        assert visible.sum() >= 17
        for sign in [-1,1]:
            sides = np.array([point(p+right*sign*2,2.1) for p in strip[7:14]])
            assert np.median(sides[:,0]-sides[:,1])>18


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--before', type=Path, help='Previous survey.json and roofs.json directory')
    parser.add_argument('--geometry-only', action='store_true')
    args = parser.parse_args()
    new, z, xy, area = compare()
    if args.before:
        old, _, _, previous = compare(args.before, True)
        both = np.isfinite(old)&np.isfinite(new)
        print('Common roof cells',both.sum(),'mean absolute errors in metres',
              np.mean(abs(old[both]-z[both])),np.mean(abs(new[both]-z[both])))
        mask = sh.contains_xy(area.union(previous).buffer(2),*xy.T)
        for label, heights in [('Earlier', old), ('Revised',new)]:
            observed = (z > 4)&mask
            model = np.isfinite(heights)&mask
            print(label,'overlap with high returns',round((model&observed).sum()/(model|observed).sum(),3))
    if not args.geometry_only:
        rendered()
