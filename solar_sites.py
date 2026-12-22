"""Reconstruct missing roof runs within generalised OS OpenMap Local outlines.

Each row contains a local OSM solar anchor, bearing and four survey limits
along and across the ridge. The limits follow breaks in the one-metre EA
surface. Adjacent runs can share an OS feature and a reference anchor.
"""
import numpy as np
import rasterio
import shapefile
import shapely as sh

from national_grid import registration
import roofs

SECTIONS = """
-649.74 114.81 225 -3.4 3.2 -6 1.65
626.98 507.06 215 -3.6 8.3 -3.8 1.9
626.98 507.06 215 -9.6 -3.9 1.5 6.8
-58.6 526.41 210 -4.4 2.45 -3.6 1.4
-106.58 508.8 200 -3.9 1.9 -6 2.4
-86.41 432.34 205 -16 -8.3 -5.3 2.35
-86.41 432.34 205 -6.9 2.5 -5.8 1.8
-86.41 432.34 205 2.52 6.7 -5.8 0.35
-147.97 569.37 195 -6.7 1.9 -5.2 1.7
-147.97 569.37 195 3.4 8.5 -7.3 0.1
560.32 294.98 175 -5.1 11.6 -4.4 2
1364.41 362.66 240 -5.6 3.55 -2.35 3.7
386.7 132.22 210 -11.9 3.5 -5.2 1.25
957.46 -154.37 205 -3.4 2.8 -5.6 2.3
974.24 -150.3 205 -4.4 1.8 -5.05 2.7
839.59 -346.42 170 -6.35 2 -4.65 1.9
780.3 -53.69 170 -4.8 1.7 -6.2 1.5
75.27 -395.99 150 -5.25 3.4 -5.4 1.15
"""


def recover(town, survey, solar):
    tx = registration()
    lon, lat = town['origin']
    roofs.lon, roofs.lat = lon, lat
    with rasterio.open('build/ground.tif') as ground, rasterio.open('build/surface.tif') as top:
        assert top.transform == ground.transform and top.crs.to_epsg() == 27700
        roofs.grid = top.transform
        roofs.surface = top.read(1) - ground.read(1)
    boundary = sh.Polygon(town['boundary']).buffer(0)
    obstacles = sh.STRtree(
        [sh.Polygon(b['points']).buffer(0) for b in town['buildings'] + survey['buildings']] +
        [sh.LineString(r['points']).buffer(r['width']/2) for r in town['roads']])
    outlines, ids = [], []
    layer = 'build/os.zip/OS OpenMap Local (ESRI Shape File) SP/data/SP_Building.shp'
    with shapefile.Reader(layer) as src:
        for record in src.iterShapeRecords(bbox=(469000,204700,472300,207100)):
            a,b = tx.transform(*np.array(record.shape.points).T, direction='INVERSE')
            coords = np.column_stack(((a-lon)*69060,(lat-b)*111260))
            parts = np.split(coords, list(record.shape.parts)[1:])
            outlines.append(sh.Polygon(parts[0],parts[1:]).buffer(0))
            ids.append(record.record['ID'])
    index = sh.STRtree(outlines)
    recovered, errors = [], []
    for line in SECTIONS.strip().splitlines():
        x,y,bearing,left,right,back,front = map(float,line.split())
        assert any(row[:3] == [x,y,bearing] for row in solar)
        angle = np.deg2rad(bearing-180)
        c,s = np.cos(angle), np.sin(angle)
        corners = np.array([[left,back],[right,back],[right,front],[left,front]])
        plan = (corners @ [[c,s],[-s,c]] + [x,y]).round(2)
        poly = sh.Polygon(plan)
        k = index.nearest(sh.Point(x,y))
        assert poly.intersection(outlines[k]).area > 0.5*poly.area, line
        assert boundary.contains(poly) and not len(obstacles.query(poly,predicate='intersects')), line
        assert all(poly.intersection(sh.Polygon(r['building']['points'])).area < 0.001 for r in recovered), line
        data = roofs.samples(poly,tx)
        xy,observed,train = data
        key = 9701000000+len(recovered)
        model = roofs.fit(poly,dict(id=key,height=4),data)
        assert model[0] == 'gable', line
        mesh = roofs.mesh(poly,model)
        delta = abs(roofs.mesh_height(xy[~train],mesh)-observed[~train])
        assert len(delta) >= 3 and np.median(delta) < 0.4, line
        errors.extend(delta)
        building = dict(id=key, name='', points=plan.tolist(), height=mesh['base'])
        # Infer the entrance elevation from the nearby road or courtyard.
        # These are frontage bays, not surveyed property divisions.
        i = len(recovered)
        a,b = (1,0) if i in (0,8,9,10,11,15,17) else (3,2)
        bays = {1:2, 6:2, 10:3, 12:2}.get(i,1)
        splits = [round((right-left)*j/bays,3) for j in range(1,bays)]
        style = 'south' if y>250 else 'vale' if x<0 else 'brick'
        home = dict(a=plan[a].tolist(),b=plan[b].tolist(),splits=splits,style=style,
                    runs=[0]*bays,drives=[False]*bays)
        recovered.append(dict(building=building, roof=mesh, outline=ids[k], home=home))
    print(len(recovered), 'roof runs,',len(errors),'reserved samples, median and p90 errors',
          np.percentile(errors,[50,90]).round(3))
    return recovered
