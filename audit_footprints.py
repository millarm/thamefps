"""Rank potential omissions using OS footprints and EA surface heights.

Run after the native tests. Coordinates are local east/south metres.
An OS outline may merge several structures, rear wings and open yards.
These are review candidates, not an instruction to extrude the polygons.
"""
import csv
import json
from pathlib import Path
import numpy as np
import rasterio
import shapefile
import shapely as sh
from national_grid import registration


def audit():
    town=json.loads(Path('town.json').read_text())
    survey=json.loads(Path('survey.json').read_text())
    crescent=json.loads(Path('crescent.json').read_text())
    plans=json.loads(Path('build/park-street.json').read_text())
    blocks=town['buildings']+survey['buildings']+crescent['blocks']+[crescent['pavilion']]
    footprints=[sh.Polygon(b['points']).buffer(0) for b in blocks if b['id'] not in (9000001274,164246168,9000000836,9000001127,9000000067,9000000470,9000000475,9000001133,9000001207,9000001036,9000001037,9000001039)]
    footprints.extend(sh.Polygon(p) for p in json.loads(Path('build/windmill.json').read_text()))
    footprints.extend(sh.Polygon(p) for p in json.loads(Path('build/college.json').read_text()))
    footprints.append(sh.Polygon(json.loads(Path('build/oxford.json').read_text())))
    footprints.extend(sh.Polygon(p) for p in json.loads(Path('build/summersbee.json').read_text()))
    footprints.extend(sh.Polygon(p) for p in json.loads(Path('build/lodges.json').read_text()))
    footprints.extend(sh.Polygon(p) for p in json.loads(Path('build/seymour.json').read_text()))
    footprints.extend(sh.Polygon(p) for p in json.loads(Path('build/east-street.json').read_text()))
    footprints.extend(sh.Polygon(p) for p in json.loads(Path('build/keys.json').read_text()))
    footprints.extend(sh.Polygon(p) for p in json.loads(Path('build/park-court-plans.json').read_text()))
    footprints.extend(sh.Polygon(p) for p in json.loads(Path('build/westgate-plans.json').read_text()))
    footprints.extend(sh.Polygon(p) for p in json.loads(Path('build/lea-plans.json').read_text()))
    footprints.append(sh.Polygon(json.loads(Path('build/swan-east-plan.json').read_text())))
    footprints.extend(sh.Polygon(p) for p in json.loads(Path('build/swan-lane-plans.json').read_text()))
    footprints.extend(sh.Polygon(p) for p in json.loads(Path('build/sharman-plans.json').read_text()))
    footprints.extend(sh.Polygon(p) for p in json.loads(Path('build/mercian-plans.json').read_text()))
    footprints.extend(sh.Polygon(p) for p in json.loads(Path('build/burgage-plans.json').read_text()))
    footprints.extend(sh.Polygon(p) for p in json.loads(Path('build/moats-plans.json').read_text()))
    footprints.extend(sh.Polygon(p) for p in json.loads(Path('build/michaelis-plans.json').read_text()))
    footprints.extend(sh.Polygon(p) for p in json.loads(Path('build/grain-plans.json').read_text()))
    footprints.extend(sh.Polygon(p) for p in json.loads(Path('build/wellington-plans.json').read_text()))
    footprints.extend(sh.Polygon(p) for p in json.loads(Path('build/corbetts-plans.json').read_text()))
    lon,lat=town['origin']
    tx=registration()
    east,north=tx.transform(lon,lat)
    bounds=(east-1650,north-1200,east+1650,north+1200)
    boundary=sh.Polygon(town['boundary'])
    roads=[r for r in town['roads'] if r['name'] and r['width']>=3.5]
    names=sh.STRtree([sh.LineString(r['points']) for r in roads])
    layer='build/os.zip/OS OpenMap Local (ESRI Shape File) SP/data/SP_Building.shp'
    outlines=[]
    with shapefile.Reader(layer) as source:
        for record in source.iterShapeRecords(bbox=bounds):
            key=record.record['ID']
            a,b=tx.transform(*np.array(record.shape.points).T,direction='INVERSE')
            coords=np.column_stack(((a-lon)*69060,(lat-b)*111260))
            parts=np.split(coords,list(record.shape.parts)[1:])
            if key=='23CA3869-82D4-4134-9963-B07EE300FE8D':
                u=coords[1]-coords[0]
                u/=np.linalg.norm(u)
                n=u[::-1]*[-1,1]
                for r in plans:
                    footprints.append(sh.Polygon([coords[0]+u*r[x]+n*r[y]
                        for x,y in [('lo','front'),('hi','front'),('hi','back'),('lo','back')]]))
            shape=sh.Polygon(parts[0],parts[1:]).buffer(0)
            if shape.area>=20 and boundary.covers(shape):
                outlines.append((key,shape))
    trees=sh.STRtree(footprints)
    with rasterio.open('build/ground.tif') as dtm,rasterio.open('build/surface.tif') as dsm:
        assert dtm.transform==dsm.transform and dtm.crs.to_epsg()==27700
        heights=dsm.read(1)-dtm.read(1)
        transform=~dtm.transform
    results=[]
    for key,shape in outlines:
        # Allow 1.5 m for registration error and differences at the eaves.
        near=trees.geometries.take(trees.query(shape.buffer(1.5)))
        gap=shape.difference(sh.union_all(near).buffer(1.5))
        for piece in sh.get_parts(gap):
            if piece.area<50:continue
            l,t,r,b=piece.bounds
            x,y=np.mgrid[l:r:1,t:b:1]
            keep=sh.contains_xy(piece,x,y)
            gx,gy=tx.transform(lon+x[keep]/69060,lat-y[keep]/111260)
            col,row=transform*(gx,gy)
            z=heights[row.astype(int),col.astype(int)]
            if not len(z):continue
            p=piece.centroid
            j=names.nearest(p)
            results.append([round(piece.area,1),round(piece.area/shape.area,3),
                            *np.percentile(z,[15,50,90]).round(2),
                            round(p.x,1),round(p.y,1),roads[j]['name'],
                            round(p.distance(names.geometries[j]),1),key])
    results.sort(reverse=True)
    with open('build/footprint-review.csv','w',newline='') as stream:
        writer=csv.writer(stream)
        writer.writerow(['gap_m2','fraction','p15_m','median_m','p90_m','east_m','south_m',
                         'nearest_named_road','distance_to_axis_m','os_id'])
        writer.writerows(results)
    print(len(outlines),'OS outlines,',len(footprints),'model outlines,',len(results),'review areas')
    # A consistently high surface helps separate possible buildings
    # from open yards. Tree crowns can still meet this criterion.
    candidates=[v for v in results if v[1]>.8 and v[2]>=2.2]
    print(len(candidates),'mostly missing outlines with a 15th percentile height of at least 2.2 m')
    for item in candidates[:10]:
        print(item[7],item[0],'m² at',item[5:7],'median height',item[3])


if __name__=='__main__':
    audit()
