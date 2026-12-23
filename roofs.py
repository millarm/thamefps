"""Fit roof planes to the EA surface and clip them to the OSM/OS polygons."""
from collections import Counter
import json
import broadwaters
import arnold
import blake
import old_rows
import standrews
import stock
import mapbox_earcut as ear
import numpy as np
from national_grid import registration
import rasterio
import shapely as sh

CUSTOM={220669954,97558663,1355446716}


def samples(poly, transform):
    # Work in the one-metre survey grid. Avoid mixed pixels near façades.
    x,y=np.array(poly.exterior.coords).T
    e,n=transform.transform(lon+x/69060,lat-y/111260)
    px,py=~grid*(e,n)
    inset=sh.Polygon(np.column_stack((px,py))).buffer(-0.74)
    if inset.is_empty:return None
    a,b,c,d=map(int,inset.bounds)
    if min(a,b)<0 or c>=surface.shape[1] or d>=surface.shape[0]:return None
    yy,xx=np.mgrid[b:d+1,a:c+1]
    sel=sh.contains_xy(inset,xx+0.5,yy+0.5)
    xx,yy=xx[sel],yy[sel]
    z=surface[yy,xx]
    train=(xx+2*yy)%5!=0
    if train.sum()<10:return None
    e,n=grid*(xx+0.5,yy+0.5)
    x,y=transform.transform(e,n,direction='INVERSE')
    return np.column_stack(((x-lon)*69060,(lat-y)*111260)),z,train


def candidates(poly):
    # Each roof is a list of convex patches. A patch evaluates to the
    # minimum of its affine planes and is clipped to its positive domain.
    corners=np.array(poly.minimum_rotated_rectangle.exterior.coords)[:4]
    origin=corners.mean(axis=0)
    axes=corners[1:3]-corners[0:2]
    sizes=np.linalg.norm(axes,axis=1)
    if sizes[0]>sizes[1]:axes,sizes=axes[::-1],sizes[::-1]
    axes=axes/sizes[:,None]
    axes=np.column_stack((axes,-axes@origin))
    one=np.array([0.,0.,1.])
    yield 'flat',[np.array([one])],0
    for i in [0,1]:
        cross,along=axes[i],axes[1-i]
        width,length=sizes[i]/2,sizes[1-i]/2
        for offset in [0,-0.22,0.22]:
            pair=[(one+cross/width)/(1+offset),(one-cross/width)/(1-offset)]
            yield 'gable',[np.array(pair)],width*(1-abs(offset))
            if offset==0:
                run=min(width,length*0.88)
                yield 'hip',[np.array(pair+[(one*length+along)/run,(one*length-along)/run])],run
        if width>5:
            yield 'double',[np.array([s*cross*2/width,2*one-s*cross*2/width]) for s in [-1,1]],width/2


def shape(xy,parts):
    pts=np.column_stack((xy,np.ones(len(xy))))
    return np.maximum.reduce([np.einsum('ij,kj->ik',pts,planes).min(axis=1) for planes in parts]).clip(0,1)


def fit(poly,b,data,options=None):
    limited=options is not None
    options=options or list(candidates(poly))
    if old_rows.owns(b['id']):
        # Ridges in a row run along the street.
        options=[o for o in options if old_rows.suits(b['id'],o[0],o[1][0][0][:2])]
    # With insufficient coverage, retain the mapped height and use an
    # estimated ridge parallel to the longest side.
    fallback=options[0 if limited else 1]
    default=('estimated',fallback[1],b['height'],min(2.4,fallback[2]*0.55,b['height']*0.3))
    if data is None:return default
    pts,observed,train=data
    pts=pts[train]
    z=observed[train].astype(float)
    usable=(z>1.55)&(z<26)
    if usable.sum()<max(8,(.4 if limited else .65)*len(z)):return default
    pts,z=pts[usable],z[usable]
    q10,median,q90=np.percentile(z,[10,50,90])
    if not limited and (not 2.15<median<22 or q10<1.4 or q90-median>5.5):return default
    designs=np.stack([shape(pts,parts) for _,parts,_ in options])
    # Huber reweighting limits the influence of chimneys and nearby trees.
    weights=np.ones_like(designs)
    cap=np.array([min(6.5,run*1.12) for _,_,run in options])
    for _ in range(4):
        total=weights.sum(axis=1)
        mx=(weights*designs).sum(axis=1)/total
        my=(weights*z).sum(axis=1)/total
        centred=designs-mx[:,None]
        rise=((weights*centred*z).sum(axis=1)/((weights*centred**2).sum(axis=1)+1e-8)).clip(0,cap)
        base=(my-rise*mx).clip(2.15,21)
        residual=abs(z-base[:,None]-rise[:,None]*designs)
        weights=0.36/np.maximum(residual,0.36)
    cost=np.minimum(residual,2.2).mean(axis=1)
    first=0 if limited else 1
    cost[first:]+=0.055
    cost[first:]+=(rise[first:]<0.44)*2
    best=int(np.argmin(cost))
    # The Wenman Road aerial photograph resolves these silhouettes better
    # than the one-metre grid. Heights still come from the fitted planes.
    if b['id'] in [220455260,220455261,220455262]:
        best=next(i for i,option in enumerate(options) if option[0]=='hip')
    if b['id'] in [220455263,729714144,729714172]:best=0
    if cost[best]>1.38 and not limited:return default
    return options[best][0],options[best][1],round(float(base[best]),3),round(float(rise[best]),3)


def street_gable(a,b,data,original):
    """Fit a single street-parallel ridge, allowing low rear extensions.

    Estimate the crest from cross-sections along the street, avoiding clipped
    garden/road returns. Reserve the same validation pixels as the other fits.
    """
    if data is None or original[0]=='estimated':return original
    xy,z,train=data
    u=b-a
    length=np.linalg.norm(u)
    u/=length
    n=np.array([u[1],-u[0]])
    depth=np.einsum("ij,j->i",xy-a,n)
    along=np.einsum("ij,j->i",xy-a,u)
    band=train & (along>.6) & (along<length-.6) & (depth>0) & (depth<14)
    if band.sum()<30:return original
    # Look for both pitches across at least five occupied depth strips.
    levels=[]
    for i in range(14):
        keep=band & (depth>=i) & (depth<i+1)
        if keep.sum()>=max(3,length*.24) and np.median(z[keep])>2.1:
            levels.append([np.median(depth[keep]),np.median(z[keep])])
    if len(levels)<5:return original
    d,h=np.array(levels).T
    peak=h.argmax()
    if peak<2 or peak>=len(h)-1 or not (5.7<h[peak]<9.7):return original
    if h[peak]-h[:peak].min()<.68:return original
    # Where the rear slope runs beyond the mapped outline, require a
    # distinct front pitch and at least one descending strip behind it.
    if peak==len(h)-2:
        if peak<3 or h[peak]-h[-1]<.42 or h[peak]-h[0]<1.7:return original
    elif h[peak]-h[peak+1:].min()<.68:return original
    if not 2.5<d[peak]<7.8:return original
    # Clamp the front grade at the mapped facade, and run any roof
    # beyond the gable at eaves level. No holes at rear projections.
    high=h[peak]
    candidates=[]
    for centre in np.arange(d[peak]-.75,d[peak]+.76,.25):
        if centre<2.35:continue
        slope=np.abs(d-centre)
        valid=(h>high-3.1) & (slope<5.4)
        if valid.sum()<5:continue
        pitch,top=np.polyfit(slope[valid],h[valid],1)
        if not -.99<pitch<-.235:continue
        rise=min(-pitch*centre,top-4.54,3.8)
        if rise<.8:continue
        base=top-rise
        half=rise/-pitch
        one=np.array([0.,0.,1.])
        plane=np.r_[n,-n@a-centre]/half
        parts=[np.array([one+plane,one-plane]),np.array([one*0,plane-one]),np.array([one*0,-plane-one])]
        design=np.clip(1-abs(depth[train]-centre)/half,0,1)
        cost=np.minimum(abs(base+rise*design-z[train]),1.8).mean()
        candidates.append((cost,parts,base,rise))
    if not candidates:return original
    cost,parts,base,rise=min(candidates,key=lambda x:x[0])
    old=original[2]+original[3]*shape(xy[train],original[1])
    if cost+.045>=np.minimum(abs(old-z[train]),1.8).mean():return original
    return 'gable',parts,round(float(base),3),round(float(rise),3)


def storeys(model,data):
    """Raise the eaves of a two-storey house that the grid cannot place exactly.

    One-metre cells blur the edge of a roof, so a steeper pitch with lower
    walls often fits about as well as the true one. Below 4.6 m the game has
    no room for upstairs windows. Where the ridge is at least 6.9 m up, use
    the best roof with eaves of 4.65 to 5.25 m if the fitting cells agree with
    it to within 5 cm of the original. The reserved cells take no part.
    """
    kind,parts,base,rise=model
    if data is None or kind not in ('gable','hip') or not 3.2<=base<4.62 or not 6.9<=base+rise<9.6:return model
    xy,z,train=data
    xy,z=xy[train],z[train]
    s=shape(xy,parts)
    def error(b,r):return np.minimum(abs(b+r*s-z),2.2).mean()
    options=[(error(b,p-b),b,p-b) for b in np.arange(4.65,5.26,.1)
             for p in np.arange(max(b+1,base+rise-1.2),base+rise+.35,.1)]
    if not options:return model
    cost,b,r=min(options)
    if cost>error(base,rise)+.05:return model
    return kind,parts,round(float(b),3),round(float(r),3)


def clip(points,plane):
    if not points:return []
    out=[]
    prev=points[-1]
    s=prev@plane
    for p in points:
        t=p@plane
        if abs(t)<1e-9:t=0
        if abs(s)<1e-9:s=0
        if t*s<0:out.append(prev+(p-prev)*(s/(s-t)))
        if t>=0:out.append(p)
        prev,s=p,t
    return out


def mesh(poly,model):
    kind,parts,base,rise=model
    xy=np.array(poly.exterior.coords)[:-1]
    source=ear.triangulate_float64(xy,np.array([len(xy)],np.uint32)).reshape(-1,3)
    pts=np.column_stack((xy,np.ones(len(xy))))
    vertices={}
    triangles=[]
    for face in source:
        for planes in parts:
            cell=list(pts[face])
            for plane in planes:cell=clip(cell,plane)
            for i,plane in enumerate(planes):
                piece=cell
                for j,other in enumerate(planes):
                    if i!=j:piece=clip(piece,other-plane)
                ids=[]
                for p in piece:
                    key=(round(float(p[0]),5),round(float(p[1]),5),round(float(rise*max(0,p@plane)),5))
                    ids.append(vertices.setdefault(key,len(vertices)))
                for j in range(2,len(ids)):
                    tri=(ids[0],ids[j-1],ids[j])
                    if len(set(tri))==3:triangles.append(tri)
    verts=list(vertices)
    boundary=Counter()
    for a,b,c in triangles:
        for i,j in [(a,b),(b,c),(c,a)]:
            if boundary[(j,i)]:boundary[(j,i)]-=1
            else:boundary[(i,j)]+=1
    perimeter=[k for k,count in boundary.items() if count]
    assert triangles and all(n<=1 for n in boundary.values())
    return dict(kind=kind,base=base,vertices=verts,faces=[k for face in triangles for k in face],
                edges=[k for pair in perimeter for k in pair])


def clinic_roof(points):
    """Intersect the Health Centre's lower Gables and raised east wing.

    Coordinates are metres along and behind the first street wall. Keep
    all the original plan vertices, including both entrance recesses.
    """
    corners=np.array(points)
    along=corners[1]-corners[0]
    along/=np.linalg.norm(along)
    axes=np.stack((along,[-along[1],along[0]]))
    local=(corners-corners[0])@axes.T
    contour=sh.Polygon(local)
    # Parallel street gables, the west cross-ridge, two central returns
    # and the taller roof to the rear. Heights follow EA surface profiles.
    def rise(x,z):
        west=max(1.86-.398*abs(x-11.35),
                 min(1.63-.356*abs(z-7.73), .72*(11.35-x)))
        centre=min(1.70-.396*abs(x-26.04),.66*(14-z))
        returns=min(max(1.82-.44*abs(z-10.74),1.81-.44*abs(z-21.14)),x-20.4,33-x)
        east=min(5.02-.446*abs(z-15.20),5*(x-30.38),5*(44.36-x))
        end=1.56-.476*abs(x-47.98)
        return max(0,west,centre,returns,east,end)
    xx=[-1,4,6.65,8.5,11.35,16.05,20.4,21.74,26.04,30.38,31.39,43.35,44.36,44.71,47.98,51]
    zz=[-1,3.15,6.5,7.73,10.74,14,15.2,17,21.14,25.26,43]
    vertices={}
    faces=[]
    edges=[]
    for a,b in zip(xx,xx[1:]):
        for c,d in zip(zz,zz[1:]):
            cut=contour.intersection(sh.box(a,c,b,d))
            for part in sh.get_parts(cut):
                if part.area<1e-8:continue
                ring=np.asarray(part.exterior.coords)[:-1]
                ids=[]
                for x,z in ring:
                    pt=corners[0]+np.array([x,z])@axes
                    key=tuple(float(round(n,5)) for n in (*pt,rise(x,z)))
                    ids.append(vertices.setdefault(key,len(vertices)))
                tris=ear.triangulate_float64(ring.copy(),np.array([len(ring)],np.uint32))
                faces.extend(ids[i] for i in tris)
                for i,j in enumerate(ids):
                    if contour.boundary.distance(sh.Point((ring[i-1]+ring[i])/2))<1e-6:
                        edges.extend([ids[i-1],j])
    return dict(kind='clinic',base=3.0,vertices=list(vertices),faces=faces,edges=edges)


def mesh_height(xy,model):
    # Sample exported triangles, including clipping and coordinate rounding.
    vertices=np.array(model['vertices'])
    values=np.full(len(xy),np.nan)
    for a,b,c in vertices[np.reshape(model['faces'],(-1,3))]:
        v,w=b-a,c-a
        d=v[0]*w[1]-v[1]*w[0]
        if abs(d)<1e-10:continue
        x,y=(xy-a[:2]).T
        u,t=(x*w[1]-y*w[0])/d,(y*v[0]-x*v[1])/d
        hit=(u>=-1e-8)&(t>=-1e-8)&(u+t<=1+1e-8)
        values[hit]=model['base']+a[2]+u[hit]*v[2]+t[hit]*w[2]
    return values


def old_height(xy,poly,eave,peak):
    pts=np.array(poly.exterior.coords)[:-1]
    origin=pts.mean(axis=0)
    predicted=np.full(len(xy),eave)
    for a,b in zip(pts,np.roll(pts,-1,axis=0)):
        v,w=a-origin,b-origin
        d=v[0]*w[1]-v[1]*w[0]
        if abs(d)<1e-8:continue
        x,y=(xy-origin).T
        u,t=(x*w[1]-y*w[0])/d,(y*v[0]-x*v[1])/d
        predicted=np.maximum(predicted,np.where((u>=0)&(t>=0),eave+(peak-eave)*(1-u-t),eave))
    return predicted


if __name__=='__main__':
    town=json.load(open('town.json'))
    survey=json.load(open('survey.json'))
    lon,lat=town['origin']
    osm=registration()
    derived=registration(legacy=True)
    with rasterio.open('build/ground.tif') as ground,rasterio.open('build/surface.tif') as top:
        assert top.transform==ground.transform and top.crs.to_epsg()==27700
        grid=top.transform
        surface=top.read(1)-ground.read(1)
    models={}
    homes=json.load(open("homes.json"))
    changed=[]
    raised=[]
    results=[]
    retained=[]
    osm_ids={b['id'] for b in town['buildings']}
    for b in town['buildings']+survey['buildings']:
        key=b['id']
        if key in CUSTOM:continue
        poly=sh.Polygon(b['points'])
        if stock.owns(key):
            models[key]=stock.roof(key,poly,survey['roofs'][str(key)])
            continue
        data=samples(poly,osm if key in osm_ids else derived)
        if key==standrews.ID:
            models[key]=standrews.roof(b['points'],data)
            continue
        model=fit(poly,b,data)
        # Small outbuildings and plots with a mixed skyline can fail the
        # minimum coverage test. Prefer a measured range from the previous
        # registration to inventing a generic two-storey gable there.
        if key in osm_ids and model[0]=='estimated':
            alternate=samples(poly,derived)
            previous=fit(poly,b,alternate)
            if previous[0]!='estimated':
                retained.append(key)
                data,model=alternate,previous
        home=homes.get(str(key))
        if home and home['splits']:
            updated=street_gable(np.array(home['a']),np.array(home['b']),data,model)
            if updated is not model:
                xy,observed,train=data
                def error(m):return abs(mesh_height(xy[~train],mesh(poly,m))-observed[~train])
                changed.append(np.column_stack((error(model),error(updated))))
                model=updated
        if home:
            higher=storeys(model,data)
            if higher is not model:
                xy,observed,train=data
                def error(m):return abs(mesh_height(xy[~train],mesh(poly,m))-observed[~train])
                raised.append(np.column_stack((error(model),error(higher))))
                model=higher
        if key in broadwaters.HEIGHTS:model=broadwaters.roof(key,candidates(poly))
        if key in arnold.ranges:model=arnold.roof(key,poly)
        if key in blake.houses:model=arnold.street_roof(poly,*blake.houses[key][2:6])
        models[key]=clinic_roof(b["points"]) if key==98168987 else mesh(poly,model)
        verts=np.array(models[key]['vertices'])
        faces=np.reshape(models[key]['faces'],(-1,3))
        projected=sh.polygons(verts[faces,:2])
        outline=sh.union_all(projected)
        assert poly.symmetric_difference(outline).area<0.001,key
        assert abs(poly.area-sh.area(projected).sum())<0.001,key
        old=survey['roofs'].get(str(key))
        if data is None or old is None or model[0]=='estimated' or key==98168987:continue
        pts,z,train=data
        test=~train
        if test.sum()<3:continue
        before=old_height(pts[test],poly,old[0],max(old[1],old[0]+0.36))
        after=mesh_height(pts[test],models[key])
        expected=model[2]+model[3]*shape(pts[test],model[1])
        assert np.allclose(after,expected,rtol=0,atol=0.001),key
        results.append(np.column_stack((abs(before-z[test]),abs(after-z[test]))))
    print("Retained measured fallback roofs",len(retained),retained)
    if changed:
        e=np.concatenate(changed)
        print(len(changed),'street gables,',len(e),'reserved pixels, mean errors',e.mean(axis=0),'medians',np.median(e,axis=0))
    e=np.concatenate(raised)
    print(len(raised),'eaves raised for an upper storey, reserved pixel errors',e.mean(axis=0).round(3),'medians',np.median(e,axis=0).round(3))
    errors=np.concatenate(results)
    print(Counter(m['kind'] for m in models.values()))
    print(len(results),'compared roofs',len(errors),'held-out pixels')
    print('Absolute error (m) before and after, mean',errors.mean(axis=0),'median',np.median(errors,axis=0),'p90',np.percentile(errors,90,axis=0))
    assert np.mean(errors[:,1])<np.mean(errors[:,0])
    with open('roofs.json','w') as f:json.dump(models,f,separators=(',',':'),allow_nan=False)
