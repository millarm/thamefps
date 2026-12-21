"""Rebuild Mays Field from OS OpenMap Local SP before running map.py."""
import json
import numpy as np
import mapbox_earcut as ear
import shapefile
import shapely as sh
from shapely.geometry.polygon import orient
from pyproj.enums import TransformDirection
from national_grid import registration

town=json.load(open('town.json'))
lon,lat=town['origin']
tx=registration()
x,y=tx.transform(lon,lat)
def features(layer):
    path='build/os.zip/OS OpenMap Local (ESRI Shape File) SP/data/SP_'+layer+'.shp'
    with shapefile.Reader(path) as src:
        for f in src.iterShapeRecords(bbox=(x+80,y-430,x+270,y-300)):
            a,b=tx.transform(*np.array(f.shape.points).T,direction=TransformDirection.INVERSE)
            pts=np.column_stack(((a-lon)*69060,(lat-b)*111260)).round(2)
            yield f.record,np.split(pts,list(f.shape.parts)[1:])

axes={r['ID']:p.tolist() for r,[p] in features('Road') if r['DISTNAME']=='Mays Field'}
entry,east,west=[axes[k] for k in ('323AD292-B26A-4CF9-AAA9-FC7B41B498A8',
    '7AE52B80-F150-4A81-9000-A005DEBDD38D','566E0C8D-44DA-4BB7-9EC3-9F226448E823')]
assert len(axes)==3 and entry[-1]==east[0]==west[0]
elms=sh.union_all([sh.LineString(r['points']) for r in town['roads'] if r['name']=='Elms Road'])
from shapely.ops import nearest_points
join=nearest_points(elms,sh.Point(entry[0]))[0]
# Follow the OS nodes except where the generalised chords clip buildings.
routes=[[[round(join.x,2),round(join.y,2)]]+entry,
        [east[0],[190,397.8],*east[1:]], [*west[:2],[107.9,336.2],west[-1]]]
roads=[dict(name='Mays Field',width=4.2,points=p,osRoad=k) for p,k in zip(routes,
       [next(k for k in axes if axes[k]==a) for a in (entry,east,west)])]
network=sh.MultiLineString(routes)
assert sh.Polygon(town['boundary']).covers(network.buffer(2.1))
for r in roads:
    diff=sh.LineString(r['points']).hausdorff_distance(sh.LineString(axes[r['osRoad']]))
    print('Axis length, max offset',round(sh.LineString(r['points']).length,2),round(diff,2))
    assert diff<4

# Cut through the private courtyards so that the street garages and taller
# park ranges have separate solid outlines, leaving the open voids intact.
ids=['69393E3B-6923-4BAA-9E02-56C0E5BE9286','980ADDDD-9CC7-4944-BC69-47DA19E02E6A',
     '29051DEF-7554-4AB0-A8DB-269DE1BE88DF']
plans={r['ID']:sh.Polygon(a[0],a[1:]) for r,a in features('Building') if r['ID'] in ids}
cut=sh.Point(178.5,326.5).buffer(56.7,quad_segs=12)
blocks=[]
for key in ids:
    poly=plans[key]
    print(key,'clearance',round(poly.distance(network),2))
    assert poly.is_valid and poly.distance(network)>2.1
    parts=[]
    for shape,height in [(poly.intersection(cut),9.65),(poly.difference(cut),3.24)]:
        for piece in sh.get_parts(shape):
            assert not piece.interiors and piece.area>1
            pts=np.array(orient(piece,sign=-1).exterior.coords[:-1]).round(4)
            faces=ear.triangulate_float64(pts,np.array([len(pts)],dtype=np.uint32))
            assert abs(sum(sh.Polygon(pts[f]).area for f in faces.reshape(-1,3))-piece.area)<.01
            parts.append(sh.Polygon(pts))
            blocks.append(dict(id=9200000100+len(blocks),name='The Crescent',osBuilding=key,
                               height=height,points=pts.tolist(),faces=faces.tolist()))
    assert sh.union_all(parts).symmetric_difference(poly).area<.01
with open('crescent.json','w') as f:
    json.dump(dict(roads=roads,blocks=blocks,attribution='Contains OS data © Crown copyright and database right 2026'),f,indent=2)
