"""Audit the shipped asphalt triangles against buildings and OSM driveways."""
import json
import xml.etree.ElementTree as ET
import numpy as np
import shapely as sh

town=json.load(open('town.json'))
streets=json.load(open('streets.json'))
bound=sh.Polygon(town['boundary']).buffer(0)
buildings=town['buildings']+json.load(open('survey.json'))['buildings']
plans={b['id']:sh.Polygon(b['points']).buffer(0).intersection(bound) for b in buildings}
assert len(plans)==len(buildings)
root=ET.parse('thame.osm')
lon,lat=town['origin']
nodes={n.get('id'):(round((float(n.get('lon'))-lon)*69060,2),
                    round((lat-float(n.get('lat')))*111260,2)) for n in root.findall('node')}
seen=set()
openings=[]
for key,entry in streets['passages'].items():
    bid=int(key)
    full=plans[bid]
    solid=sh.union_all([sh.Polygon(p) for p in entry['solids']])
    drives=[]
    for run in entry['runs']:
        wid=run['way']
        way=root.find(f"way[@id='{wid}']")
        tags={t.get('k'):t.get('v') for t in way.findall('tag')}
        assert tags['service']=='driveway' and (tags.get('tunnel') in ('yes','building_passage') or tags.get('covered')=='yes')
        line=sh.LineString([nodes[n.get('ref')] for n in way.findall('nd')])
        assert line.equals_exact(sh.LineString([run['a'],run['b']]),0)
        assert full.covers(line) and 1.25<=run['half']<=1.5
        assert abs(line.distance(solid)-run['half'])<1e-6
        drives.append(line.buffer(run['half'],cap_style='square').intersection(full))
        seen.add(wid)
    assert solid.symmetric_difference(full.difference(sh.union_all(drives))).area<1e-6
    openings.extend(drives)
    plans[bid]=solid
assert seen=={1035876453,1035876461,1035876510,1038748874,1038773716,1236327645}
triangles=sh.polygons(np.array(streets['road']))
tree=sh.STRtree(list(plans.values()))
i,j=tree.query(triangles,predicate='intersects')
overlap=sh.area(sh.intersection(triangles[i],tree.geometries[j])).sum()
assert overlap<.01,overlap
asphalt=sh.STRtree(triangles)
for drive in openings:
    patches=triangles[asphalt.query(drive)]
    assert drive.difference(sh.union_all(patches)).area<.001
print(len(triangles),'triangles,',len(openings),'covered drives,',round(sum(p.area for p in openings),2),
      'm² open,',round(overlap,5),'m² inside solid buildings')

# These fixed Metal captures look down each drive, plus the reverse view
# from the High Street. The floor crop used to read 2/255 under Nationwide
# when the contact map painted the entire building as a solid occluder.
if __name__=='__main__':
    import sys
    if '--renders' in sys.argv:
        from PIL import Image
        for label in sorted(seen)+['high-street']:
            image=np.asarray(Image.open(f'build/drive-{label}.png').convert('L'))
            assert image.shape==(800,1200)
            floor=image[609:685,550:650]
            exit_view=image[390:510,540:660]
            assert np.percentile(floor,12)>16,(label,'crushed floor shadows')
            assert exit_view.std()>12 and exit_view.mean()>floor.mean()+12,(label,'obscured exit')
            print(label,'floor and exit luminance',round(floor.mean()),round(exit_view.mean()))
