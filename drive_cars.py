"""Find vehicle-sized rises on the game's existing paved residential drives."""
from collections import Counter
import json
from pathlib import Path

import numpy as np
import rasterio
from scipy.ndimage import map_coordinates
import shapely as sh

from check_windows import height, load
from national_grid import registration
import stock


def drives(homes):
    fronts = {}
    for f in Path('areas').glob('*.json'):
        for k, v in json.loads(f.read_text()).items():
            words = ' '.join(v.get('shapes', [])).split()
            fronts[k] = 'porch' if any('porch' in w for w in words) else 'garage' if {'leanto', 'garage'} & set(words) else None
    for key, home in sorted(homes.items(), key=lambda pair:int(pair[0])):
        a,b = np.array([home['a'],home['b']])
        u = (b-a)/np.linalg.norm(b-a)
        n = u[::-1]*[-1,1]
        limits = [0,*home['splits'],np.linalg.norm(b-a)]
        for j,run in enumerate(home['runs']):
            if not home['drives'][j]:
                continue
            lo,hi = limits[j:j+2]
            # area_doors.py may have moved the door to the other side.
            shift = home['doors'][j] if 'doors' in home else home.get('door',(-1)**(int(key)+j)*min((hi-lo)*.263,2.4))
            door = a+u*(.5*(lo+hi)+shift)
            # A projecting porch leaves no step to walk round, and a garage in
            # front of the wall closes the way round on its side.
            yield int(key),j,run,door,n,u,() if fronts.get(key) == 'porch' else tuple(s for s in (-1,1) if s*shift>.3) if fronts.get(key) else (-1,1)


def fit():
    town, streets, survey = map(load,['town','streets','survey'])
    reg = registration()
    terrain = np.array(survey['elevation']).reshape(-1,311)/100
    with rasterio.open('build/ground.tif') as dtm, rasterio.open('build/surface.tif') as dsm:
        assert dsm.transform == dtm.transform
        surface = dsm.read(1)-dtm.read(1)
        inv = ~dtm.transform
        old = stock.outdated_cells(surface.shape,dtm.transform)
        surface[old] = 0

    with rasterio.open('build/first.tif') as first, rasterio.open('build/ground.tif') as dtm:
        assert first.transform == dtm.transform
        canopy = first.read(1)-dtm.read(1)
        transform = dtm.transform
        canopy[old] = 0

    def support(p,n,u):
        # Require individual cells in the body envelope, not merely an
        # interpolated profile through a hedge or a high tree return.
        x,y = inv*reg.transform(*(p/[69060,-111260]+town['origin']))
        r,c = np.mgrid[int(y)-4:int(y)+5,int(x)-4:int(x)+5].reshape(2,-1)
        xy = transform*(c+.5,r+.5)
        points = (np.array(reg.transform(*xy,direction='INVERSE')).T-town['origin'])*[69060,-111260]
        mask = (abs((points-p)@n)<2.144) & (abs((points-p)@u)<.88)
        cells = surface[r[mask],c[mask]]
        tops = canopy[r[mask],c[mask]]
        if cells.max()>2.1 or tops.max()>2.45:
            return 0
        return np.count_nonzero((cells>.6)&(cells<2))

    def above(p):
        x,y = reg.transform(*(p/[69060,-111260]+town['origin']).T)
        c,r = inv*(x,y)
        return map_coordinates(surface,[r-.5,c-.5],order=1)

    blocked = [sh.Polygon(b['points']).buffer(.38) for b in town['buildings']+survey['buildings']]
    blocked += [sh.Point(t[:2]).buffer(1.75) for t in survey['trees']+load('woodland')]
    blocked += [sh.Point(t['x'],t['z']).buffer(t['radius']+.45) for t in load('gardens')]
    blocked += [sh.Point(t['p']).buffer(1.4) for t in load('lamps')+load('stops')]
    blocked += [sh.LineString(r['points']).buffer(r['width']/2+.25) for r in town['roads'] if r['width']<3.5]
    blocked += list(sh.polygons(np.array(streets['walk']+streets['road'])))
    # Garden paths that bend may cross the front of the next house.
    blocked += [sh.LineString(o['points']).buffer(.8) for o in load('door_paths') if not o.get('width')]
    avoid = sh.STRtree(blocked)
    boundary = sh.Polygon(town['boundary']).buffer(0)
    out,occupied = [],[]
    totals = Counter()
    for key,j,run,door,n,u,sides in drives(load('homes')):
        # Leave space for the entrance step, a person, the bumpers, and the kerb.
        best = None
        for distance in np.arange(3.8,run-2.42,.25):
            p = door+distance*n
            core = above(p+np.arange(-1.5,1.51,.5)[:,None]*n)
            if np.median(core)<.58 or max(core)<.94 or max(core)>2.0:
                continue
            flank = above(np.array([p+u*s+n*d for s in (-1.6,1.6) for d in (-1,0,1)]))
            ends = above(np.array([p+n*s for s in (-2.45,2.45)]))
            if np.median(flank)>.48 or np.mean(ends)>.68:
                continue
            totals['profiles']+=1
            env = sh.LineString([p-2.18*n,p+2.18*n]).buffer(1.125,cap_style='flat')
            if not boundary.covers(env) or avoid.query(env.buffer(.14),predicate='intersects').size:
                continue
            if any(env.distance(q)<.95 for q in occupied):
                continue
            # Preserve a 94 cm corridor along one side, all the way from
            # the door to just beyond the car.
            routes = []
            for side in sides:
                line = sh.LineString([door+n*1.04,door+n*1.04+u*side*1.72,p+n*2.17+u*side*1.72])
                path = line.buffer(.47)
                if boundary.covers(path) and not avoid.query(path,predicate='intersects').size and all(path.disjoint(q) for q in occupied):
                    routes.append(side)
            if not routes:
                continue
            y = np.array([height(p+n*x+u*z,terrain) for x in (-1.31,1.31) for z in (-.768,.768)])
            if abs(y[0]-y[1]-y[2]+y[3])>.032 or np.ptp(y)>.122:
                continue
            hits = support(p,n,u)
            if hits<3:
                continue
            score = .15*hits+np.median(core)-np.median(flank)*.6-np.mean(ends)*.45
            if best is None or score>best[0]:
                best = (score,env,dict(home=key,bay=j,depth=round(float(distance),2),side=routes[0],
                                       outward=bool(np.mean(core[:2])>np.mean(core[-2:]))))
        if best:
            occupied.append(best[1])
            out.append(best[2])
    print(totals, len(out),'driveway vehicles')
    return out


if __name__ == '__main__':
    Path('drive_cars.json').write_text('[\n'+',\n'.join(json.dumps(r) for r in fit())+'\n]\n')
