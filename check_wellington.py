"""Audit the nine Wellington Street cottages after --test --render."""
import json
import numpy as np
import rasterio
import shapefile
import shapely as sh
from national_grid import registration
from check_windows import read

town=json.load(open('town.json'))
survey=json.load(open('survey.json'))
lon,lat=town['origin']
tx=registration()
east,north=tx.transform(lon,lat)
layer='build/os.zip/OS OpenMap Local (ESRI Shape File) SP/data/SP_Building.shp'
with shapefile.Reader(layer) as source:
    bounds=(east+100,north-70,east+240,north+80)
    record,=[r for r in source.iterShapeRecords(bbox=bounds)
             if r.record['ID']=='7C01A8E2-8906-4F3E-B9F9-B3EBD5B699A1']
    a,b=tx.transform(*np.array(record.shape.points).T,direction='INVERSE')
    outline=np.column_stack(((a-lon)*69060,(lat-b)*111260))
ref=sh.Polygon(outline)
plans=[sh.Polygon(p) for p in json.load(open('build/wellington-plans.json'))]
assert len(plans)==2
model=sh.union_all(plans,grid_size=.00001)
print('Mapped, modelled and shared area',ref.area,model.area,ref.intersection(model).area)
assert model.geom_type=='Polygon' and model.is_valid and model.intersection(ref).area>ref.area*.89
assert sh.Polygon(town['boundary']).contains(model)
old=[sh.Polygon(b['points']).buffer(0) for b in town['buildings']+survey['buildings']]
assert min(sh.distance(old,model))>2
assert not sh.contains_xy(model,*np.asarray(survey['trees'])[:,:2].T).any()
uprn=(np.loadtxt('build/thame-points.csv',delimiter=',')[:,::-1]-[lon,lat])*[69060,-111260]
points=np.unique(uprn[sh.contains_xy(ref,*uprn.T)],axis=0)
print('Property points by ridge',[int(sh.contains_xy(p,*points.T).sum()) for p in plans])
assert [sh.contains_xy(p,*points.T).sum() for p in plans]==[6,3]
origin=outline[0]
u=outline[1]-origin
u/=np.linalg.norm(u)
n=u[::-1]*[-1,1]
def at(x,d):
    return origin+x*u+d*n
# Follow the walking test around the street lamp at station 4.01.
line=sh.LineString([at(.5,6.95),at(2.01,6.982),at(4.01,7.554),at(6.01,7.086),
                    at(22.8,7.52),at(36.7,6.62)])
assert line.distance(sh.Point(at(4.01,6.854)))>.55
streets=json.load(open('streets.json'))
for layer in ['walk','road']:
    faces=np.array(streets[layer])
    surface=sh.union_all(sh.polygons(faces[np.linalg.norm(faces[:,0]-origin,axis=1)<85]))
    print(layer,'shared area',model.intersection(surface).area,'clearance',model.distance(surface))
    if layer=='road':
        assert model.distance(surface)>1.05
        lines=[sh.LineString(row) for row in json.load(open('build/wellington-lines.json'))]
        assert len(lines)==2 and .116<lines[0].distance(lines[1])<.12
        for stripe,offset in zip(lines,[.135,.253]):
            assert surface.covers(stripe.buffer(.0325,cap_style='flat'))
            assert 17.97<stripe.length<18.01
            samples=sh.line_interpolate_point(stripe,np.linspace(0,stripe.length,150))
            errors=abs(sh.distance(samples,surface.boundary)-offset)
            print('Maximum kerb offset error (mm)',round(1000*errors.max(),2))
            assert errors.max()<.004
    else:
        assert model.intersection(surface).area<.001 and surface.covers(line.buffer(.36))

with rasterio.open('build/surface.tif') as dsm:
    i,j=dsm.index(east+145,north+65)
    z=dsm.read(1,window=rasterio.windows.Window(j,i,85,85))
    rr,cc=np.indices(z.shape)
    a,b=tx.transform(dsm.transform.c+cc+j+.5,dsm.transform.f-rr-i-.5,direction='INVERSE')
xy=np.stack(((a-lon)*69060,(lat-b)*111260),axis=-1)
grid=np.array(survey['elevation']).reshape(-1,311)/100
roofs=json.load(open('build/wellington-roofs.json'))
assert len(roofs)==len(plans)

def compare(area,triangles):
    mask=sh.contains_xy(area,*xy.transpose(2,0,1))
    points=xy[mask]
    predicted=np.full(len(points),-np.inf)
    for tri in triangles:
        base=tri[:,[0,2]]
        s,t=np.linalg.solve((base[1:]-base[0]).T,(points-base[0]).T)
        inside=(s>=0)&(t>=0)&(s+t<=1)
        y=(1-s-t)*tri[0,1]+s*tri[1,1]+t*tri[2,1]
        predicted[inside]=np.maximum(predicted[inside],y[inside])
    assert np.isfinite(predicted).all()
    return abs(predicted-z[mask])

triangles=np.concatenate(roofs).reshape((-1,3,3))
triangles[:,:,1]+=grid[110,155]
area=model.buffer(-.65)
all_errors=compare(area,triangles)
print('All new roof samples',len(all_errors),np.percentile(all_errors,[50,90]).round(2))
for k,p in enumerate(plans):
    errors=compare(p.buffer(-.65),triangles)
    if len(errors):print(k,len(errors),np.percentile(errors,[50,90]).round(2))
assert len(all_errors)>175 and np.median(all_errors)<.14 and np.percentile(all_errors,90)<.39
# The nearby roof has a different ground datum. Use the same LiDAR
# cells for the previous flat model and the fitted gable.
neighbour=next(b for b in survey['buildings'] if b['id']==9000001052)
# The two short faces each have one ground-floor door. Only the upper
# windows on these faces register a reflection capture.
captures=json.load(open("Streetscape.json"))
assert {f"street/9000001052/{index}" for index in range(4)}.issubset(captures)
west=np.array(json.load(open('build/wellington-west-roof.json')))
west[:,:,1]+=grid[110,155]
outline_west=sh.Polygon(neighbour['points'])
assert sh.union_all(sh.polygons(west[:,:,[0,2]])).symmetric_difference(outline_west).area<.001
sample=outline_west.buffer(-.85)
errors=compare(sample,west)
baseline=west.copy()
baseline[:,:,1]=west[:,:,1].min()-5.09+6.684
flat=compare(sample,baseline)
print('West roof samples',len(errors),'old and new median, p90',np.percentile(flat,[50,90]).round(2),
      np.percentile(errors,[50,90]).round(2))
assert len(errors)>120 and np.median(errors)<min(.42,np.median(flat))
assert np.percentile(errors,90)<min(1.7,np.percentile(flat,90))

# Detect a silver plate, a brass plate and the low black plate on the slate door. Compare
# horizontal centres only, since the ironwork varies with door type.
frame=read('build/wellington-photo.png')
assert frame.shape==(3,922,1380)
red,green,blue=frame.astype(float)
brass=(red>140)&(green>125)&(green-blue>25)&(red-green<51)
centres=[]
silver=(green>165)&(blue>152)&(np.abs(red-blue)<34)
for x,mask,low,high in [(168,silver,701,712),(386,brass,713,729)]:
    rows,cols=np.where(mask[low:high,2*x-40:2*x+40])
    assert len(cols)>55
    centres.append(x-20+np.median(cols)/2)
rows,cols=np.where(green[762:790,936:990]<48)
assert len(cols)>175 and np.bincount(rows).max()>25
centres.append((936+np.median(cols))/2)
print('Door centres in reference pixels',np.round(centres,1))
assert np.max(np.abs(np.array(centres)-[168,386,473]))<12

# Blue-grey glazing separates the upper sashes from the red brick and
# cream paint. Work in a search window around each reference position.
lights=[]
for x,y in [(207,225),(347,213),(518,204)]:
    region=np.s_[2*y-34:2*y+34,2*x-100:2*x+100]
    row,col=np.where((blue[region]>red[region]+5)&(blue[region]<170)&(blue[region]>42))
    assert len(col)>1700
    lights.append(x-50+np.median(col)/2)
print('Upper sash centres in reference pixels',np.round(lights,1))
assert np.max(np.abs(np.array(lights)-[207,347,518]))<12


# Resolve both stripes separately, allowing chipped paint. The warm kerb
# immediately above them has less chroma than the ochre road paint.
for x in [150,500,900,1180]:
    profile=np.median((red-blue)[820:,x-14:x+14],axis=1)
    peaks=np.where((profile[1:-1]>38)&(profile[1:-1]>profile[:-2])&
                   (profile[1:-1]>=profile[2:]))[0]+1
    print('Road stripes at',x,peaks+820)
    assert len(peaks)==2 and 3<=np.diff(peaks)[0]<=7
    assert min(profile[peaks[0]:peaks[1]])<25

# Compare terracotta pot tops to the western photo at its original width.
# Keep the searches above the roof covering and report both axes. Perspective
# and the guessed stack depth make this less certain than the frontage fit.
scale=frame.shape[2]/800
pots=(red-blue>30)&(red>90)&(red-green>13)
for x,y,width in [(150,163,32),(214,147,60),(380,85,47),(704,20,57)]:
    left,right=int((x-width)*scale),int((x+width)*scale)
    patch=pots[:int((y+45)*scale),left:right]
    hits=np.where(patch.sum(1)>4*scale)[0]
    assert len(hits)>0
    top=hits[0]
    cols=np.where(patch[top:top+int(21*scale)])[1]
    dx=(left+np.median(cols))/scale-x
    dy=top/scale-y
    print('Pot offsets from',x,y,'in 800 px image',round(dx,1),round(dy,1))
    assert abs(dx)<45 and abs(dy)<25

# The thin horizontal booms should be readable against the sky, including
# between the directors. Test the silhouettes separately from ray contacts.
for x,y,width in [(358,85,40),(611,46,34)]:
    sky=green[int((y-9)*scale):int((y+6)*scale),int(x*scale):int((x+width)*scale)]
    visible=np.mean(sky.min(axis=0)<140)
    print('Aerial span visible at',x,round(visible,3))
    assert visible>.9

# Distinguish the three new details from the old generic cottage template.
def crop(left,right,top,bottom):
    return green[int(top*scale):int(bottom*scale),int(left*scale):int(right*scale)]

rail=crop(380,421,232,237).mean()-crop(380,421,244,249).mean()
rim=(crop(546,567,359,379)>116).sum()
blind=crop(630,649,340,382).mean(axis=1)
slats=np.where((blind[1:-1]>blind[:-2])&(blind[1:-1]>blind[2:])&(blind[1:-1]>125))[0]
print('Casement rail contrast, diamond border pixels, slats',round(rail,1),rim,len(slats))
assert rail>45 and rim>150 and crop(552,560,365,371).mean()<65
assert len(slats)==12 and np.all((np.diff(slats)>=4)&(np.diff(slats)<=7))

# Four columns on each storey of the first cottage, with three internal
# bars. Sample between the horizontal rails, clear of the white jambs.
for top,left in [(411,376),(597,412)]:
    profile=green[top:top+10,left:left+58].mean(0)
    bars=np.flatnonzero(profile>175)
    groups=np.split(bars,np.where(np.diff(bars)>1)[0]+1)
    centres=[round(np.mean(g),1) for g in groups if len(g)]
    print('Sash bars at row',top,centres)
    assert len(centres)==3 and np.allclose(centres,[12,30,49],atol=3)

# The small lights flank a solid mullion above the silver knocker.
for left in [310,336]:
    assert green[610:622,left:left+13].mean()>150
assert green[610:622,326:333].mean()<75
assert np.sum(green[637:653,321:333]>130)>25
assert np.sum(green[682:701,335:351]>145)>55

# Compare door centres in the second, oblique photo. The dark entrances
# have a continuous silhouette. On the fourth, measure the two banks of
# glass inside the white stile and exclude the darker brick reveals.
_,wide,_=read('build/wellington-doors.png').astype(float)
assert wide.shape==(768,1024)
offsets=[]
for x,y,width,threshold in [(74,400,72,75),(579,400,54,89),(683,400,44,145),(938,377,20,160)]:
    profile=np.median(wide[y-23:y+23,x-width:x+width],axis=0)
    dark=np.flatnonzero(profile<threshold)+x-width
    groups=[a for a in np.split(dark,np.flatnonzero(np.diff(dark)>1)+1) if len(a)>5]
    assert len(groups)==(2 if x==938 else 1)
    assert sum(map(len,groups))>width*0.85
    offsets.append((groups[0][0]+groups[-1][-1])/2-x)
print('Door offsets in second photograph (px)',np.array(offsets))
assert np.max(np.abs(offsets))<=12
for left in [931,945]:
    profile=wide[344:406,left:left+4].mean(1)
    rails=np.flatnonzero(profile>185)
    groups=np.split(rails,np.flatnonzero(np.diff(rails)>1)+1)
    assert len(groups)==2 and all(len(a) for a in groups)
    assert np.allclose([np.mean(a) for a in groups],[20,41],atol=2)
