"""Audit packaged garden positions, canopy extents and their EA source pixels."""
import json
from pathlib import Path

import numpy as np
from pyproj import Transformer
import rasterio
import shapely as sh

from gardens import geometry


def check():
    rows=json.loads(Path('gardens.json').read_text())
    data=np.asarray([[row[k] for k in ('x','z','height','radius','gap')] for row in rows])
    assert np.isfinite(data).all() and len(data)>0
    x,z,h,r,spread=data.T
    assert np.all((r>=.50)&(r<=1.29))
    origin,boundary,plots,obstacles=geometry()
    points=sh.points(x,z)
    assert sh.contains(boundary,points).all()
    ids,plots_hit=plots.query(points,predicate='within')
    assert np.array_equal(np.unique(ids),np.arange(len(points)))
    # Outer sprays tilt up to .21 r from a centre .40 r off-axis.
    # Core sprays have .89 r half-width and .12 r tilt.
    assert max(np.hypot(.61,.68),np.hypot(.89,.12))<1
    assert not obstacles.query(points,predicate='dwithin',distance=r+.05).size
    links=[(i,j) for i,row in enumerate(rows) for j in row['joins']]
    assert links and len(set(links))==len(links)
    for i,j in links:
        assert i<j and abs(h[i]-h[j])<=.46 and min(h[i],h[j])>=1.2
        line=sh.LineString(data[[i,j],:2])
        assert line.length<=1.05 and boundary.contains(line)
        # Half-width plus tilt .31 m, end extension .31 times length.
        assert np.hypot(.31,.31*line.length)<.46
        assert not obstacles.query(line,predicate='dwithin',distance=.51).size
    print(len(links),'connected hedge sections')
    lon,lat=origin
    east,north=Transformer.from_crs(4326,27700,always_xy=True).transform(lon+x/69060,lat-z/111260)
    with rasterio.open('build/ground.tif') as dtm, rasterio.open('build/first.tif') as first, rasterio.open('build/surface.tif') as last:
        i,j=rasterio.transform.rowcol(dtm.transform,east,north)
        dx,dy=rasterio.transform.xy(dtm.transform,i,j)
        assert np.max(np.hypot(east-dx,north-dy))<.01
        assert len(np.unique(np.column_stack((i,j)),axis=0))==len(points)
        height=first.read(1)-dtm.read(1)
        gap=first.read(1)-last.read(1)
        assert np.max(np.abs(height[i,j]-h))<.0051
        assert np.max(np.abs(gap[i,j]-spread))<.0051
        mask=(height>.39)&(height<3.25)&(gap>.19)
        assert mask[i,j].all()
        adjacent=sum(mask[i+a,j+b].astype(int) for a in range(-1,2) for b in range(-1,2))
        assert np.min(adjacent)>=2
    print(len(points),'unique garden sites across',len(np.unique(plots_hit)),'estimated front plots')
    print('Median crown height and first to last return gap (m)',np.median(h),np.median(gap[i,j]))


def check_views():
    from check_windows import read
    # Compare foliage across the middle of the house fronts, omitting sky
    # and foreground lawn. These broad limits detect missing or excessive
    # cover in this daylight preset. They cannot establish botanical accuracy.
    for name,lo,hi in [('webster',.35,.72),('maple-gardens',.32,.68),
                       ('croft-gardens',.15,.45),('coombe',.13,.42),('lea-park',0,.21)]:
        image=read(f'build/{name}.png')
        height=image.shape[1]
        r,g,b=image[:,int(.48*height):int(.82*height)]
        fraction=np.mean((g>1.14*r)&(g>1.15*b)&(g<132))
        print(f'{name} dark green coverage {fraction:.1%}')
        assert lo<fraction<hi


if __name__=='__main__':
    import sys
    check()
    if '--views' in sys.argv:
        check_views()
