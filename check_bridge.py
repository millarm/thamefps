"""Compare each Phoenix Trail crossing with mapping, lidar and the rendered portal."""
import json
from pathlib import Path
import xml.etree.ElementTree as ET

import numpy as np
from pyproj import Transformer
import rasterio
from scipy.ndimage import map_coordinates
from shapely.geometry import LineString, Point, Polygon

from check_windows import height, read

town=json.loads(Path('town.json').read_text())
origin=np.array(town['origin'])
ground=np.array(json.loads(Path('survey.json').read_text())['elevation']).reshape(-1,311)/100
osm=ET.parse('thame.osm')
nodes={n.get('id'):[float(n.get('lon')),float(n.get('lat'))] for n in osm.findall('node')}


def way(key,tag,value):
    w=osm.find(f"way[@id='{key}']")
    assert w.find(f"tag[@k='{tag}']").get('v')==value
    ll=np.array([nodes[n.get('ref')] for n in w.findall('nd')])
    return LineString(np.round((ll-origin)*[69060,-111260],2))


transform=Transformer.from_crs(4326,27700,always_xy=True)


def returns(name,xy):
    lon,lat=(xy/[69060,-111260]+origin).T
    e,n=transform.transform(lon,lat)
    with rasterio.open('build/'+name+'.tif') as src:
        assert src.crs.to_epsg()==27700
        x,y=~src.transform*(e,n)
        return map_coordinates(src.read(1),[y-.5,x-.5],order=1)


def check_bridge(name, *, bridge_id, path_id, path_type, crossing, corner, level,
                 camera, fov, pitch, portal, middle, radius, spring, rise):
    patch=np.array(json.loads(Path(name+'.json').read_text())).reshape(121,141)/2000
    road=way(bridge_id,'bridge','yes')
    rail=way(40467390,'name','Phoenix Trail')
    connector=way(path_id,'highway',path_type)
    centre=road.intersection(rail)
    assert centre.distance(Point(crossing))<1e-6
    assert Polygon(town['boundary']).contains(centre.buffer(25))
    route=next(r for r in town['roads'] if r['points'][0]==list(connector.coords[0]) and r['width']==1.8)
    assert route['points'][-1]==list(connector.coords[-1]) and rail.distance(Point(route['points'][-1]))<1e-6
    for j,i in np.ndindex(patch.shape):
        if i in (0,140) or j in (0,120):
            p=np.array(corner)+np.array([i,j])*.5
            assert abs(height(p,ground)-patch[j,i])<.00026

    q=np.array([road.interpolate(t,normalized=True).coords[0] for t in np.linspace(.02,.98,39)])
    # Ignore tall vehicle returns on the road in the DSM.
    deck=returns('surface',q)
    valid=(deck>np.floor(level))&(deck<np.floor(level)+.8)
    print('All road sample median',np.median(deck))
    assert abs(np.median(deck)-level)<.18
    print('Road centreline returns in deck band',valid.sum(),'of',len(q),'median height',np.median(deck[valid]))
    assert valid.sum()>20 and abs(np.median(deck[valid])-level)<.15
    along=rail.project(centre)
    q=np.array([rail.interpolate(along+t).coords[0] for t in np.linspace(-19,19,77)])
    z=returns('ground',q)
    model=map_coordinates(patch,((q-corner)*2).T[::-1],order=1)
    err=abs(model-z)
    print('Trail median, p90, max absolute error (m)',np.round(np.percentile(err,[50,90,100]),3))
    print('Terrain before / after at crossing, deck (m ODN)',height(np.array(centre.coords[0]),ground),model[38],level)
    assert err.mean()<.12 and err.max()<.35 and 6<level-model[38]<6.5

    # Compare the curved intrados to its projected daylight silhouette. The
    # southwest camera sees the full crown of the arch above the path.
    image=read(f'build/{name}-west.png').astype(float)
    eye=np.array(camera)
    forward=np.round(crossing,2)-eye
    forward/=np.linalg.norm(forward)
    right=forward[::-1]*[-1,1]
    focal=400/np.tan(np.deg2rad(fov/2))
    eye_y=map_coordinates(patch,((eye-corner)*2)[::-1,None],order=1)[0]+1.72
    u=np.diff(np.asarray(road.coords),axis=0)[0]/road.length
    v=np.array(rail.interpolate(along-1).coords[0])-np.array(rail.interpolate(along+1).coords[0])
    v/=v@np.array([u[1],-u[0]])


    def colour(p,h):
        d=(p-eye)@forward
        dy=h-eye_y
        scale=focal/(d*np.cos(pitch)+dy*np.sin(pitch))
        x=round(600+scale*((p-eye)@right))
        y=round(400-scale*(dy*np.cos(pitch)-d*np.sin(pitch)))
        assert 3<x<1197 and 3<y<797
        return image[:,y-3:y+4,x-3:x+4].mean(axis=(1,2))


    sample=[]
    for angle in np.linspace(.62,np.pi-.62,31):
        p=np.array(centre.coords[0])-portal*v+(middle-radius*np.cos(angle))*u
        h=spring+rise*np.sin(angle)
        sample.append([colour(p,h+.56),colour(p,h-.19)])
    outer,inner=np.array(sample).transpose(1,0,2)
    print('West portal median brick and lining RGB',np.median(outer,axis=0),np.median(inner,axis=0))
    detected=(outer[:,0]-outer[:,1]>18)&(outer[:,0]-inner[:,0]>25)
    print('West portal brick-to-lining transitions',detected.sum(),'of',len(detected))
    assert detected.sum()>=27
