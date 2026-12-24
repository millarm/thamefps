"""Estimate house bays along straight, street-facing residential walls.

Inputs are the town, survey, OSM building tags and the coordinate
columns of OS Open UPRN. No record keys or street numbers go into the game.
"""
from collections import Counter, defaultdict
import glob
import json
import re
from pathlib import Path
import marston
import area_doors
import lea_dormers
import old_rows
import lost_houses
import weldon
import arnold
import blake
import xml.etree.ElementTree as ET
import numpy as np
import shapely as sh

town=json.load(open('town.json'))
survey=json.load(open('survey.json'))
lon,lat=town['origin']
pts=(np.loadtxt('build/thame-points.csv',delimiter=',')[:,::-1]-[lon,lat])*[69060,-111260]
buildings=town['buildings']+survey['buildings']
polys=[sh.Polygon(b['points']).buffer(0) for b in buildings]
yards={int(k) for k in json.loads(Path('yard_garages.json').read_text())}
# Industrial units and offices, drawn by Works.swift.
yards|={int(k) for k in json.loads(Path('works.json').read_text())}
# The end of a block of flats, which has no door of its own.
yards.add(9610000009)
# Buildings with their own models on Upper High Street.
yards|={int(k) for k in re.findall(r'^        (\d{10}):',Path('UpperNorth.swift').read_text(),re.M)}
bt=sh.STRtree(polys)
ids,indices=bt.query(sh.points(pts),predicate='within')
homes=defaultdict(list)
unique=Counter(ids)
for i,k in zip(ids,indices):
    if unique[i]==1:homes[k].append(pts[i])
# The map gives the addresses of these houses to the garages beside them.
for k,b in enumerate(buildings):
    if lost_houses.FIRST<=b['id']<lost_houses.FIRST+1000 and not homes.get(k):
        homes[k]=[np.array(polys[k].centroid.coords[0])]
data=ET.parse('thame.osm')
tags={int(w.get('id')):{t.get('k'):t.get('v') for t in w.findall('tag')} for w in data.findall('way') if w.find("tag[@k='building']") is not None}
roads=[r for r in town['roads'] if r['width']>=3.5]
lines=[sh.LineString(r['points']) for r in roads]
rt=sh.STRtree(lines)
boundary=sh.Polygon(town['boundary']).buffer(0)
plans={}
names={}
for k,group in homes.items():
    b=buildings[k]
    key=b['id']
    tag=tags.get(key,{})
    if (key in yards or key==9000000824 or old_rows.garage(key) or b.get('low') or key in town['industrial'] or b['name'] or tag.get('building','yes') not in
        ('yes','house','residential','terrace','detached','semidetached_house') or
        {'shop','amenity','office','tourism','industrial','healthcare'}.intersection(tag)):continue
    if str(key) not in survey['roofs']:continue
    h,peak=survey['roofs'][str(key)]
    poly=polys[k]
    if not 2.19<h<8.5 or not 3.65<peak<11 or not 27<poly.area<740:continue
    if not boundary.contains(poly) or poly.distance(sh.Point(0,0))<218:continue
    corners=np.array(b['points'])
    if sh.is_ccw(sh.LinearRing(corners)):corners=corners[::-1]
    # Merge coincident address points such as flats with a shared entrance.
    group=np.unique(np.round(group,1),axis=0)
    count=len(group)
    if count>14 or not 25<poly.area/count<210:continue
    options=[]
    for a,c in zip(corners,np.roll(corners,-1,axis=0)):
        length=np.linalg.norm(c-a)
        if not 3.35<length/count<15:continue
        u=(c-a)/length
        n=np.array([-u[1],u[0]])
        offsets=(group-a)@u
        depths=(a-group)@n
        if depths.min()<.3 or depths.max()>15:continue
        # Reject rows of flats, corner returns and address clusters mainly
        # perpendicular to the wall. Regularise noisy positions toward equal bays.
        pitch=length/count
        expected=(np.arange(count)+.5)*pitch
        residual=np.sort(offsets)-expected
        if max(abs(residual))>pitch*.61:continue
        if count>1 and (min(np.diff(np.sort(offsets)))<1.6 or np.ptp(depths)>5.5):continue
        mid=(a+c)*.5
        ray=sh.LineString([mid,mid+n*27])
        for i in rt.query(ray,predicate='intersects'):
            cross=lines[i].intersection(ray)
            d=cross.distance(sh.Point(mid))
            if d<roads[i]['width']*.45 or d>26:continue
            road=lines[i]
            at=road.project(sh.Point(mid+n*d))
            along=np.array(road.interpolate(min(at+3,road.length)).coords[0])-road.interpolate(max(at-3,0)).coords[0]
            align=abs(u@along)/max(.01,np.linalg.norm(along))
            if align<.58:continue
            approach=sh.LineString([mid+n*.12,mid+n*d])
            if len(bt.query(approach,predicate='intersects')):continue
            score=d+9*(1-align)+(0 if roads[i]['name'] else 5)+4*np.std(residual)/pitch
            options.append((score,a,c,i,d,residual))
    if not options:continue
    _,a,c,i,d,residual=min(options,key=lambda q:q[0])
    length=np.linalg.norm(c-a)
    u=(c-a)/length
    n=np.array([-u[1],u[0]])
    pitch=length/count
    # Interior bay divisions move by at most 18% of one nominal plot width.
    splits=np.arange(1,count)*pitch+np.clip((residual[1:]+residual[:-1])*.24,-pitch*.18,pitch*.18)
    if min(np.diff([0,*splits,length]))<3.12:continue
    name=roads[i]['name']
    style='brick'
    if name in ['Chinnor Road',"Queen's Road","King's Road",'Wellington Street','Park Street','East Street'] and pitch<6.45:
        style='cottage'
    elif old_rows.cottage(key):style='cottage'
    elif name=='Cromwell Avenue' or (np.mean(group[:,1]) < -200 and np.mean(group[:,0])>0):style='lea'
    elif np.mean(group[:,0]) < -630:style='vale'
    elif np.mean(group[:,1])>250:style='south'
    # Free run from each entrance to the road edge. Stop short of the
    # carriageway, omitting paths that would cut through another building.
    runs=[]
    drives=[]
    for j,(lo,hi) in enumerate(zip([0,*splits],[*splits,length])):
        sign=1 if (j+key)%2==0 else -1
        door=a+u*((lo+hi)/2+sign*min((hi-lo)*.263,2.4))
        path=sh.LineString([door+n*.09,door+n*19])
        road=lines[i].intersection(path)
        run=0
        drive=False
        if not road.is_empty:
            end=road.distance(sh.Point(door))-roads[i]['width']/2
            if 1.1<end<16:
                strip=sh.LineString([door+n*.09,door+n*end]).buffer(.52,cap_style='flat')
                if not len(bt.query(strip,predicate='intersects')):
                    run=round(end,2)
                    if style in ('south','vale','brick') and hi-lo>6.85 and end>6.8 and (key+j)%4!=2:
                        wide=sh.LineString([door+n*.09,door+n*end]).buffer(1.38,cap_style='flat')
                        drive=not len(bt.query(wide,predicate='intersects'))
        # This end wall on Maple Road has no door.
        if key==665449863:run,drive=0,False
        runs.append(run)
        drives.append(drive)
    plans[key]=dict(a=a.tolist(),b=c.tolist(),splits=splits.round(3).tolist(),style=style,runs=runs,drives=drives)
    names[key]=name
# A second, more tolerant pass for the remaining homes. Some face a footpath,
# some have address points on a wall or bunched together. Doors are then spaced
# evenly, so only the number of homes comes from the address points.
access=[r for r in town['roads'] if r['width']>=3.5 or not r.get('grass') and not r.get('parkWalk')]
tracks=[sh.LineString(r['points']) for r in access]
at_=sh.STRtree(tracks)
custom={int(k.replace('_','')) for f in glob.glob('*.swift') for k in re.findall(r'\b\d[\d_]{5,}\b',open(f).read())}
wider=sh.STRtree([p.buffer(1.5) for p in polys])
loose=defaultdict(list)
for i,k in zip(*wider.query(sh.points(pts),predicate='within')):
    if unique[i]<=1:loose[k].append(pts[i])
works=sh.STRtree([polys[k] for k,b in enumerate(buildings) if b['id'] in town['industrial']])
second=0
for k,group in loose.items():
    b=buildings[k]
    key=b['id']
    tag=tags.get(key,{})
    if (key in yards or key in plans or key in custom or old_rows.garage(key) or b.get('low') or key==9000000824 or key in town['industrial'] or b['name'] or tag.get('building','yes') not in
        ('yes','house','residential','terrace','detached','semidetached_house') or
        {'shop','amenity','office','tourism','industrial','healthcare'}.intersection(tag)):continue
    if str(key) not in survey['roofs']:continue
    h,peak=survey['roofs'][str(key)]
    poly=polys[k]
    # Terraces of tall houses can pass 11 m to the ridge.
    tall=12 if len(np.unique(np.round(group,1),axis=0))>=4 else 11
    if not 2.19<h<8.5 or not 3.65<peak<tall or not 36<poly.area<520:continue
    if not boundary.contains(poly) or poly.distance(sh.Point(0,0))<218:continue
    if len(works.query(poly.buffer(45),predicate='intersects')):continue
    corners=np.array(b['points'])
    if sh.is_ccw(sh.LinearRing(corners)):corners=corners[::-1]
    count=len(np.unique(np.round(group,1),axis=0))
    if count>14 or poly.area/count>190:continue
    options=[]
    for a,c in zip(corners,np.roll(corners,-1,axis=0)):
        length=np.linalg.norm(c-a)
        bays=min(count,int(length/4.1))
        if length<4.4 or length/bays>15:continue
        u=(c-a)/length
        n=np.array([-u[1],u[0]])
        mid=(a+c)*.5
        ray=sh.LineString([mid+n*.12,mid+n*30])
        for i in at_.query(ray,predicate='intersects'):
            d=tracks[i].intersection(ray).distance(sh.Point(mid))
            if d<max(1.2,access[i]['width']*.45):continue
            if len(bt.query(sh.LineString([mid+n*.12,mid+n*d]),predicate='intersects')):continue
            at=tracks[i].project(sh.Point(mid+n*d))
            along=np.array(tracks[i].interpolate(min(at+3,tracks[i].length)).coords[0])-tracks[i].interpolate(max(at-3,0)).coords[0]
            align=abs(u@along)/max(.01,np.linalg.norm(along))
            if align<.4:continue
            # Prefer a street, a wall that faces it, and room for every door.
            options.append((d+9*(1-align)+(0 if access[i]['width']>=3.5 else 5)+6*(count-bays),a,c,i,d,bays))
    if not options:continue
    _,a,c,i,d,bays=min(options,key=lambda q:q[0])
    length=np.linalg.norm(c-a)
    u=(c-a)/length
    n=np.array([-u[1],u[0]])
    splits=np.arange(1,bays)*length/bays
    centre=np.mean(group,axis=0)
    style='brick'
    if old_rows.cottage(key):style='cottage'
    elif centre[1]<-200 and centre[0]>0:style='lea'
    elif centre[0]<-630:style='vale'
    elif centre[1]>250:style='south'
    runs=[]
    for j,(lo,hi) in enumerate(zip([0,*splits],[*splits,length])):
        door=a+u*((lo+hi)/2+(1 if (j+key)%2==0 else -1)*min((hi-lo)*.263,2.4))
        meet=tracks[i].intersection(sh.LineString([door+n*.09,door+n*19]))
        run=0
        if not meet.is_empty:
            end=meet.distance(sh.Point(door))-access[i]['width']/2
            if 1.1<end<16 and not len(bt.query(sh.LineString([door+n*.09,door+n*end]).buffer(.52,cap_style='flat'),predicate='intersects')):
                run=round(end,2)
        runs.append(run)
    plans[key]=dict(a=a.tolist(),b=c.tolist(),splits=splits.round(3).tolist(),style=style,runs=runs,drives=[False]*bays)
    if access[i]['width']<3.5:plans[key]['footpath']=True
    names[key]=access[i]['name']
    second+=1
print('second pass',second)
# The end house is closer to the side street but shares the same projecting
# garage and approach orientation as its five neighbours on Cromwell Avenue.
for j in range(6):
    key=9000000813 if j==0 else 9100008130+2*j-1
    a,c=np.array(next(b['points'] for b in buildings if b['id']==key)[:2])
    width=np.linalg.norm(c-a)
    u=(c-a)/width
    n=u[::-1]*[-1,1]
    def run(x):
        start=a+u*x
        ray=sh.LineString([start,start+20*n])
        i,=[i for i in rt.query(ray,predicate='intersects') if roads[i]['name']=='Cromwell Avenue']
        return round(lines[i].intersection(ray).distance(sh.Point(start))-roads[i]['width']/2,2)
    # Use the same handedness as the entrance generator and keep the path
    # to the front door open alongside the projecting garage.
    door=width*(.5-.263)
    plans[key]=dict(a=a.tolist(),b=c.tolist(),splits=[],style='lea',runs=[run(door)],drives=[False],
                    garageRun=run(width-2.04))
    names[key]='Cromwell Avenue'
weldon.frontages(buildings,town['roads'],plans)
for key,*_ in weldon.houses:names[key]='Weldon Way'
marston.frontages(buildings,town['roads'],plans)
arnold.frontages(buildings,town["roads"],plans)
blake.frontages(buildings,town["roads"],plans)
for key in blake.houses:names[key]="Blake Way"
for key in (arnold.WEST,arnold.MIDDLE,arnold.EAST):names[key]="Arnold Way"
for _,key,_ in marston.sections():names[key]='Marston Road'
print(len(plans),'frontages,',sum(len(p['splits'])+1 for p in plans.values()),'bays')
print(Counter(p['style'] for p in plans.values()),Counter(len(p['splits'])+1 for p in plans.values()))
for name in ['Chinnor Road',"Queen's Road",'Cromwell Avenue','Maple Road','Windmill Road']:
    rows=[(k,len(v['splits'])+1) for k,v in plans.items() if names[k]==name]
    print(name,len(rows),sorted(rows,key=lambda s:-s[1])[:6])
lea_dormers.doors(plans,town['roads'])
area_doors.apply(plans,town,buildings)
with open('homes.json','w') as f:json.dump(plans,f,separators=(',',':'),sort_keys=True)
