"""Audit the runtime Barns Centre footprint and roof against map and LiDAR data."""
from pathlib import Path
import json
import numpy as np
from PIL import Image
import rasterio
from pyproj import Transformer
import shapely as sh

from check_windows import height
from roofs import mesh_height


def read(name):
    return json.loads(Path(name+'.json').read_text())


def check():
    town, survey = read('town'), read('survey')
    key = 1120776796
    model = read('build/barns-roof')
    current = sh.Polygon(model['points'])
    assert current.is_valid and sh.Polygon(town['boundary']).buffer(0).contains(current)
    for row in town['buildings']+survey['buildings']:
        if row['id']==key:
            plan = np.array(row['points'])
        else:
            assert current.intersection(sh.Polygon(row['points']).buffer(0)).area < .001
    original = sh.Polygon(plan)
    streets = read('streets')
    for layer in ['road','walk']:
        triangles = sh.polygons(np.asarray(streets[layer]))
        near = triangles[sh.intersects(triangles,current)]
        assert sh.area(sh.intersection(near,current)).sum()<.001
    origin, scale = np.array(town['origin']), np.array([69060,-111260])
    # OS generalises the U-shaped centre into one polygon and leaves out
    # the small north-west return. Test both roof masks against that source.
    import io
    import zipfile
    import shapefile
    geo = Transformer.from_crs(27700,4326,always_xy=True)
    with zipfile.ZipFile('build/os.zip') as archive:
        source=next(name for name in archive.namelist() if name.endswith('SP_Building.shp'))
        reader=shapefile.Reader(shp=io.BytesIO(archive.read(source)))
        footprints=[]
        for feature in reader.iterShapes(bbox=[469000,204700,472300,207100]):
            coordinates=np.column_stack(geo.transform(*np.array(feature.points).T))
            polygon=sh.Polygon((coordinates-origin)*scale).buffer(0)
            if polygon.intersects(original):
                footprints.append(polygon)
    assert len(footprints)==1
    os=footprints[0]
    scores=[os.intersection(p).area/os.union(p).area for p in (original,current)]
    print('OS footprint intersection over union',np.round(scores,3))
    assert scores[1]>.8 and scores[1]>scores[0]
    grid = np.asarray(survey['elevation']).reshape(-1,311)/100
    with rasterio.open('build/surface.tif') as dsm:
        assert dsm.crs.to_epsg()==27700
        centre = origin+plan.mean(axis=0)/scale
        i,j = dsm.index(*Transformer.from_crs(4326,27700,always_xy=True).transform(*centre))
        rows,cols = np.mgrid[i-55:i+55,j-55:j+55]
        east,north = dsm.transform*(cols.ravel()+.5,rows.ravel()+.5)
        geo = Transformer.from_crs(27700,4326,always_xy=True).transform(east,north)
        samples = (np.column_stack(geo)-origin)*scale
        z = dsm.read(1,window=((i-55,i+55),(j-55,j+55))).ravel()
    mask = sh.contains_xy(current.buffer(-.74), *samples.T)
    common = mask & sh.contains_xy(original.buffer(-.74), *samples.T)
    before = mesh_height(samples[common],read('roofs')[str(key)])+height(plan.mean(axis=0),grid)
    after = mesh_height(samples[common],model)
    old,new = np.abs(np.column_stack([before,after])-z[common,None]).mean(axis=0)
    print(f'Common interior ({sum(common)}): {old:.3f} to {new:.3f} m mean absolute error')
    error = np.abs(mesh_height(samples[mask],model)-z[mask])
    print(f'Revised interior ({len(error)}): {error.mean():.3f} m mean absolute error')
    assert sum(common)>330 and new<.18 and old>3*new
    assert len(error)>390 and error.mean()<.2
    # Test the removed strip independently of the re-aligned east barn.
    yard = original.difference(current).intersection(sh.box(-256,-309,-250,-293))
    inside = sh.contains_xy(yard.buffer(-.55), *samples.T)
    returns = np.array([h-height(p,grid) for h,p in zip(z[inside],samples[inside])])
    print('Western strip samples, median and 90th percentile height', len(returns),np.percentile(returns,[50,90]))
    assert len(returns)>30 and np.median(returns)<.3


def check_views():
    # Normalised image positions from the venue's 4:3 courtyard photograph
    # (img_2126). The game camera is 3:2, so compare fractions, not angles.
    im = np.asarray(Image.open('build/barns-seat.png').convert('RGB').resize((900,600)),dtype=float)
    r,g,b = im.transpose(2,0,1)
    stone = (r+3>b)&(g>95)&(g>r*.81)&(r>109)
    tile = (r>81)&(r>1.3*b)&(r>1.2*g)
    y,x = np.where(stone[:200,330:578])
    assert len(x)>1500
    tower = np.percentile(y,1)
    centre = np.median(x[y<np.percentile(y,5)])+330
    top = np.percentile(np.where(tile[:200,330:578])[0],1)
    print('Tower centre, top and ridge on 900 by 600 comparison',centre,tower,top)
    assert abs(centre-486)<40 and abs(tower-58)<12 and abs(top-100)<13
    assert 28<top-tower<59
    petals = (r>g*1.6)&(r>124)&(b>1.12*g)
    assert petals[240:396,508:899].sum()>900
    for name in ['road','west','gable','entry','hall','court','link','rear','east','roses','seat']:
        im = np.asarray(Image.open(f'build/barns-{name}.png').convert('RGB'),dtype=float)
        assert im.shape==(800,1200,3)
        r,g,b = im.transpose(2,0,1)
        assert ((r>81)&(r>1.3*b)&(r>1.2*g)).sum()>10000, name
        assert ((r>243)&(g<12)&(b>243)).sum()<10, name


if __name__=='__main__':
    check()
    check_views()
