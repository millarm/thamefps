"""Fit roof planes to the EA surface and clip them to the OSM/OS polygons."""
from collections import Counter
import json
import mapbox_earcut as ear
import numpy as np
from pyproj import Transformer
import rasterio
import shapely as sh

CUSTOM={220669954,97558663,1355446716}


def samples(poly):
    # Work in the one-metre survey grid. Avoid mixed pixels near façades.
    x,y=np.array(poly.exterior.coords).T
    e,n=to_grid.transform(lon+x/69060,lat-y/111260)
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
    x,y=from_grid.transform(e,n)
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


def fit(poly,b,data):
    options=list(candidates(poly))
    # With insufficient coverage, retain the mapped height and use an
    # estimated ridge parallel to the longest side.
    fallback=options[1]
    default=('estimated',fallback[1],b['height'],min(2.4,fallback[2]*0.55,b['height']*0.3))
    if data is None:return default
    pts,observed,train=data
    pts=pts[train]
    z=observed[train].astype(float)
    usable=(z>1.55)&(z<26)
    if usable.sum()<max(8,0.65*len(z)):return default
    pts,z=pts[usable],z[usable]
    q10,median,q90=np.percentile(z,[10,50,90])
    if not 2.15<median<22 or q10<1.4 or q90-median>5.5:return default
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
    cost[1:]+=0.055
    cost[1:]+=(rise[1:]<0.44)*2
    best=int(np.argmin(cost))
    # The Wenman Road aerial photograph resolves these silhouettes better
    # than the one-metre grid. Heights still come from the fitted planes.
    if b['id'] in [220455260,220455261,220455262]:
        best=next(i for i,option in enumerate(options) if option[0]=='hip')
    if b['id'] in [220455263,729714144,729714172]:best=0
    if cost[best]>1.38:return default
    return options[best][0],options[best][1],round(float(base[best]),3),round(float(rise[best]),3)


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
    to_grid=Transformer.from_crs(4326,27700,always_xy=True)
    from_grid=Transformer.from_crs(27700,4326,always_xy=True)
    with rasterio.open('build/ground.tif') as ground,rasterio.open('build/surface.tif') as top:
        assert top.transform==ground.transform and top.crs.to_epsg()==27700
        grid=top.transform
        surface=top.read(1)-ground.read(1)
    models={}
    results=[]
    for b in town['buildings']+survey['buildings']:
        key=b['id']
        if key in CUSTOM:continue
        poly=sh.Polygon(b['points'])
        data=samples(poly)
        model=fit(poly,b,data)
        models[key]=mesh(poly,model)
        verts=np.array(models[key]['vertices'])
        faces=np.reshape(models[key]['faces'],(-1,3))
        projected=sh.polygons(verts[faces,:2])
        outline=sh.union_all(projected)
        assert poly.symmetric_difference(outline).area<0.001,key
        assert abs(poly.area-sh.area(projected).sum())<0.001,key
        old=survey['roofs'].get(str(key))
        if old is None or model[0]=='estimated':continue
        pts,z,train=data
        test=~train
        if test.sum()<3:continue
        before=old_height(pts[test],poly,old[0],max(old[1],old[0]+0.36))
        after=mesh_height(pts[test],models[key])
        expected=model[2]+model[3]*shape(pts[test],model[1])
        assert np.allclose(after,expected,rtol=0,atol=0.001),key
        results.append(np.column_stack((abs(before-z[test]),abs(after-z[test]))))
    errors=np.concatenate(results)
    print(Counter(m['kind'] for m in models.values()))
    print(len(results),'compared roofs',len(errors),'held-out pixels')
    print('Absolute error (m) before and after, mean',errors.mean(axis=0),'median',np.median(errors,axis=0),'p90',np.percentile(errors,90,axis=0))
    assert np.mean(errors[:,1])<np.mean(errors[:,0])
    with open('roofs.json','w') as f:json.dump(models,f,separators=(',',':'),allow_nan=False)
