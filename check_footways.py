"""Cross-check the exported walking strips, shared nodes and obstacle clearance."""
import json
import sys
from pathlib import Path
import xml.etree.ElementTree as ET

import numpy as np
import shapely as sh


def load(name):
    return json.loads(Path(name+'.json').read_text())


town=load('town')
origin=np.array(town['origin'])
root=ET.parse('thame.osm')
nodes={n.get('id'):(float(n.get('lon')),float(n.get('lat'))) for n in root.findall('node')}
ways={int(w.get('id')):w for w in root.findall('way')}
blocks=sh.STRtree([sh.Polygon(b['points']).buffer(0)
                   for b in town['buildings']+load('survey')['buildings']])
boundary=sh.Polygon(town['boundary']).buffer(0)
paths=load('streets')['paths']
layers=[]
for key in ('bed','edge','joint'):
    triangles=sh.polygons(np.asarray(paths[key]))
    layer=sh.union_all(triangles)
    assert abs(layer.area-sh.area(triangles).sum())<.01
    layers.append(layer)
    i,j=blocks.query(triangles,predicate='intersects')
    overlap=sh.area(sh.intersection(triangles[i],blocks.geometries[j])).sum()
    assert overlap<.001,(key,overlap)
surface=sh.union_all(layers)
rounding=abs(sum(layer.area for layer in layers)-surface.area)
assert rounding<.001,rounding
paved={r['pavedPath']:r for r in town['roads'] if 'pavedPath' in r}
assert len(paved)==193
adjusted={k for k,r in paved.items() if 'fittedFootway' in r}
assert adjusted=={40412764,40471638,40745249,40745250,40745252,98029311,98030900,
                  98145562,98157797,106381599,106381600,1062618086,1120133309,
                  22909226,128619593}
length=0
total=0
missing=0
continuous=surface.buffer(.001)
junctions={}
comparisons={}
for k,r in paved.items():
    way=ways[k]
    assert way.find("tag[@k='highway']").get('v')=='footway'
    refs=[n.get('ref') for n in way.findall('nd')]
    source=np.round((np.array([nodes[n] for n in refs])-origin)*[69060,-111260],2)
    line=sh.LineString(r['points'])
    inside=line.intersection(boundary)
    total+=inside.length
    missing+=inside.difference(continuous).length
    for j in [0,-1]:
        assert junctions.setdefault(refs[j],r['points'][j])==r['points'][j]
    if k==159821808:
        # Moved around the Stock Road houses, which are newer than the map.
        bend=sh.LineString(r['points'][1:8])
        assert r['points'][:2]==source[:2].tolist() and r['points'][7:]==source[3:].tolist()
        gap=bend.buffer(.75).difference(layers[0]).area
        clearance=bend.distance(blocks.geometries[blocks.nearest(bend)])
        print(k,'moved, min wall gap / missing area',round(clearance,3),round(gap,3))
        assert clearance>2 and gap<.005
        continue
    if k not in adjusted:
        if k not in (99843701,40413708):
            assert source.tolist()==r['points'],k
        continue
    assert line.is_simple and boundary.contains(line.buffer(.9))
    for j in [0,-1]:
        if source[j].tolist()!=r['points'][j]:
            assert k in (106381599,106381600) and source[j].tolist()==[-255.28,-378.95]
    original=sh.LineString(source)
    comparisons[k]=(original,line)
    shift=sh.hausdorff_distance(line,original,densify=.01)
    clearance=line.distance(blocks.geometries[blocks.nearest(line)])
    # Keep the whole walking lane on asphalt, including the outer tracks
    # tested by the game. Allow for the narrower finish near the edging.
    gap=line.buffer(.75).difference(layers[0]).area
    print(k,'length / max shift / min wall gap / missing area',np.round([line.length,shift,clearance,gap],3))
    assert shift<2.2 and clearance>.95 and gap<.005
    length+=line.length
assert missing<.001 and 13947<total<13948
print('In boundary',total,'missing',missing,'overlap',rounding)
print(len(paved),'ways,',round(surface.area),'m² of joined paving,',round(length,1),'m of adjusted routes')

if '--survey' in sys.argv:
    import rasterio
    from pyproj import Transformer
    project=Transformer.from_crs(4326,27700,always_xy=True)
    with rasterio.open('build/ground.tif') as dtm, rasterio.open('build/surface.tif') as dsm:
        assert dtm.transform==dsm.transform and dtm.crs.to_epsg()==27700
        height=dsm.read(1)-dtm.read(1)

        def profile(line):
            # The surface includes vegetation. These are high returns along
            # each trace, not a classification of walls or a clearance test.
            xy=sh.get_coordinates(sh.line_interpolate_point(line,np.arange(0,line.length,.2)))
            x,y=project.transform(*(origin+xy/[69060,-111260]).T)
            col,row=(~dtm.transform)*(x,y)
            z=height[np.floor(row).astype(int),np.floor(col).astype(int)]
            return round(np.count_nonzero(z>3)*.2,1),round(float(z.max()),2)

        for k,(source,fitted) in comparisons.items():
            previous,now=profile(source),profile(fitted)
            print(k,'metres above 3 m and maximum return, original and fitted',previous,now)
            if k==40745252:
                assert previous[0]>=8 and now[1]<1.5

if '--renders' in sys.argv:
    from PIL import Image
    for key in [40745252,98030900,98145562,40471638,98157797,1120133309]:
        image=np.array(Image.open(f'build/path-{key}.png').convert('L'),dtype=float)
        assert image.shape==(800,1200)
        # The Berkeley Road camera looks across the pavement at the join.
        bed=image[545:625,540:660] if key==1120133309 else image[630:700,540:660]
        assert 80<bed.mean()<160 and bed.std()>4,(key,bed.mean(),bed.std())
        if key!=1120133309:
            for strip in [image[630:700,310:492],image[630:700,708:890]]:
                contrast=np.median(strip.max(axis=1)-strip.min(axis=1))
                assert contrast>90,(key,contrast)
    print('Verified six path surfaces and ten edging strips')
