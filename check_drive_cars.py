"""Measure probe alignment, access, wheel support and the rendered driveway cars."""
import argparse
import numpy as np
import shapely as sh
from check_windows import height, load, read
from drive_cars import fit


def check(renders):
    sites = load('drive_cars')
    assert sites == fit()
    home = load('homes')
    probes = np.array(load('Vehicles'))
    assert probes.shape[1] == 3 and len(probes) > 160+len(sites)+8
    survey = load('survey')
    ground = np.array(survey['elevation']).reshape(-1,311)/100
    ground -= ground[110,155]
    streets = load('streets')
    public = sh.STRtree(sh.polygons(np.array(streets['road']+streets['walk'])))
    walks, bodies, gaps, feet, residuals = [], [], [], [], []
    plates = 0
    trees = sh.MultiPoint([q[:2] for q in load('survey')['trees']+load('town')['trees']]+
                         [(q['x'],q['z']) for q in load('gardens') if q['height'] > .8])
    for i, site in enumerate(sites,160):
        plan = home[str(site['home'])]
        j = site['bay']
        assert plan['drives'][j]
        wall = sh.LineString([plan['a'],plan['b']])
        limits = [0,*plan['splits'],wall.length]
        a,b = limits[j:j+2]
        side = 1 if (site['home']+j)%2==0 else -1
        shift = plan['doors'][j] if 'doors' in plan else plan.get('door',side*min(.263*(b-a),2.4))
        point = wall.interpolate((a+b)/2+shift)
        door = np.array(point.coords[0])
        u = np.subtract(plan['b'],plan['a'])/wall.length
        n = u[::-1]*[-1,1]
        run = plan['runs'][j]
        paving = sh.LineString([door+.018*n,door+run*n]).buffer(1.245,cap_style='flat')
        p = probes[i,[0,2]]
        assert np.linalg.norm(p-door-n*site['depth'])<.001
        body = sh.LineString([p-2.144*n,p+2.144*n]).buffer(1.101,cap_style='flat')
        assert paving.covers(body)
        bodies.append(body)
        gaps.append(body.distance(wall))
        nearby = public.query(body.buffer(3),predicate='intersects')
        if len(nearby):
            feet.append(min(sh.distance(body,public.geometries[nearby])))
        offset = site['side']*1.72*u
        walks.append(sh.LineString([door+1.04*n,door+1.04*n+offset,p+2.17*n+offset]).buffer(.47))
        y = np.array([[height(p+x*n+z*u,ground)+.053 for x in [-1.31,1.31]] for z in [-.768,.768]])
        assert abs(probes[i,1]-(y.mean()-.007+1.24))<1e-5
        plane = y.mean(axis=0)+y.mean(axis=1,keepdims=True)-y.mean()
        residuals.append(abs(y-plane).max())
        # A surveyed garden hedge can stand between the camera and the plate.
        eye = p+n*(run-site['depth']+1.75)+u*(site['side']*3.42)
        view = sh.LineString([eye, p+2.143*n])
        hidden = any(view.distance(sh.LineString([h['a'],h['b']]))<.6 for h in load('frontages')['boundaries'] if h['height']>.9)
        # So can a car parked at the kerb.
        others = np.delete(probes[:,[0,2]], i, axis=0)
        parked = min(view.distance(sh.Point(q)) for q in others) < 1.6
        # Or a surveyed tree or garden shrub.
        planted = view.distance(trees) < .9
        if renders and (hidden or parked or planted):
            print(i, 'plate behind', 'a garden hedge,' if hidden else 'a parked car,' if parked else 'a tree or shrub,', 'not checked')
        if renders and not hidden and not parked and not planted:
            plates += 1
            image = read(f'build/drive-car-{i}.png')
            assert image.shape==(3,768,1024)
            r,g,b = image
            assert not ((r>248)&(g<5)&(b>248)).any()
            # Project the bumper facing the road. Both directions share
            # this centre, but only rear plates should have amber ink.
            eye = p+n*(run-site['depth']+1.75)+u*(site['side']*3.42)
            direction = (p-eye)/np.linalg.norm(p-eye)
            eye_y = height(eye,ground)+1.67
            pitch = np.arctan2(probes[i,1]+.07-eye_y,np.linalg.norm(p-eye))
            slope = (y[:,1].mean()-y[:,0].mean())/2.62
            delta = p+2.143*n-eye
            vertical = probes[i,1]-1.24+.43+2.143*slope-eye_y
            scale = (384/np.tan(np.deg2rad(24.5)))/(delta@direction*np.cos(pitch)+vertical*np.sin(pitch))
            cx = round(512+scale*(delta@(direction[::-1]*[-1,1])))
            cy = round(384-scale*(vertical*np.cos(pitch)-delta@direction*np.sin(pitch)))
            w,h = round(scale*.19),round(scale*.045)
            red,green,blue = image[:,cy-h:cy+h+1,cx-w:cx+w+1]
            amber = (red>1.5*blue)&(green>1.2*blue)&(red>65)
            contrast = np.ptp(np.percentile(green,[5,95]))
            assert contrast>35, (i,contrast)
            assert (amber.mean()<.1 if site['outward'] else amber.mean()>.7), i
            print(i, 'plate',cx,cy,'amber',round(amber.mean(),3),'contrast',contrast)
    assert not renders or plates >= .75*len(sites)
    assert all(w.disjoint(b) for b in bodies for w in walks)
    assert min(gaps)>1.65 and min(feet)>.13 and max(residuals)<.009
    print('Minimum wall and public surface gaps (m)', min(gaps),min(feet))
    print('Maximum tyre plane error (mm)',max(residuals)*1000)


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--renders',action='store_true')
    check(parser.parse_args().renders)
