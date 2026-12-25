"""Audit packaged garage entrances, clipped paving and live render samples."""
import json
from pathlib import Path

import numpy as np
import shapely as sh
from check_windows import read


def load(name):
    return json.loads(Path(name+'.json').read_text())


def geometry():
    town, survey, streets = load('town'), load('survey'), load('streets')
    garages = load('garages')
    buildings = {str(b['id']):sh.Polygon(b['points']).buffer(0)
                 for b in town['buildings']+survey['buildings']}
    boundary = sh.Polygon(town['boundary']).buffer(0)
    obstacles = list(buildings.values()) + list(sh.polygons(streets['road']+streets['walk']))
    tree = sh.STRtree(obstacles)
    triangles = []
    assert len(garages)==28 and sum(v["bays"] for v in garages.values())==89
    for key, row in garages.items():
        a,b = np.array(row['a']), np.array(row['b'])
        line = sh.LineString([a,b])
        assert buildings[key].boundary.covers(line)
        u = (b-a)/line.length
        n = np.array([-u[1],u[0]])
        for i in range(row['bays']):
            p = a+(b-a)*((i+.5)/row['bays'])
            assert buildings[key].contains(sh.Point(p-.04*n))
            front = sh.LineString([p+.05*n,p+.85*n])
            assert boundary.contains(front)
            assert all(j>=len(buildings) for j in tree.query(front,predicate='intersects'))
        triangles.extend(sh.Polygon(t) for t in row['apron'])
    paving = sh.union_all(triangles)
    assert boundary.contains(paving)
    assert 967 < paving.area < 970 and abs(sum(t.area for t in triangles)-paving.area)<.001
    for j in tree.query(paving,predicate='intersects'):
        assert paving.intersection(obstacles[j]).area < .0005
    for point in town['trees']+survey['trees']:
        assert paving.distance(sh.Point(point[:2]))>.41
    print('Garage approaches clear, paved area',round(paving.area,2))


def views(control=None):
    from check_windows import height
    garages = load('garages')
    elevation = np.asarray(load('survey')['elevation']).reshape(-1,311)/100
    cameras = [
        ('ireton',(261.45,-460.67),(278.2,-448.1),-.058,63,734238650,734238651),
        ('ireton-back',(281.16,-446.82),(262.85,-459.15),-.048,60,734238650,734238651),
        ('ireton-door',(271.58,-453.21),(275.41,-455.39),-.094,48,734238650),
        ('maple-garage',(-784.05,393.66),(-786,382.9),.045,38,665449867),
        ('brook-lane',(-302.77,-159.91),(-297.82,-164.6),.128,57,154070250)
    ]
    walk = sh.STRtree(sh.polygons(load("streets")["walk"]))
    for (name,eye,target,pitch,fov,*keys),expected in zip(cameras,[15,15,3,2,3]):
        frame = read(Path('build')/(name+'.png'))
        assert frame.shape == (3,800,1200)
        plain = read(control/(name+".png")) if control else None
        eye = np.array(eye)
        forward = np.array(target)-eye
        forward /= np.linalg.norm(forward)
        right = np.array([-forward[1],forward[0]])
        focal = 400/np.tan(np.deg2rad(fov/2))
        def pixel(p,h):
            along = (p-eye)@forward
            depth = along*np.cos(pitch)+h*np.sin(pitch)
            if depth<=0:
                return -100,-100
            x = 600+focal*((p-eye)@right)/depth
            y = 400-focal*(h*np.cos(pitch)-along*np.sin(pitch))/depth
            return round(x),round(y)
        eye_height = 1.67+(.148 if len(walk.query(sh.Point(eye),predicate="within")) else .05)
        seen = 0
        for key in keys:
            g = garages[str(key)]
            a,b = np.array(g['a']),np.array(g['b'])
            u = (b-a)/np.linalg.norm(b-a)
            n = np.array([-u[1],u[0]])
            for j in range(g['bays']):
                centre = a+(j+.5)*(b-a)/g['bays']
                up = height(centre,elevation)-height(eye,elevation)+.055+.9175-eye_height
                x,y = pixel(centre+n*.19,up)
                if 8<x<1192 and 8<y<792:
                    value = frame[:,y-3:y+4,x-3:x+4].mean(0).min()
                    tx,ty = pixel(centre+n*.056,up+.23)
                    above = frame[:,ty-2:ty+3,tx-2:tx+3].mean()
                    # A moving shadow edge can expose a handle to sunlight.
                    # Require both relative and absolute local contrast.
                    if plain is not None:
                        # With hardware omitted, the shutter must become
                        # brighter inside the projected handle footprint.
                        patch = np.s_[:,y-3:y+4,x-3:x+4]
                        contrast = (plain[patch]-frame[patch]).mean(0).max()
                        assert contrast>15, (name,key,j,contrast)
                    if value < 0.75*above and above-value > 15:
                        seen += 1
        print(name, 'visible handles', seen)
        assert seen==expected
        if name in ('ireton','ireton-back'):
            r,g,b = frame[:,590:780,130:1070]
            assert ((g-r>7)&(g-b>15)).mean()<.005


if __name__=='__main__':
    import argparse
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--without-handles',type=Path,
                        help='Directory of matching captures rendered without lock hardware')
    geometry()
    views(control=parser.parse_args().without_handles)
