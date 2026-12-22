"""Measure 5 Cornmarket against registered first returns."""
import numpy as np
from PIL import Image
import rasterio
import shapely as sh
from check_bird import read
from check_windows import height
from national_grid import registration
from roofs import mesh_height


def roof():
    town = read('town')
    plan = np.array(next(b['points'] for b in town['buildings'] if b['id']==950078074))
    polygon = sh.Polygon(plan)
    assert sh.Polygon(town['boundary']).buffer(0).contains(polygon)
    axis = plan[1]-plan[2]
    axis /= np.linalg.norm(axis)
    origin = np.array(town['origin'])
    scale = np.array([69060, -111260])
    transform = registration()
    with rasterio.open('build/surface.tif') as dsm:
        assert dsm.crs.to_epsg()==27700
        i,j = dsm.index(*transform.transform(*(origin+plan.mean(axis=0)/scale)))
        row,col = np.mgrid[i-28:i+28,j-28:j+28]
        east,north = dsm.transform*(col.ravel()+.5,row.ravel()+.5)
        geo = np.array(transform.transform(east,north,direction='INVERSE')).T
        samples = (geo-origin)*scale
        heights = dsm.read(1,window=((i-28,i+28),(j-28,j+28))).ravel()
    mask = sh.contains_xy(polygon.buffer(-.7),*samples.T)
    points = samples[mask]
    grid = np.array(read('survey')['elevation']).reshape(-1,311)/100
    old = read('roofs')['950078074']
    old['base'] += height(plan.mean(axis=0),grid)
    model = read('build/nightingale-roof')
    predictions = np.column_stack([mesh_height(points,m) for m in (old,model)])
    assert np.isfinite(predictions).all()
    errors = abs(predictions-heights[mask,None])
    depth = (points-plan[2])@np.array([axis[1],-axis[0]])
    for name,group in [('Street roof',depth<5.25),('Whole building',depth>=0)]:
        before,after = errors[group].mean(axis=0)
        print(name,group.sum(),'cells, mean absolute error (m)',round(before,3),'to',round(after,3))
        assert after < before
    rear = depth>6.32
    assert np.max(abs(predictions[rear,0]-predictions[rear,1])) < .001


def frontage():
    # Fields Commercial cover, rescaled to 850 px. Use the same camera
    # as the native comparison render. Measure each pair together.
    img = Image.open('build/nightingale-row.png')
    assert img.size == (1700,1204)
    rgb = np.asarray(img.convert('RGB').resize((850,602)),dtype=float)
    r,g,b = rgb.transpose(2,0,1)
    dark = (r<115)&(g<120)&(b<140)
    centres = []
    for left,right,top,bottom in [(309,380,175,232),(407,468,191,246),(554,614,201,258)]:
        cols = np.flatnonzero(dark[top:bottom,left:right].mean(axis=0)>.38)+left
        assert len(cols)>27 and cols[-1]-cols[0]>44
        centres.append((cols[0]+cols[-1])/2)
    offsets = np.array(centres)-[340,435,580]
    print('Window centre offsets from reference (px)',offsets)
    assert np.max(abs(offsets))<9
    rose = (r>90)&(r>1.8*g)&(b>1.65*g)
    y,x = np.where(rose[363:521,390:500])
    assert len(y)>3500
    bounds = np.array([x.min()+390,x.max()+390,y.min()+363,y.max()+363])
    print('Door bounds on reference scale',bounds)
    assert (abs(bounds-[405,480,375,496])<[8,8,11,24]).all()
    white = (r>192)&(g>188)&(b>175)
    tip = np.flatnonzero(white[65:161,573:592].sum(axis=1)>2).min()+65
    print('Finial tip on reference scale',tip)
    assert abs(tip-81)<24


if __name__ == '__main__':
    roof()
    frontage()
