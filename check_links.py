"""Audit the three corrected routes against source ways, walls and EA returns."""
import json
from pathlib import Path
import xml.etree.ElementTree as ET

import numpy as np
from pyproj import Transformer
import rasterio
import shapely as sh

from roofs import mesh_height


def load(name):
    return json.loads(Path(name+'.json').read_text())


town, survey, homes, roofs = map(load, ('town','survey','homes','roofs'))
origin = np.array(town['origin'])
boundary = sh.Polygon(town['boundary'])
blocks = {b['id']:sh.Polygon(b['points']).buffer(0)
          for b in town['buildings']+survey['buildings']}
index = sh.STRtree(list(blocks.values()))
osm = ET.parse('thame.osm')
nodes = {n.get('id'):(float(n.get('lon')),float(n.get('lat'))) for n in osm.findall('node')}
links = {}
for key in [98029994,40413708,40405024]:
    way = osm.find(f"way[@id='{key}']")
    raw = np.array([nodes[n.get('ref')] for n in way.findall('nd')])
    original = np.round((raw-origin)*[69060,-111260],2)
    a,b = original[[0,-1]].tolist()
    route, = [r for r in town['roads'] if r['points'][0]==a and r['points'][-1]==b]
    line = sh.LineString(route['points'])
    links[key] = line
    assert route['width']==1.8 and line.is_simple and boundary.contains(line.buffer(.9))
    if key==98029994:
        assert route['points']==original.tolist()
    elif key==40413708:
        assert route['points'][-3:]==original[-3:].tolist()
    shift = sh.hausdorff_distance(line,sh.LineString(original),densify=.02)
    assert shift<3.7
    clearance = line.distance(index.geometries[index.nearest(line)])
    assert clearance>1.15
    print(key,'length, maximum shift, minimum wall clearance (m)',
          np.round([line.length,shift,clearance],3))

ids = [9000000880,9100008801,9100008802]
points = (np.loadtxt('build/thame-points.csv',delimiter=',')[:,::-1]-origin)*[69060,-111260]
for key in ids:
    footprint = blocks[key]
    assert len(index.query(footprint,predicate='intersects'))==1
    assert len(np.unique(points[sh.contains_xy(footprint,*points.T)].round(1),axis=0))==1
    assert len(homes[str(key)]['runs'])==1 and roofs[str(key)]['kind']=='gable'

# Use pixel centres in the same local projection as the game. Compare the
# fitted meshes to the surface minus terrain. The fit also uses these rasters.
with rasterio.open('build/ground.tif') as dtm, rasterio.open('build/surface.tif') as dsm:
    assert dtm.transform==dsm.transform and dtm.crs.to_epsg()==27700
    location = origin+np.array([1225,39])/[69060,-111260]
    i,j = dtm.index(*Transformer.from_crs(4326,27700,always_xy=True).transform(*location))
    win = ((i-36,i+36),(j-36,j+36))
    yy,xx = np.mgrid[i-36:i+36,j-36:j+36]
    e,n = dtm.transform*(xx.ravel()+.5,yy.ravel()+.5)
    geo = Transformer.from_crs(27700,4326,always_xy=True).transform(e,n)
    xy = (np.column_stack(geo)-origin)*[69060,-111260]
    z = (dsm.read(1,window=win)-dtm.read(1,window=win)).ravel()

errors = []
for key in ids:
    sel = sh.contains_xy(blocks[key].buffer(-.75),*xy.T)
    dz = abs(mesh_height(xy[sel],roofs[str(key)])-z[sel])
    assert len(dz)>20 and np.isfinite(dz).all()
    errors.extend(dz)
print('Glenham interior samples, median and mean absolute errors (m)',
      len(errors),np.round([np.median(errors),np.mean(errors)],3))
path = links[98029994]
strip = sh.LineString([path.interpolate(9),path.interpolate(23)]).buffer(.55,cap_style='flat')
gap = z[sh.contains_xy(strip,*xy.T)]
print('Glenham path samples, above 4 m',len(gap),sum(gap>4))
assert np.median(errors)<.2 and np.mean(errors)<.3
assert len(gap)>=14 and sum(gap>4)<=2 and np.median(gap)<2


def views():
    from check_windows import height, read
    grid = np.array(survey['elevation']).reshape(-1,311)/100
    a,b = np.array(links[98029994].coords[:2])
    for name,eye,pitch,fov in [('path',a,.105,57),('back',np.array([1234.2,53.48]),.084,59)]:
        frame = read('build/glenham-'+name+'.png').astype(float)
        assert frame.shape==(3,800,1200)
        u = [1224.45,39.4]-eye
        u /= np.linalg.norm(u)
        right = u[::-1]*[-1,1]
        focal = 400/np.tan(np.deg2rad(fov/2))

        def colour(q,y):
            depth = (q-eye)@u
            rise = y-height(eye,grid)-1.72
            scale = focal/(depth*np.cos(pitch)+rise*np.sin(pitch))
            x = int(600+scale*((q-eye)@right))
            row = int(400-scale*(rise*np.cos(pitch)-depth*np.sin(pitch)))
            assert 2<x<1197 and 2<row<797
            return frame[:,row-2:row+3,x-2:x+3].mean(axis=(1,2))

        strip = np.array([links[98029994].interpolate(t).coords[0] for t in np.linspace(10,22,25)])
        red,green,blue = np.array([colour(p,height(p,grid)+.04) for p in strip]).T
        visible = (abs(red-green)<19)&(abs(blue-green)<25)&(green>47)
        print(name,'visible path stations',visible.sum(),'of',len(strip))
        assert visible.sum()>=22
        if name=='back':
            for key in ids[:2]:
                pts = np.array(blocks[key].exterior.coords[:-1])
                centre = pts.mean(axis=0)
                c,d = pts[2:4]
                # RearWalls.swift puts the bedroom window on one side of the
                # wall and the frosted bathroom window on the other.
                plot = np.linalg.norm(d-c)
                along = (d-c)/plot
                if np.array([-along[1],along[0]])@((c+d)/2-centre) < 0:
                    along = -along
                hand = 1 if key%2==0 else -1
                side = hand*plot*(.25 if plot>5.4 else .23)
                ground = height(centre,grid)
                base = height((c+d)/2,grid)+.065
                top = min(ground+roofs[str(key)]['base']-.29,
                          (ground+roofs[str(key)]['base']+base)*.5+2.13)
                wide = min(1.5,plot*.32)
                for room,x,drop,shift in [('bedroom',-side,.78,wide/4),('bathroom',side,.48,0)]:
                    glass = colour((c+d)/2+along*x+right*shift,top-drop)
                    print(key,room,'upper glass',glass.round(1))
                    assert glass[2]>glass[0]+5, (key,room,glass)


views()
