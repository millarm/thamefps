"""Measure 6 Cornmarket against registered first returns."""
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
    plan = np.array(next(b['points'] for b in town['buildings'] if b['id']==950078073))
    polygon = sh.Polygon(plan)
    assert sh.Polygon(town['boundary']).buffer(0).contains(polygon)
    axis = plan[0]-plan[1]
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
    old = read('roofs')['950078073']
    old['base'] += height(plan.mean(axis=0),grid)
    model = read('build/deli-roof')
    predictions = np.column_stack([mesh_height(points,m) for m in (old,model)])
    assert np.isfinite(predictions).all()
    errors = abs(predictions-heights[mask,None])
    depth = (points-plan[1])@np.array([axis[1],-axis[0]])
    for name,group in [('Street roof',depth<5.62),('Rear roof',depth>5.80),
                       ('Whole building',depth>=0)]:
        before,after = errors[group].mean(axis=0)
        print(name,group.sum(),'cells, mean absolute error (m)',round(before,3),'to',round(after,3))
        assert after < before and after < .85


def frontage():
    # Coordinates on the 960 x 540 Pump Lane photograph. The camera fit
    # uses both sill lines and the pier. The internal divisions are measured
    # independently of the fit, but use the same picture as the model.
    im = Image.open("build/deli-corner.png")
    assert im.size == (1920,1080)
    rgb = np.asarray(im.convert('RGB').resize((960,540)),dtype=float)
    r,g,b = rgb.transpose(2,0,1)
    white = (np.ptp(rgb,axis=2)<52)&(r>145)&(g>145)
    cols = np.flatnonzero(white[251:319,127:530].mean(axis=0)>.72)+127
    groups = [q for q in np.split(cols,np.where(np.diff(cols)>1)[0]+1) if len(q)>3]
    assert len(groups)==5,groups
    centres = np.array([(q[0]+q[-1])/2 for q in groups])
    offsets = centres-[140,201.5,294.5,360.5,495]
    print('Pump Lane jambs, mullions and pier (px)',centres,'offsets',offsets)
    clear = np.diff(centres[:4])
    print('Middle to first bay apparent width',clear[1]/clear[0])
    # Lettering and its dark backing must extend past the white post.
    yellow = (r>91)&(g>87)&(b<.73*g)&(r<1.38*g)
    y,x = np.where(yellow[90:194,65:368])
    print('Gold letter pixels',len(y),'centre',np.median(x)+65,np.median(y)+90)
    print('Fascia pale pixels above post',white[118:151,464:490].sum())
    plate = np.flatnonzero((r[398:423,223:348]<77).mean(axis=0)>.43)+223
    print('Street plate at reference scale',plate[0],plate[-1])
    print('Menu dark pixels', (r[312:433,721:789]<85).sum())
    assert np.max(abs(offsets))<21 and np.max(abs(offsets[1:3]))<7
    assert 1.4<clear[1]/clear[0]<1.65 and clear[2]<clear[0]
    assert len(y)>2100 and abs(np.median(y)+90-145)<21
    assert white[118:151,464:490].sum()<12
    assert abs(plate[0]-267)<14 and abs(plate[-1]-339)<14
    assert (r[312:433,721:789]<85).sum()>4200


if __name__ == '__main__':
    roof()
    frontage()
