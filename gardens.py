"""Recover likely low planting on residential setbacks from the EA lidar grids."""
import json
from pathlib import Path

import arnold
import numpy as np
from pyproj import Transformer
import rasterio
from scipy.ndimage import uniform_filter
from scipy.spatial import cKDTree
import shapely as sh
import split_drives
import stock


def geometry():
    town=json.loads(Path('town.json').read_text())
    survey=json.loads(Path('survey.json').read_text())
    streets=json.loads(Path('streets.json').read_text())
    homes=json.loads(Path('homes.json').read_text())
    boundary=sh.Polygon(town['boundary']).buffer(0)
    plots=[]
    obstacles=[sh.Polygon(b['points']).buffer(0) for b in town['buildings']+survey['buildings']]
    for b in survey['buildings']:
        if b['id'] not in (arnold.CENTRAL_SIDE, arnold.EAST_SIDE):continue
        a,c=np.array(b['points'][:2])
        u=(c-a)/np.linalg.norm(c-a)
        n=u[::-1]*[-1,1]
        run=6.43 if b['id']==arnold.CENTRAL_SIDE else 6.66
        obstacles.append(sh.LineString([(a+c)/2,(a+c)/2+n*run]).buffer(1.28,cap_style='flat'))
    for key,h in homes.items():
        a=np.array(h['a'])
        u=np.array(h['b'])-a
        length=np.linalg.norm(u)
        u/=length
        n=np.array([-u[1],u[0]])
        if 'wing' in h:
            wing=h['wing']
            centre=a+wing['x']*u
            front=centre+wing['depth']*n
            obstacles.append(sh.LineString([centre,front]).buffer(wing['half']+.16,cap_style='flat'))
            if wing['garage']:
                obstacles.append(sh.LineString([front,wing['driveEnd']]).buffer(1.48))
        if 'garageRun' in h:
            centre=a+(length-2.04)*u
            obstacles.append(sh.LineString([centre,centre+n*3.4]).buffer(2.07,cap_style='flat'))
            obstacles.append(sh.LineString([centre,centre+n*h['garageRun']]).buffer(1.48,cap_style='flat'))
        limits=[0,*h['splits'],length]
        for j,(lo,hi) in enumerate(zip(limits,limits[1:])):
            run=h['runs'][j]
            if run<=1.8:continue
            side=1 if (int(key)+j)%2==0 else -1
            door=a+u*(0.5*(lo+hi)+(h['doors'][j] if 'doors' in h else h.get('door', side*min((hi-lo)*.263,2.4))))
            radius=1.36 if h['drives'][j] else .485
            obstacles.append(sh.LineString([door,door+n*run]).buffer(radius,cap_style='flat'))
            if run>3.5:
                plots.append(sh.Polygon([a+u*x+n*y for x,y in
                              [(lo,1.55),(hi,1.55),(hi,run),(lo,run)]]))
    obstacles.extend(sh.polygons(np.asarray(streets['road']+streets['walk'])))
    obstacles.extend(sh.Polygon(row).buffer(0) for row in town['lots']+town['bays'])
    obstacles.extend(sh.LineString(r['points']).buffer(r['width']/2) for r in town['roads'] if r['width']<3.5)
    obstacles.extend(sh.Point(t[:2]).buffer(.3) for t in survey['trees']+town['trees'])
    obstacles.extend(split_drives.pads())
    obstacles.append(boundary.boundary)
    return town['origin'],boundary,sh.STRtree(plots),sh.STRtree(obstacles)


def candidates():
    with rasterio.open('build/first.tif') as first, rasterio.open('build/surface.tif') as last, rasterio.open('build/ground.tif') as ground:
        assert first.crs.to_epsg()==27700 and first.transform==last.transform==ground.transform
        high=first.read(1)
        height=high-ground.read(1)
        spread=high-last.read(1)
        grid=first.transform
        height[stock.outdated_cells(height.shape,grid)]=0
    # Require evidence of penetration through vegetation. Low solid returns
    # alone could represent parked cars, sheds or boundary walls.
    canopy=(height>.39)&(height<3.25)
    layered=canopy&(spread>.19)
    neighbours=uniform_filter(layered.astype('f'),3)*9
    row,col=np.where(layered&(neighbours>1.5))
    x,y=grid*(col+.5,row+.5)
    lon,lat=Transformer.from_crs(27700,4326,always_xy=True).transform(x,y)
    origin,boundary,plots,obstacles=geometry()
    xy=np.round((np.column_stack((lon,lat))-origin)*[69060,-111260],2)
    points=sh.points(xy)
    ids=np.unique(plots.query(points,predicate='within')[0])
    ids=ids[sh.contains(boundary,points[ids])]
    pairs,dist=obstacles.query_nearest(points[ids],return_distance=True,all_matches=False)
    dist=dist[np.argsort(pairs[0])]
    valid=dist>.56
    ids=ids[valid]
    z=height[row[ids],col[ids]]
    radius=np.minimum(.70+.18*z,dist[valid]-.06)
    gap=spread[row[ids],col[ids]]
    print('Layered garden returns',len(z),np.percentile(z,[5,25,50,75,95]))
    data=np.column_stack((xy[ids],z,radius,gap)).round(2)
    rows=[dict(zip(("x","z","height","radius","gap"),row),joins=[]) for row in data.tolist()]
    # Neighbouring, nearly level tops with a dense lower return often
    # describe a continuous hedge. Clear the full connecting strip too.
    for i,j in sorted(cKDTree(data[:,:2]).query_pairs(1.05)):
        if min(z[i],z[j])<1.2 or abs(z[i]-z[j])>.45:continue
        if min(gap[i]/z[i],gap[j]/z[j])>.78:continue
        axis=sh.LineString(data[[i,j],:2])
        if not obstacles.query(axis,predicate='dwithin',distance=.51).size:
            rows[i]['joins'].append(j)
    return rows


if __name__=='__main__':
    Path('gardens.json').write_text(json.dumps(candidates(),separators=(',',':'))+'\n')
