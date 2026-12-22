"""Optional network audit of the two Thame Meadows drainage basins.

Read small windows from eight Copernicus Sentinel-2 L2A scenes via AWS.
The 10 m pixels are too coarse to exclude puddles or narrow wet margins.
"""
import json
from pathlib import Path
import numpy as np
from pyproj import Transformer
import rasterio
from rasterio.windows import Window
import shapely as sh

dates = ['S2B_30UXC_20241126_0_L2A', 'S2B_30UXC_20250125_0_L2A',
         'S2C_30UXC_20250130_1_L2A', 'S2B_30UXC_20250306_0_L2A',
         'S2B_30UXC_20250405_0_L2A', 'S2C_30UXC_20250619_0_L2A',
         'S2A_30UXC_20250711_1_L2A', 'S2B_30UXC_20250922_1_L2A']
lon,lat = json.loads(Path('town.json').read_text())['origin']
proj = Transformer.from_crs(4326,32630,always_xy=True)
areas = []
for ring in json.loads(Path('wetlands.json').read_text())['rings'][1:]:
    x,y = np.array(ring).T
    areas.append(sh.Polygon(np.column_stack(proj.transform(lon+x/69060,lat-y/111260))))

with rasterio.Env(GDAL_DISABLE_READDIR_ON_OPEN='EMPTY_DIR', GDAL_HTTP_MAX_RETRY=2):
    for scene in dates:
        date = scene.split('_')[2]
        prefix = ('https://sentinel-cogs.s3.us-west-2.amazonaws.com/sentinel-s2-l2a-cogs/'
                  f'30/U/XC/{date[:4]}/{int(date[4:6])}/{scene}/')
        bands = []
        for band in ['B03','B04','B08','SCL']:
            with rasterio.open(prefix+band+'.tif') as src:
                assert src.crs.to_epsg()==32630
                if not bands:
                    row,col = src.index(*areas[0].centroid.coords[0])
                    j,i = np.mgrid[row-5:row+10,col-5:col+15]
                    x,y = src.transform*(i+.5,j+.5)
                j,i = (~src.transform)*(x,y)
                j,i = j.astype(int),i.astype(int)
                window = Window(j.min(),i.min(),np.ptp(j)+1,np.ptp(i)+1)
                pixels = src.read(1,window=window)
                bands.append(pixels[i-i.min(),j-j.min()].astype(float))
        green,red,nir,scl = bands
        for label,poly in zip(['west','east'],areas):
            interior = sh.contains_xy(poly.buffer(-4),x,y)
            mask = interior & np.isin(scl,[4,5,6]) & (nir+red>0) & (green+nir>0)
            assert mask.any(),(scene,label)
            vegetation = (nir[mask]-red[mask])/(nir[mask]+red[mask])
            water = (green[mask]-nir[mask])/(green[mask]+nir[mask])
            print(scene,label,'usable',len(water),'median NDVI/NDWI',
                  np.round([np.median(vegetation),np.median(water)],2),
                  'positive NDWI',int((water>0).sum()),'SCL water',int((scl[mask]==6).sum()),flush=True)
