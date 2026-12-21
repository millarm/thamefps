"""Compare the bundled street axes to independent OS OpenMap Local features."""
import json
import numpy as np
import shapefile
from pyproj import Transformer
import shapely as sh

town=json.load(open('town.json'))
lon,lat=town['origin']
to_grid=Transformer.from_crs(4326,27700,always_xy=True)
from_grid=Transformer.from_crs(27700,4326,always_xy=True)
def local(x,y):
    a,b=from_grid.transform(x,y)
    return (a-lon)*69060,(lat-b)*111260
def features(layer):
    x,y=to_grid.transform(lon,lat)
    with shapefile.Reader('build/os.zip/OS OpenMap Local (ESRI Shape File) SP/data/SP_'+layer+'.shp') as src:
        for record in src.iterShapeRecords(bbox=(x-1650,y-1200,x+1650,y+1200)):
            yield record.record,[local(*p) for p in record.shape.points]
boundary=sh.Polygon(town['boundary']).buffer(0)
for record,pts in features('Roundabout'):
    if boundary.distance(sh.Point(pts[0]))<35:
        print(record['CLASSIFICA'],np.round(pts[0],2))
def normal(name):
    return ''.join(c for c in name.lower() if c.isalnum())
axes={}
all_lines=[]
for record,pts in features('Road'):
    if len(pts)<2:continue
    all_lines.append(sh.LineString(pts))
    if not record['DISTNAME']:continue
    axes.setdefault(normal(record['DISTNAME']),[]).append(sh.LineString(pts))
index=sh.STRtree(all_lines)
distances=[]; nearest=[]; outliers=[]; gaps=[]
streets=json.load(open('streets.json'))
road_index=sh.STRtree(sh.polygons(np.asarray(streets['road'])))
walk_index=sh.STRtree(sh.polygons(np.asarray(streets['walk'])))
# Check continuity from the exposed face of the churchyard wall into the
# existing pavement. Test the exported triangles after rounding and clipping.
start,end=np.array(town['churchyard'])[[-1,0]]
along=(end-start)/np.linalg.norm(end-start)
outside=along[::-1]*[-1,1]
stations=np.arange(.05,np.linalg.norm(end-start),.1)
section=start+stations[:,None]*along
for offset in (.19,.35,.85,1.3,1.75,2.25):
    samples=sh.points(section+offset*outside)
    assert sh.distance(samples,walk_index.geometries.take(walk_index.nearest(samples))).max()<.001
    assert sh.distance(samples,road_index.geometries.take(road_index.nearest(samples))).min()>.3
print(len(stations),'Church Road pavement sections from wall to existing footway')
count=0; misses=[]; conflicts=[]
names=set()
unknown=set()
for road in town['roads']:
    if road['width']<3.5:continue
    name=normal(road['name'])
    line=sh.LineString(road['points'])
    samples=sh.line_interpolate_point(line,np.arange(2.5,line.length,5.0))
    samples=samples[sh.contains(boundary,samples)]
    if not len(samples):continue
    count+=len(samples)
    misses.extend(samples[sh.distance(samples,road_index.geometries.take(road_index.nearest(samples)))>.002])
    conflicts.extend(samples[sh.distance(samples,walk_index.geometries.take(walk_index.nearest(samples)))<.001])
    if not name or road['width']<5:continue
    closest=sh.distance(samples,index.geometries.take(index.nearest(samples)))
    nearest.extend(closest)
    gaps.append((closest.max(),road["name"],samples[closest.argmax()].wkt))
    if name not in axes:
        unknown.add(name)
        continue
    names.add(name)
    d=sh.distance(samples,sh.MultiLineString(axes[name]))
    outliers.append((d.max(),road['name'],closest[d.argmax()]))
    distances.extend(d)
print(count,'motor samples,',len(misses),'missing asphalt,',len(conflicts),'on raised walks')
if misses:print(list(zip(misses,sh.distance(misses,road_index.geometries.take(road_index.nearest(misses))))))
assert count>8500 and not misses and not conflicts
for d,name,near in sorted(outliers,reverse=True)[:5]:
    print(name,'same name / nearest axis (m)',round(d,2),round(near,2))
print('Largest nearest-axis discrepancies:',sorted(gaps,reverse=True)[:3])
print('Nearest axis',len(nearest),'samples',np.round(np.percentile(nearest,[50,90,95,100]),2))
print(len(names),'matched street names,',len(unknown),'unmatched,',len(distances),'inside samples')
print('Median, p90, p95, max separation in metres',np.round(np.percentile(distances,[50,90,95,100]),2))

# Compare the actual simulation routes exported by --test --render. The
# Business Park road lacks a matching OS street name in this release.
from pathlib import Path
if Path('build/courses.json').is_file():
    courses=json.load(open('build/courses.json'))
    for name,street in [('Chinnor Road','Chinnor Road'),('Museum Run','High Street'),
                        ('Lea Park','Cromwell Avenue'),('Business Park','Bertie Road')]:
        line=sh.LineString(courses[name])
        points=sh.line_interpolate_point(line,np.arange(0,line.length,1))
        assert boundary.covers(line)
        road_distance=sh.distance(points,road_index.geometries.take(road_index.nearest(points)))
        assert np.max(road_distance)<.002, name
        key=normal(street)
        mapped=sh.MultiLineString([r['points'] for r in town['roads'] if normal(r['name'])==key])
        osm=sh.distance(points,mapped)
        assert np.max(osm)<2, name
        if key in axes:
            ref=sh.MultiLineString(axes[key])
            match='same name'
        else:
            ref=index.geometries.take(index.nearest(points))
            match='nearest'
        os_distance=sh.distance(points,ref)
        print(name,len(points),'road samples, max OSM offset',round(float(osm.max()),2),
              'OS',match,'median / max (m)',np.round(np.percentile(os_distance,[50,100]),2))
