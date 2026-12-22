"""Measure the two ranges of OSM way 950078076 against registered first returns."""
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
    plan = np.array(next(b['points'] for b in town['buildings'] if b['id']==950078076))
    polygon = sh.Polygon(plan)
    assert sh.Polygon(town['boundary']).buffer(0).contains(polygon)
    axis = plan[-2]-plan[-1]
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
    old = read('roofs')['950078076']
    assert old['kind']=='estimated'
    # Previous retail minimum and unscaled estimated rise.
    old['base'] = height(plan.mean(axis=0),grid)+5.85
    model = read('build/bakery-roof')
    predictions = np.column_stack([mesh_height(points,m) for m in (old,model)])
    assert np.isfinite(predictions).all()
    errors = abs(predictions-heights[mask,None])
    x = (points-plan[-1])@axis
    for name,group in [('Low wing',x<8.39),('Former bank',x>=8.39),('Both',np.ones_like(x,dtype=bool))]:
        before,after = errors[group].mean(axis=0)
        print(name,group.sum(),'cells, mean absolute error (m)',round(before,3),'to',round(after,3))
        assert after<before and after<.45


def frontage():
    rgb=np.asarray(Image.open('build/bakery.png').convert('RGB'),float)
    assert rgb.shape==(800,1200,3)
    r,g,b=rgb.transpose(2,0,1)
    # Locate the white jambs in a continuous strip, closing the gaps
    # across panes. The first opening has a single narrow sash.
    white=((b>116)&(r<1.38*b))[350:405].mean(axis=0)>.55
    columns=np.flatnonzero(white[310:808])+310
    groups=np.split(columns,np.flatnonzero(np.diff(columns)>26)+1)
    boxes=np.array([[a[0],a[-1]] for a in groups if len(a)>3])
    assert boxes.shape==(4,2),boxes
    focal=400/np.tan(np.deg2rad(22.5))
    depth=(15.2-.108)/(np.cos(.225)-(400-377)/focal*np.sin(.225))
    x=13.18+(boxes.mean(axis=1)-600)*depth/focal
    # Acuitus page 5, embedded image scaled to 895 px. Linearly map
    # the main brick face between the wing and the angled corner.
    photo=204+(x-8.39)*386/(np.hypot(11.81,13.21)-8.39)
    diff=abs(photo-[241,340,425,510])
    print('Upper windows, reference pixel estimates',photo.round(1),'residuals',diff.round(1))
    assert diff.max()<10
    red=((r>140)&(r>1.8*g))[525:533].mean(axis=0)>.75
    runs=np.flatnonzero(np.diff(np.r_[False,red,False])).reshape(-1,2)
    awnings=runs[np.diff(runs,axis=1).ravel()>150]
    assert awnings.shape==(2,2) and 2<awnings[1,0]-awnings[0,1]<14,awnings
    print('Separate red valances',awnings.tolist())


if __name__=='__main__':
    roof()
    frontage()
