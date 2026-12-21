"""Check the Wenman Road field, lamps, fence and additional housing."""
import numpy as np
import shapely as sh
from shapely.ops import transform

from fringe import buildings, inputs, read
from wenman import mapped


def outlines(roofs):
    return [sh.union_all([sh.Polygon(np.array(t)[:,[0,2]]) for t in roof]) for roof in roofs]


def rendered():
    from check_map import read as pixels
    from check_windows import height

    grid = np.array(read('survey')['elevation']).reshape(225,311)/100
    p = np.array([1088.,1098.8])
    axis = np.array([22.,81.2])
    axis /= np.linalg.norm(axis)
    right = axis[::-1]*[-1,1]
    focal = 288/np.tan(np.radians(25.5))
    pitch = -.06
    rgb = pixels('fringe-south')
    assert rgb.shape == (3,576,1024)
    seen = 0
    for q in np.array(read('wenman')['fence']):
        y = height(q,grid)+.7-height(p,grid)-1.67
        z = np.dot(q-p,axis)
        depth = z*np.cos(pitch)+y*np.sin(pitch)
        x,row = np.rint([512+focal*np.dot(q-p,right)/depth,
                         288-focal*(y*np.cos(pitch)-z*np.sin(pitch))/depth]).astype(int)
        if depth<1 or not 12<x<1012:
            continue
        # The central shrub masks two posts. Require three distinct
        # silhouettes against the field rather than counting shrub pixels.
        stripe = np.median(rgb[0,row-25:row+25,x-12:x+13],axis=0)
        if min(stripe[:3].mean(),stripe[-3:].mean())-stripe[5:15].min()>35:
            seen += 1
    assert seen>=3
    print(seen,'projected posts distinct against the field')


def check():
    town,en,local,_,_ = inputs()
    data = read('wenman')
    boundary = sh.Polygon(town['boundary'])
    area = transform(en,boundary)
    zone = area.buffer(360).difference(area.buffer(18))
    sh.prepare(zone)
    sources = [transform(local,p) for p in buildings(zone)]
    index = sh.STRtree(sources)
    points = np.loadtxt('build/thame-points.csv',delimiter=',')
    addresses = sh.STRtree(sh.points((points[:,::-1]-town['origin'])*[69060,-111260]))
    added = outlines(data['roofs'])
    assert len(added)==len(data['supported'])==39 and sum(data['supported'])==21
    old = sh.union_all(outlines(read('fringe')['roofs']))
    errors = []
    matches = set()
    for poly in added:
        i = index.nearest(poly)
        assert i not in matches and not boundary.intersects(poly)
        matches.add(i)
        assert len(addresses.query(sources[i],predicate='contains'))
        errors.append(sh.hausdorff_distance(poly,sources[i]))
        assert old.intersection(poly).area < .05
    print(len(matches),'unique additional OS outlines, worst plan error (m)',round(max(errors),3))
    assert max(errors)<.27
    all_houses = old.union(sh.union_all(added))
    for key in ('roads','paths'):
        paving = sh.union_all([sh.Polygon(t) for t in data[key]])
        assert not boundary.intersects(paving)
        assert all_houses.intersection(paving).area<.01
        print(key,round(paving.area,1),'m²')
    assert len(data['doors'])==63
    for x,z,u,v in data['doors']:
        assert sh.Point(x,z).distance(all_houses.boundary)<.01
        assert paving.distance(sh.Point(x-v*.4,z+u*.4))<.01
    farm,edge,road = mapped(town)
    crop = sh.union_all([sh.Polygon(t) for t in data['field']])
    wall = sh.LineString(data['fence'])
    assert crop.difference(farm).area<1 and farm.area-crop.area<600
    assert not crop.intersects(sh.union_all(added)) and not boundary.intersects(crop)
    assert wall.hausdorff_distance(edge)<.4 and wall.distance(road)>7.5
    assert np.allclose(np.linalg.norm(np.diff(data['fence'],axis=0),axis=1),3.15,atol=.1)
    lamps = np.array(data['lamps'])
    assert np.allclose(sh.distance(road,sh.points(lamps[:,:2])),4.78,atol=.03)
    assert np.allclose(np.linalg.norm(lamps[:,2:],axis=1),1,atol=.001)
    assert np.allclose(sh.distance(road,sh.points(lamps[:,:2]+lamps[:,2:])),3.78,atol=.03)
    print(round(crop.area),'m² cropped, fence',round(wall.length,2),'m,',len(lamps),'lamp columns')


if __name__ == '__main__':
    check()
    rendered()
