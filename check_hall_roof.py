"""Town Hall slate pitches in the EA surface model and three fixed views."""
import io
import json
from pathlib import Path
import zipfile

import numpy as np
from pyproj import Transformer
import rasterio
from rasterio.windows import Window
from scipy.optimize import least_squares
import shapefile
from shapely.geometry import Point, Polygon

import hall_camera
import hall_flowers
import market_camera

EAVE, RIDGE, HALF = 9.03, 12.24, 5.05

def survey():
    origin = np.array(json.loads(Path("town.json").read_text())["origin"])
    along = np.array([16.06, 15.66])
    along /= np.linalg.norm(along)
    axes = np.stack(([along[1], -along[0]], along))
    centre = Transformer.from_crs(4326,27700,always_xy=True).transform(*origin)
    to_geo = Transformer.from_crs(27700,4326,always_xy=True)

    def hall(x, y):
        geo = np.column_stack(to_geo.transform(x,y))
        return ((geo-origin)*[69060,-111260]+[1.99,1.94]) @ axes.T

    # OS omits the low annex. Compare just the main pitched block.
    with zipfile.ZipFile("build/os.zip") as archive:
        name = next(k for k in archive.namelist() if k.endswith("SP_Building.shp"))
        reader = shapefile.Reader(shp=io.BytesIO(archive.read(name)))
        x,y = centre
        shape, = [s for s in reader.iterShapes(bbox=[x-1,y-1,x+1,y+1])
                  if Polygon(s.points).contains(Point(x,y))]
        plan = hall(*np.array(shape.points).T)
    axis = (plan[:,0].min()+plan[:,0].max())/2
    print("OS width and lateral offset (m)",np.ptp(plan[:,0]),axis)
    assert 9.6 < np.ptp(plan[:,0]) < 9.8

    with rasterio.open("build/surface.tif") as dsm, rasterio.open("build/ground.tif") as dtm:
        assert dsm.transform == dtm.transform and dsm.crs.to_epsg() == 27700
        i,j = dsm.index(*centre)
        window = Window(j-14,i-14,29,29)
        heights = (dsm.read(1,window=window)-dtm.read(1,window=window)).ravel()
        rows,cols = np.mgrid[i-14:i+15,j-14:j+15]
        r,z = hall(*(dsm.transform*(cols.ravel()+.5,rows.ravel()+.5))).T
    # Stay between dormers and chimneys. Edge pixels mix slate and street.
    mask = (z > -5.8) & (z < 2.1) & (abs(r-axis)<3.8)
    x,h = r[mask], heights[mask]
    def residual(t):
        return t[1]-abs(x-t[0])*t[2]-h
    fit = least_squares(residual,[axis,12,.7],loss='soft_l1',f_scale=.1).x
    print(len(h),"cells, fitted axis, ridge and pitch in degrees",*fit[:2],np.degrees(np.arctan(fit[2])))
    assert len(h)>50 and abs(fit[0]-axis)<.08
    for label,offset in [("world",0),("registered",axis)]:
        def errors(eave,ridge):
            # A western return is 22 mm beyond the in-game overhang.
            return abs(residual([offset,ridge,(ridge-eave)/HALF]))[abs(x-offset)<=HALF]
        old,new = errors(8.45,12.65),errors(EAVE,RIDGE)
        print(label,len(new),"mean absolute height error (m)",old.mean(),new.mean(),
              "median",np.median(old),np.median(new))
        assert new.mean()<old.mean()

def views():
    from check_windows import read
    # Keep the original poses, including the old gable anchors used in
    # calibration. The two market views use a different local z convention
    # to the southeast view. Compare the top outer lip of each coping.
    rear = [-16.79153783,18.26449566,2.02986435,.80135355,.14603237,.85962217]
    for name,model,index,offset,scale in [
        ("hall-flowers",hall_flowers,0,(0,0),2),
        ("hall-market",market_camera,4,(236,5),1),
        ("hall-photo",hall_camera,2,(0,0),1),
    ]:
        anchor = model.anchors[index:index+1].copy()
        point = anchor[0,3:]
        def apex(h, depth):
            q = anchor.copy()
            q[0,2] = h
            q[0,1] = depth + (8.47 if model is hall_camera else 0)
            if model is hall_camera:
                return point + hall_camera.residuals(rear,q)[0]
            return model.project(model.fit(),q)[0]
        before,after = apex(12.97,.05),apex(RIDGE+.08,.105)
        old,new = [np.linalg.norm(p-point) for p in (before,after)]
        print(name,"projected coping, reference and error (px)",after.round(1),point,old,new)
        assert new<old
        # Compare *all* selected eave tips as well as the apex. These
        # trade off differently across photos, especially in the portrait.
        eaves = model.anchors[model.anchors[:,2]==8.45].copy()
        def tips(h):
            eaves[:,2] = h
            if model is hall_camera:
                d = hall_camera.residuals(rear,eaves)
            else:
                d = model.project(model.fit(),eaves)-eaves[:,3:]
            return np.linalg.norm(d,axis=1)
        print("  eave corners before and after (px)",tips(8.45).round(1),tips(EAVE).round(1))
        # The brick point lies just under the stepped coping and dentils.
        # Check its height in the raster independently of the projection.
        r,g,b = read("build/"+name+".png")
        x,y = np.rint((after+offset)*scale).astype(int)
        brick = (r>g+27) & (g>b) & (r>66)
        band = brick[:y+40*scale,x-12*scale:x+12*scale]
        assert band.any(axis=0).all()
        row = np.median(band.argmax(axis=0))/scale
        print("  median first brick row",row,"in crop")
        assert 3 < row-y/scale < 30

    # A straight run of gutter through the front dormer obscures the
    # bottom panes. Sample both the lower sashes and the common sill.
    r,g,b = read("build/hall-dormer.png")
    assert r.shape==(800,1200)
    for x,y in [(463,425),(580,440),(701,454)]:
        pane = np.s_[y:y+8,x:x+12]
        sill = np.s_[y+46:y+52,x:x+12]
        assert np.mean(b[pane]-r[pane])>20 and np.mean(b[pane])>80
        assert np.mean(r[sill])>180 and np.mean(r[sill]-b[sill])>35
    print("All three lower dormer lights and sill sections clear")

if __name__ == "__main__":
    survey()
    views()
