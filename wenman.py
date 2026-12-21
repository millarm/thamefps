"""Reconcile newer OS outlines south of Wenman Road with incomplete lidar."""
import json
from pathlib import Path
import xml.etree.ElementTree as ET

import mapbox_earcut as ear
import numpy as np
from pyproj import Transformer
import shapely as sh
from shapely.ops import transform, substring

from fringe import bounds, buildings, gable, inputs, silhouette


def mapped(town):
    osm = ET.parse('thame.osm')
    lon, lat = town['origin']
    nodes = {a.get('id'): ((float(a.get('lon'))-lon)*69060, (lat-float(a.get('lat')))*111260)
             for a in osm.findall('node')}

    def way(key):
        return [nodes[n.get('ref')] for n in osm.find(f"way[@id='{key}']").findall('nd')]

    plot = way(1291175017)
    road = sh.LineString(way(8118451))
    # Preserve the mapped field shape except where the generalised boundary
    # runs into the modelled pavement. Leave room for a grassy shoulder.
    field = sh.Polygon(plot).difference(road.buffer(7.7))
    gate = sh.LineString(plot[18:23])
    edge = sh.LineString(field.exterior.coords)
    a, b = [edge.project(sh.Point(q)) for q in (gate.coords[0], gate.coords[-1])]
    fence = substring(edge, a, b)
    if fence.length > 200:
        fence = sh.line_merge(sh.MultiLineString([substring(edge,0,min(a,b)),
                                                substring(edge,max(a,b),edge.length)]))
    if fence.coords[0][0] > fence.coords[-1][0]:
        fence = sh.reverse(fence)
    assert 143 < fence.length < 173
    return field, fence, road


def housing(town, en, local, ground, surface):
    area = transform(en, sh.Polygon(town['boundary']))
    zone = area.buffer(360).difference(area.buffer(18))
    sh.prepare(zone)
    coords = np.loadtxt('build/thame-points.csv', delimiter=',')
    points = sh.STRtree(sh.points(*Transformer.from_crs(4326,27700,always_xy=True).transform(*coords[:,::-1].T)))
    candidates = []
    ridge_samples = []
    for poly in buildings(zone):
        x,z = local(*poly.centroid.coords[0])
        if not (720<x<1050 and 1010<z<1290) or not len(points.query(poly,predicate='contains')):
            continue
        a,b,c,d = poly.bounds
        rows,cols = np.mgrid[int(bounds[3]-d):int(bounds[3]-b)+1,int(a-bounds[0]):int(c-bounds[0])+1]
        mask = sh.contains_xy(poly.buffer(-.55),cols+bounds[0]+.5,bounds[3]-rows-.5)
        floor = np.median(ground[rows,cols][mask])
        samples = surface[rows,cols][mask]-floor
        if silhouette(poly,local,ground,surface):
            top = np.percentile(samples,92)
            if 6 < top < 11:
                ridge_samples.append(top)
            continue
        # Some outlines span completed homes and plots still at ground level.
        high = samples[(samples>4.5)&(samples<11)]
        observed = np.percentile(high,90) if len(high)>=12 else 0
        candidates.append((transform(local,poly),floor,observed))
    typical = float(np.median(ridge_samples))
    assert 6 < typical < 10
    extra, measured = [], []
    for plan,floor,observed in candidates:
        supported = bool(6 < observed < 10.5)
        ridge = observed if supported else typical
        eave = min(5.65,ridge*.7)
        extra.append(gable(plan,floor+eave,floor+ridge))
        measured.append(supported)
    print(len(extra),'extra footprints,',sum(measured),'partial roof samples,',
          len(ridge_samples),'local reference roofs, median ridge',round(typical,2))
    return extra, measured


def triangles(poly):
    mesh = []
    for part in sh.get_parts(poly):
        if part.area < .1:
            continue
        rings = [np.array(r.coords)[:-1] for r in [part.exterior,*part.interiors]]
        points = np.vstack(rings)
        ids = ear.triangulate_float64(points,np.cumsum(list(map(len,rings))).astype('uint32')).reshape(-1,3)
        mesh.extend(points[ids[:,::-1]].round(3).tolist())
    return mesh


def estate(town, extra):
    """Model the lanes and paths visible between the exterior terraces."""
    from verges import read
    osm = ET.parse('thame.osm')
    lon,lat = town['origin']
    nodes = {a.get('id'): ((float(a.get('lon'))-lon)*69060,(lat-float(a.get('lat')))*111260)
             for a in osm.findall('node')}
    zone = sh.box(722,1010,1045,1280).difference(sh.Polygon(town['boundary']).buffer(6))
    roads, paths = [], []
    for way in osm.findall('way'):
        tag = way.find("tag[@k='highway']")
        if tag is None:
            continue
        width = {'cycleway':2.8,'footway':1.65,'service':3.3,'residential':5.4,'path':1.5}.get(tag.get('v'))
        if not width:
            continue
        line = sh.LineString([nodes[n.get('ref')] for n in way.findall('nd')])
        if zone.intersects(line):
            (roads if width>3 else paths).append(line.buffer(width/2,quad_segs=3))
    streets = sh.union_all(roads).intersection(zone)
    walk = sh.union_all(paths).intersection(zone).difference(streets)
    plans = []
    for roof in read('fringe')['roofs']+extra:
        if not 695<roof[0][0][0]<1070 or not 990<roof[0][0][2]<1310:
            continue
        plans.append(sh.union_all([sh.Polygon(np.array(t)[:,[0,2]]) for t in roof]))
    buildings = sh.union_all(plans)
    streets = streets.difference(buildings)
    walk = walk.difference(buildings)
    access = sh.union_all([streets,walk])
    drives = []
    doors = []
    for plan in plans:
        if not zone.contains(plan.centroid) or plan.area<45:
            continue
        ring = list(plan.exterior.coords)
        if sh.is_ccw(plan.exterior):
            ring.reverse()
        options = []
        for a,b in zip(ring,ring[1:]):
            length = np.linalg.norm(np.subtract(b,a))
            if length<4.2:
                continue
            u = np.subtract(b,a)/length
            n = np.array([-u[1],u[0]])
            mid = (np.array(a)+b)*.5
            ray = sh.LineString([mid,mid+n*30])
            hit = ray.intersection(access)
            if hit.is_empty:
                continue
            depth = hit.distance(sh.Point(mid))
            if depth<1.2:
                continue
            path = sh.LineString([mid+n*.04,mid+n*(depth+.15)]).buffer(.64,cap_style='flat')
            if path.intersection(buildings).area>.02 or not zone.contains(path):
                continue
            options.append((depth-0.42*min(14,length),mid,u,path))
        if options:
            _,mid,u,path = min(options,key=lambda o:o[0])
            drives.append(path)
            doors.append(np.round([*mid,*u],5).tolist())
    print(len(doors),'street-facing entrances')
    return triangles(streets),triangles(walk.union(sh.union_all(drives)).difference(streets)),doors


def generate():
    town,en,local,_,(ground,_,surface) = inputs()
    extra,measured = housing(town,en,local,ground,surface)
    field,fence,road = mapped(town)
    # The newer OS estate extends slightly into the older farmland polygon.
    for roof in extra:
        plan = sh.union_all([sh.Polygon(np.array(t)[:,[0,2]]) for t in roof])
        if plan.distance(field)<4:
            field = field.difference(plan.buffer(4,join_style='mitre'))
    line = sh.get_coordinates(sh.line_interpolate_point(fence,np.linspace(0,fence.length,1+round(fence.length/3.15))))
    print('Field',round(field.area),'m², fence',round(fence.length,2),'m,',len(line),'posts')
    lights = []
    for d,side in [(23,1),(57,-1),(91,1),(125,-1),(159,1),(193,-1),(227,1)]:
        u = np.array(road.interpolate(d+1).coords[0])-road.interpolate(d-1).coords[0]
        u /= np.linalg.norm(u)
        n = side*np.array([-u[1],u[0]])
        p = road.interpolate(d).coords[0]+n*4.78
        lights.append(np.round([*p,*-n],5).tolist())
    roads,paths,doors = estate(town,extra)
    data = dict(roads=roads,paths=paths,doors=doors,roofs=extra, supported=measured, field=triangles(field), fence=line.round(3).tolist(),
                lamps=lights, attribution=town['attribution'])
    Path('wenman.json').write_text(json.dumps(data,separators=(',',':'))+'\n')


if __name__ == '__main__':
    generate()
