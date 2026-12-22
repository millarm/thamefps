"""Check mini-roundabout approaches, the shipped paint geometry and Metal renders."""
import argparse
import json
import xml.etree.ElementTree as ET

import numpy as np
from PIL import Image
from scipy import ndimage as ndi
import shapely as sh


def approaches():
    streets=json.load(open('streets.json'))
    town=json.load(open('town.json'))
    root=ET.parse('thame.osm')
    lon,lat=town['origin']
    xy={int(n.get('id')):np.array([(float(n.get('lon'))-lon)*69060,
                                     (lat-float(n.get('lat')))*111260]) for n in root.findall('node')}
    incoming=[]
    for way in root.findall('way'):
        tags={t.get('k'):t.get('v') for t in way.findall('tag')}
        if tags.get('highway') not in ('residential','service','tertiary','secondary'):continue
        nodes=[int(n.get('ref')) for n in way.findall('nd')]
        for j,node in enumerate(nodes):
            if node not in streets['source']:continue
            for step,excluded in [(1,'yes'),(-1,'-1')]:
                if tags.get('oneway')==excluded or not 0<=j+step<len(nodes):continue
                arm=sh.LineString([xy[k] for k in nodes[j::step]])
                incoming.append((node,arm))
    assert len(incoming)==len(streets['miniSigns'])==22
    road=sh.STRtree(sh.polygons(streets['road']))
    lamp=sh.STRtree(sh.points([l['p'] for l in json.load(open('lamps.json'))]))
    boundary=sh.Polygon(town['boundary'])
    kerb=[]
    lead=[]
    blocks=0
    for sign in streets['miniSigns']:
        node=sign['node']
        p=np.array(sign['post'])
        n=np.array(sign['facing'])
        assert abs(np.linalg.norm(n)-1)<1e-5
        # Match the transverse paint to an arm, then test the post against
        # the local road tangent. Some approaches bend sharply after 5 m.
        line=sh.Point(sign['marks'][0][0])
        matches=[(b,arm) for b,arm in incoming if b==node and arm.distance(line)<.12]
        assert len(matches)==1,(node,matches)
        pair=matches[0]
        incoming.remove(pair)
        arm=pair[1]
        post=sh.Point(p)
        t=arm.project(post)
        segment=np.subtract(arm.interpolate(t+2.5).coords[0],arm.interpolate(t-2.5).coords[0])
        assert n@segment/np.linalg.norm(segment)>.95
        left=n[::-1]*[-1,1]
        assert np.subtract(p,arm.interpolate(t).coords[0])@left>1.8
        lead.append(t-arm.project(line))
        for refuge in streets['refuges']:
            axis=np.array(refuge['axis'])
            axis/=np.linalg.norm(axis)
            delta=p-refuge['centre']
            if np.linalg.norm(delta)<7:assert abs(delta@axis)>2.3
        assert boundary.contains(post)
        kerb.append(post.distance(road.geometries[road.nearest(post)]))
        assert post.distance(lamp.geometries[lamp.nearest(post)])>1.15
        last=None
        assert len(sign['marks'])>=2
        for a,b in np.array(sign['marks']):
            across=b-a
            assert across@left>.64 and abs(np.linalg.norm(across)-.7)<.0002
            if last is not None:
                assert abs(np.linalg.norm(a-last)-.30)<.0002
            last=b
            half=across[::-1]*[1,-1]*.25/.7
            paint=sh.Polygon([a-half,b-half,b+half,a+half])
            asphalt=sh.union_all(road.geometries.take(road.query(paint)))
            assert paint.difference(asphalt).area<1e-7
            for refuge in streets['refuges']:
                axis=np.array(refuge['axis'])
                axis/=np.linalg.norm(axis)
                for side in (-1,1):
                    bollard=sh.Point(refuge['centre']+axis*(1.85*side))
                    assert paint.distance(bollard)>.82
            blocks+=1
    assert not incoming
    print('Verified',blocks,'complete blocks on 22 incoming arms at seven mini-roundabouts')
    print('Setback from asphalt, m',np.round([min(kerb),max(kerb)],3))
    print('Post to line along road, m',np.round([min(lead),max(lead)],3))
    assert min(kerb)>.32 and max(kerb)<.65


def arrows(frame,render=False):
    # Compare in disc coordinates to remove the scale and the foreshortening
    # of the camera looking up at the plate from player eye height.
    r,g,b=np.asarray(Image.open(frame).convert('RGB'),float).transpose(2,0,1)
    if render:
        assert r.shape==(800,1200)
        r,b=r[300:500,500:700],b[300:500,500:700]
    blue=(r<80)&(b-r>65)
    labels,_=ndi.label(blue)
    y,x=np.nonzero(labels==np.bincount(labels.ravel())[1:].argmax()+1)
    if render:
        assert 128<np.ptp(x)<146 and 122<np.ptp(y)<140
    v,u=np.mgrid[-1:1:250j,-1:1:250j]
    cols=x.min()+(1+u)*np.ptp(x)*.5
    rows=y.min()+(1+v)*np.ptp(y)*.5
    sample=ndi.map_coordinates(b-r,[rows,cols],order=1)
    return (sample<44)&(u**2+v**2<.87**2)


def images(reference):
    # From the fixed oblique overhead camera, each progressively closer
    # arm has three distinct paint rectangles and a larger projected area.
    overhead=np.asarray(Image.open('build/cornmarket-mini.png').convert('RGB'))
    groups=[]
    for x,y,w,h in [(542,282,72,43),(749,388,51,70),(489,551,101,39)]:
        crop=overhead[y:y+h,x:x+w]
        labels,_=ndi.label(crop.min(axis=2)>175)
        area=np.bincount(labels.ravel())[1:]
        blocks=area[area>60]
        assert len(blocks)==3
        groups.append(int(np.median(blocks)))
    print('Median block areas in Cornmarket render',groups)
    assert 95<groups[0]<160<groups[1]<250<groups[2]<365
    game=arrows('build/mini-face.png',True)
    labels,_=ndi.label(game)
    sizes=np.bincount(labels.ravel())[1:]
    ids=np.flatnonzero(sizes>1500)+1
    assert len(ids)==3
    centres=np.array(ndi.center_of_mass(game,labels,ids))[:,::-1]
    expected=np.array([[194,96],[65,79],[115,199]])
    offsets=np.linalg.norm(centres[:,None]-expected,axis=2).min(axis=0)
    print('Arrow centre errors at 250 px diameter',offsets.round(2))
    assert offsets.max()<6
    if reference:
        ref=arrows(reference)
        overlap=(ref&game).sum()/(ref|game).sum()
        print('Arrow mask intersection over union',round(overlap,3))
        assert overlap>.74
    back=np.asarray(Image.open('build/mini-back.png').convert('RGB'),float)[336:377,576:624]
    assert np.mean(back[:,:,2]-back[:,:,0])<24


if __name__=='__main__':
    parser=argparse.ArgumentParser()
    parser.add_argument('--plate',help='optional diagram 611.1 crop from the DfT manual')
    args=parser.parse_args()
    approaches()
    images(args.plate)
