"""Check the six fitted Cromwell Avenue homes against the local survey."""
import argparse
import json
from pathlib import Path

import numpy as np
from pyproj import Transformer
import rasterio
import shapely as sh
from roofs import mesh_height


def read(name, folder=Path('.')):
    return json.loads((folder/(name+'.json')).read_text())


def check(before):
    town=read('town')
    survey=read('survey')
    roofs=read('roofs')
    homes=read('homes')
    buildings=town['buildings']+survey['buildings']
    ids=[9000000813,9100008131,9100008133,9100008135,9100008137,9100008139]
    plans=[sh.Polygon(next(b['points'] for b in buildings if b['id']==key)) for key in ids]
    other=[sh.Polygon(b['points']).buffer(0) for b in buildings if b['id'] not in ids]
    other.extend(sh.LineString(r['points']).buffer(r['width']/2) for r in town['roads'])
    obstacles=sh.STRtree(other)
    boundary=sh.Polygon(town['boundary']).buffer(0)
    origin=np.array(town['origin'])
    points=(np.loadtxt('build/thame-points.csv',delimiter=',')[:,::-1]-origin)*[69060,-111260]
    road=sh.union_all([sh.LineString(r['points']) for r in town['roads'] if r['name']=='Cromwell Avenue'])
    blocks=[]
    for i,(key,block) in enumerate(zip(ids,plans)):
        home=homes[str(key)]
        assert len(np.unique(points[sh.contains_xy(block,*points.T)].round(1),axis=0))==1
        a,b=np.array(home['a']),np.array(home['b'])
        u=(b-a)/np.linalg.norm(b-a)
        n=u[::-1]*[-1,1]
        garage=b-2.04*u
        d=[2.92,2.88,2.51,2.55,2.72,2.66][i]
        wing=sh.LineString([garage,garage+n*d]).buffer(1.75,cap_style='flat')
        drive=sh.LineString([garage+n*d,garage+n*home['garageRun']]).buffer(1.48,cap_style='flat')
        assert abs(road.distance(sh.Point(garage+n*home['garageRun']))-2.7)<.01
        assert boundary.covers(drive) and not any(drive.intersection(p).area>.02 for p in plans)
        area=block.union(wing)
        assert not obstacles.query(area,predicate='intersects').size
        assert boundary.covers(area)
        if i:assert 1.3<blocks[-1].distance(area)<2.2
        blocks.append(area)

    with rasterio.open('build/ground.tif') as dtm, rasterio.open('build/surface.tif') as dsm:
        assert dtm.transform==dsm.transform and dtm.crs.to_epsg()==27700
        centre=origin+np.array([425,-500])/[69060,-111260]
        i,j=dtm.index(*Transformer.from_crs(4326,27700,always_xy=True).transform(*centre))
        win=((i-55,i+55),(j-55,j+55))
        yy,xx=np.mgrid[i-55:i+55,j-55:j+55]
        e,n=dtm.transform*(xx.ravel()+.5,yy.ravel()+.5)
        geo=Transformer.from_crs(27700,4326,always_xy=True).transform(e,n)
        xy=(np.column_stack(geo)-origin)*[69060,-111260]
        z=(dsm.read(1,window=win)-dtm.read(1,window=win)).ravel()
        reserved=((xx+2*yy)%5==0).ravel()
    mask=np.zeros(len(z),dtype=bool)
    fitted=np.full(len(z),np.nan)
    for key,block in zip(ids,plans):
        sel=sh.contains_xy(block.buffer(-.80),*xy.T)
        assert sel.sum()>30
        mask|=sel
        fitted[sel]=mesh_height(xy[sel],roofs[str(key)])
    def report(name,prediction):
        for subset in [mask,mask&reserved]:
            errors=abs(prediction[subset]-z[subset])
            print(name,len(errors),'pixels, mean / median / p90 (m)',
                  np.round([errors.mean(),np.median(errors),np.percentile(errors,90)],3))
            assert np.isfinite(errors).all()
        return errors.mean()
    current=report('Six roofs',fitted)
    assert current<.29
    if before:
        old=read('roofs',before)[str(ids[0])]
        previous=report('Original',mesh_height(xy,old))
        assert current<previous
    print('Gaps (m)',[round(a.distance(b),2) for a,b in zip(blocks,blocks[1:])])



def check_renders():
    from PIL import Image

    def frame(name):
        image=np.array(Image.open(f'build/cromwell-{name}.png').convert('RGB'),dtype=float)
        assert image.shape==(800,1200,3)
        return image

    pair=frame('pair')
    # Look for both front gables against the sky. A single broad roof
    # cannot produce the falling slopes either side of both crests.
    skyline=np.argmax(pair[:310,:,2]<=pair[:310,:,0]+14,axis=0)
    for lo,hi in [(95,340),(780,1020)]:
        x=lo+np.argmin(skyline[lo:hi])
        assert 70<skyline[x]<150 and min(skyline[x-120],skyline[x+120])-skyline[x]>33
        print('Front gable crest',x,skyline[x])
    close=frame('door')
    red,green,blue=close[520:643,724:962].mean(axis=(0,1))
    assert blue>green+15 and green>red+16
    # Both sunlit and shaded drives must show paving up to the threshold.
    for patch in [pair[710:764,170:320],close[733:785,740:970]]:
        r,g,b=patch.mean(axis=(0,1))
        assert r>g+15 and r>b+15
    print('Garage door and two drive surfaces visible')


if __name__=='__main__':
    parser=argparse.ArgumentParser()
    parser.add_argument('--before',type=Path)
    parser.add_argument('--renders',action='store_true')
    args=parser.parse_args()
    check(args.before)
    if args.renders:check_renders()
