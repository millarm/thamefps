"""Cross-check the exported course with the park survey and rendered menus."""
import json
import numpy as np
import shapely as sh
from check_windows import read

district=json.load(open('crescent.json'))
lines={r['parkWalk']:sh.LineString(r['points']) for r in district['paths']}
town=json.load(open('town.json'))
survey=json.load(open('survey.json'))
course=json.load(open('build/courses.json'))['Crescent Circuit']
points=np.asarray(course)
route=sh.LineString(course)
assert len(points)==14 and route.is_simple and abs(route.length-277)<.1
assert sh.Polygon(town['boundary']).contains(route)
for i,name in enumerate(['west']*5+['lawn','terrace','north',None,None]+['east']*4):
    if name:
        assert lines[name].distance(sh.Point(points[i]))<.001
assert points[0].tolist()==list(lines['west'].coords[0])
assert points[-1].tolist()==list(lines['east'].coords[0])
east=[lines['east'].project(sh.Point(p)) for p in points[10:]]
assert np.all(np.diff(east)<0)
buildings=town['buildings']+survey['buildings']+district['blocks']+[district['pavilion']]
walls=sh.union_all([sh.Polygon(b['points']).buffer(0) for b in buildings])
clearance=walls.distance(route)
trees=sh.multipoints(np.array(survey['trees'])[:,:2])
assert clearance>3.9 and trees.distance(route)>7
print('Route length, wall clearance, tree centre clearance',route.length,clearance,trees.distance(route))

# Bound the horizontal sweep during a complete oscillation, including
# sightlines from each previous anchor. Native tests trace actual 3D hits.
phase=np.deg2rad(np.arange(360))
for j,(a,b) in enumerate(zip(points,points[1:])):
    along=(b-a)/np.linalg.norm(b-a)
    across=along[::-1]*[-1,1]
    open_lawn=3<=j<=10
    depth,span=(1.1,2.68) if open_lawn else (.46,1.34)
    xy=b+np.outer(np.cos(phase)*depth,along)+np.outer(np.sin(phase)*span,across)
    sight=sh.MultiPoint(np.vstack((a,xy))).convex_hull
    assert sight.distance(walls)>2.7 and sight.distance(trees)>8,j
print('All thirteen flight envelopes clear mapped buildings and tree stems')

# The preview is north-up with a 10 m margin around the course.
extent=np.ptp(points,axis=0)
scale=min(196/(extent[0]+10),116/(extent[1]+10))
offset=points-(points.min(axis=0)+points.max(axis=0))/2
for name,width in [('course-7',1024),('circuit-compact',800)]:
    menu=read('build/'+name+'.png')
    assert menu.shape[2]==width
    # Keep the park legible behind the route at both window sizes.
    preview=menu[:,69:203,-256:-42].transpose(1,2,0)
    for layer,colour,minimum in [('grass',(48,87,77),8000),
                                 ('crowns',(30,67,58),2500),
                                 ('paths',(147,170,151),15)]:
        pixels=np.count_nonzero(np.max(abs(preview-colour),axis=-1)<10)
        assert pixels>=minimum,(name,layer,pixels)
    for i,(x,y) in enumerate(np.rint([width-149,136]+offset*scale).astype(int)):
        red,green,blue=menu[:,y-2:y+2,x-2:x+2].mean(axis=(1,2))
        if i==0:
            assert red>210 and red>blue+80
        else:
            assert green>175 and blue>red+45,(name,i,x,y,red,green,blue)
    print(name,'verified both entrances and all thirteen drone markers')
