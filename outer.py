"""Rooftop solar, overhead lines, hedges and low outbuildings away from the High Street.

Reads the thame.osm extract and the Environment Agency rasters used by survey.py.
Writes outer.json, a derived OpenStreetMap database (ODbL 1.0)."""
import json, math
import xml.etree.ElementTree as E
import numpy as np, rasterio, shapely as sh
from national_grid import registration
import positions
from solar_sites import recover

town=json.load(open('town.json'));survey=json.load(open('survey.json'));roofs=json.load(open('roofs.json'))
lon,lat=town['origin'];grid=registration(legacy=True)
bound=sh.Polygon(town['boundary']).buffer(0)
root=E.parse('thame.osm').getroot()
tags=lambda e:{t.get('k'):t.get('v') for t in e.findall('tag')}
at={n.get('id'):(round((float(n.get('lon'))-lon)*69060,2),round((lat-float(n.get('lat')))*111260,2)) for n in root.findall('node')}
with rasterio.open('build/ground.tif') as g, rasterio.open('build/first.tif') as f:
    rise=f.read(1)-g.read(1)
def height(x,y):
    a,b=grid.transform(lon+np.asarray(x)/69060,lat-np.asarray(y)/111260)
    return rise[(207100-b).astype(int),(a-469000).astype(int)]

solar=[];unknown=0
for n in root.findall('node'):
    t=tags(n)
    if t.get('generator:source')!='solar' or t.get('location')!='roof' or not bound.contains(sh.Point(at[n.get('id')])):continue
    count=t.get('generator:solar:modules','')
    if not count.isdigit():unknown+=1
    # Ten is the usual domestic array where the count is not mapped.
    solar.append([*at[n.get('id')],float(t.get('direction','180')),int(count) if count.isdigit() else 10])

# Arrays were mapped on the same images as the roofs. Where positions.py moved
# the building, add its offset so that the array stays on the roof.
moves=positions.shifts()
outlines=[(b['id'],sh.Polygon(b['points']).buffer(0)) for b in positions.mapped(town)]
houses=sh.STRtree([p for _,p in outlines])
for row in solar:
    k=houses.query_nearest(sh.Point(row[:2]),max_distance=3.5,all_matches=False)
    if len(k) and outlines[k[0]][0] in moves:row.extend(moves[outlines[k[0]][0]])

near=bound.buffer(180);field=bound.buffer(40)
lines=[]
for w in root.findall('way'):
    t=tags(w)
    if t.get('power')!='minor_line':continue
    p=[at[n.get('ref')] for n in w.findall('nd')]
    if any(near.contains(sh.Point(q)) for q in p):lines.append(p)

# Hedge plants follow mapped centrelines. The first return sets each height.
# Leave a gap where the survey shows open ground or a modelled tree crown.
crowns=sh.STRtree([sh.Point(x,y).buffer(max(1,r*0.75)) for (x,y),r in
    [((t[0],t[1]),t[3]) for t in json.load(open('woodland.json'))]+
    [((t[0],t[1]),survey['radii'][i]) for i,t in enumerate(survey['trees'])]])
blocked=sh.STRtree([sh.Polygon(b['points']).buffer(0.7) for b in town['buildings']+survey['buildings']]+
                   [sh.LineString(r['points']).buffer(r['width']/2+0.6) for r in town['roads']])
ways=[[at[n.get('ref')] for n in w.findall('nd')] for w in root.findall('way') if tags(w).get('barrier')=='hedge']
# Clipped hedges round the bowling green stand clear of the mapped turf.
green=[[(832.8,398.5),(815,433)],[(818,436.5),(851,454)],[(834,397),(853,407)]]
hedge=[]
for source in ways+green:
    line=sh.LineString(source)
    if not line.intersects(near):continue
    for s in np.arange(0.4,line.length,0.82):
        p=line.interpolate(s);q=line.interpolate(min(line.length,s+0.1));o=line.interpolate(max(0,s-0.1))
        if not field.contains(p) or len(crowns.query(p,'intersects')) or len(blocked.query(p,'intersects')):continue
        x,y=np.meshgrid([-1,0,1],[-1,0,1]);h=float(height(p.x+x,p.y+y).max())
        if h<0.6:continue
        h=min(h,2.4);d=math.dist((q.x,q.y),(o.x,o.y))
        hedge.append([round(p.x,2),round(p.y,2),round(h,2),round(min(0.75,0.35+h*0.18),2),round((q.x-o.x)/d,4),round((q.y-o.y)/d,4)])

# OSM outlines without a height default to two storeys. Lower those whose
# whole surface is consistent with a shed, garage or other single storey.
low=[]
for b in town['buildings']:
    r=roofs.get(str(b['id']))
    if not r or r['kind']!='estimated' or b['name']:continue
    p=sh.Polygon(b['points']).buffer(0)
    if p.area>150:continue
    x,y=np.meshgrid(np.arange(p.bounds[0],p.bounds[2],.5),np.arange(p.bounds[1],p.bounds[3],.5))
    k=sh.contains_xy(p,x,y);h=height(x[k],y[k]);top=float(np.percentile(h,90))
    if 1.5<top<3.6:low.append([b['id'],round(max(2.05,min(top,2.6)),2)])
json.dump(dict(solar=solar,sites=recover(town,survey,solar),lines=lines,hedge=hedge,low=low,
    attribution='© OpenStreetMap contributors, ODbL 1.0. Contains OS data © Crown copyright and database right 2026. Contains Environment Agency data © 2022.'),
    open('outer.json','w'),separators=(',',':'),ensure_ascii=False)
print(len(solar),'arrays,',sum(s[3] for s in solar),'modules,',unknown,'without a count;',len(lines),'lines,',
      sum(map(len,lines)),'poles;',len(hedge),'hedge plants;',len(low),'outbuildings',low)
