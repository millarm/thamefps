"""Measure the Cornmarket bookshop row against registered first returns."""
import numpy as np
from PIL import Image
import rasterio
import shapely as sh
from check_bird import read
from check_windows import height
from national_grid import registration
from roofs import mesh_height


def roof(plot):
    town = read('town')
    plan = np.array(next(b['points'] for b in town['buildings'] if b['id']==plot))
    polygon = sh.Polygon(plan)
    assert sh.Polygon(town['boundary']).buffer(0).contains(polygon)
    axis = plan[4]-plan[5] if plot==950078072 else plan[0]-plan[1]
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
    old = read('roofs')[str(plot)]
    # Reproduce the retail minimum eave and scaled rises from Roof.positions.
    # The southeast end lies beyond the old generator's shop cutoff.
    eave = old['base'] if plot==950078068 else max(5.85,old['base'])
    vertices = np.asarray(old['vertices'])
    peak = vertices[:,2].max()
    vertices[:,2] *= np.clip((old['base']+peak-eave)/peak,.18,1)
    old['vertices'] = vertices
    old['base'] = eave+height(plan.mean(axis=0),grid)
    model = read('build/books-'+str(plot))
    predictions = np.column_stack([mesh_height(points,m) for m in (old,model)])
    assert np.isfinite(predictions).all()
    errors = abs(predictions-heights[mask,None])
    a = plan[5] if plot==950078072 else plan[1]
    depth = (points-a)@np.array([axis[1],-axis[0]])
    for name,group in [('Street',depth<=5.3),('Whole',depth>=0)]:
        before,after = errors[group].mean(axis=0)
        print(plot,name,group.sum(),'cells, mean absolute error (m)',round(before,3),'to',round(after,3))
    return errors


def image_checks():
    # Coordinates on the 800 x 600 listing photograph. The camera fit uses
    # the outer shopfront and eaves. Do not realign individual windows.
    photo = np.array([[149,320],[229,294],[348,260],[497,218],
                      [223,212],[309,172],[488,88]])
    rgb = np.asarray(Image.open('build/book-east.png').convert('RGB').resize((800,600)),float)
    red, green, blue = rgb.transpose(2,0,1)
    glass = (red<137)&(blue>red+9)&(blue<171)
    found = []
    for x,y,w,h in [(169,318,22,32),(247,295,26,38),(367,258,37,48),(518,215,48,61),
                    (251,204,17,17),(332,165,21,21),(511,76,34,32)]:
        row,col = np.nonzero(glass[y-h:y+h,x-w:x+w])
        assert len(row)>w*h*.6
        found.append([x-w+col.mean(),y-h+row.mean()])
    residual = np.asarray(found)-photo
    print('Window offsets in pixels',residual.round(1).tolist())
    print('Median offset',np.median(residual,axis=0))
    assert np.linalg.norm(residual,axis=1).max()<37
    assert np.linalg.norm(residual-np.median(residual,axis=0),axis=1).max()<18

    # Printed text and small illustrations create many internal edges, even
    # at an angle. A shelf of plain geometry can pass a colour test alone.
    for name,box,threshold in [('book-east',(880,842,1256,1108),.22),
                               ('book-jackets',(110,156,1176,608),.075)]:
        frame = Image.open('build/'+name+'.png').convert('L')
        panel = np.asarray(frame.crop(box),float)
        detail = np.mean(abs(np.diff(panel,axis=1))>10)
        print(name,'fraction of horizontal pixel pairs differing by over 10 levels',round(detail,4))
        assert detail>threshold


def check():
    image_checks()
    samples = [roof(i) for i in [950078072,950078071,950078068]]
    all_errors = np.vstack(samples)
    print('Combined',len(all_errors),'cells',all_errors.mean(axis=0))
    assert all_errors[:,1].mean()<.35
    for errors in samples:
        assert errors[:,1].mean()<errors[:,0].mean()


if __name__ == '__main__':
    check()
