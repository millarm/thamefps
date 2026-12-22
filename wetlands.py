"""Generate Cuttle Brook pond and Thame Meadows terrain from OSM and EA lidar."""
import json
from pathlib import Path
import xml.etree.ElementTree as ET
import numpy as np
import rasterio
from scipy.ndimage import map_coordinates
import shapely as sh
from national_grid import registration

town = json.loads(Path('town.json').read_text())
lon, lat = town['origin']
root = ET.parse('thame.osm')
nodes = {n.get('id'): [round((float(n.get('lon'))-lon)*69060, 2),
                       round((lat-float(n.get('lat')))*111260, 2)] for n in root.findall('node')}
rings = []
for way in (587865754, 729723939, 729723943):
    refs = root.find(f"way[@id='{way}']").findall('nd')
    ring = [nodes[n.get('ref')] for n in refs]
    assert ring[0] == ring[-1] and sh.Polygon(ring).is_valid
    assert sh.Polygon(town['boundary']).buffer(0).covers(sh.Polygon(ring))
    rings.append(ring[:-1])
grid = registration()
with rasterio.open('build/ground.tif') as dtm:
    assert dtm.crs.to_epsg() == 27700 and tuple(dtm.bounds) == (469000,204700,472300,207100)
    raster = dtm.read(1)
base = np.array(json.loads(Path('survey.json').read_text())['elevation']).reshape(225,311)/100
patches = []
for index, (west,north,east,south,step) in enumerate([
        (-390,160,-340,210,.5), (-930,-360,-800,-260,1)]):
    z,x = np.mgrid[north:south+.1:step,west:east+.1:step]
    gx,gy = grid.transform(lon+x/69060,lat-z/111260)
    ground = map_coordinates(raster,[207100-gy-.5,gx-469000-.5],order=1).astype(float)
    if index == 0:
        poly = sh.Polygon(rings[0])
        level = round(float(np.median(ground[sh.contains_xy(poly.buffer(-3),x,z)])),2)
        # Lidar does not measure submerged depth. Recess the bed and ease
        # the outer bank up into the survey over the first metre.
        d = sh.distance(sh.points(x,z),poly.boundary)
        ground = np.where(sh.contains_xy(poly,x,z),level-.04-.24*np.minimum(d,1),
                          np.maximum(ground,level+.026)*np.minimum(d,1)+(level-.04)*np.maximum(1-d,0))
    i = np.floor(x/10+155).astype(int)
    j = np.floor(z/10+110).astype(int)
    p,q = x/10+155-i,z/10+110-j
    coarse = np.where(p+q<=1,(1-p-q)*base[j,i]+p*base[j,i+1]+q*base[j+1,i],
                      (p+q-1)*base[j+1,i+1]+(1-p)*base[j+1,i]+(1-q)*base[j,i+1])
    blend = np.minimum(1,np.minimum.reduce([x-west,east-x,z-north,south-z])/8)
    h = coarse+(ground-coarse)*blend
    assert np.abs(h-coarse)[blend==0].max()==0
    patches.append(np.rint(h*2000).astype(int).ravel().tolist())
    print('Terrain', h.shape, float(h.min()), float(h.max()))
print('Pond level',level)
Path('wetlands.json').write_text(json.dumps(dict(rings=rings,level=level,patches=patches),separators=(',',':')))
