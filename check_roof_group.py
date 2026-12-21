"""Compare current and baseline meshes at identical interior DSM samples."""
import json
import numpy as np
from pyproj import Transformer
import rasterio
import shapely as sh
from roofs import mesh_height


def compare_roofs(origin,centre_xy,ids,plans,roofs,before,parent,limit,min_cells):
    with rasterio.open('build/ground.tif') as dtm, rasterio.open('build/surface.tif') as dsm:
        assert dtm.transform==dsm.transform and dtm.crs.to_epsg()==27700
        centre=origin+np.array(centre_xy)/[69060,-111260]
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
        assert sel.sum()>=min_cells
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
    assert current<limit
    if before:
        old=json.loads((before/'roofs.json').read_text())[str(parent)]
        previous=report('Original',mesh_height(xy,old))
        assert current<previous
