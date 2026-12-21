"""Weldon Way main roofs and lower street returns in local survey metres."""
import numpy as np
import shapely as sh

# Local x runs along the OS edge towards Stuart Way. Depth is positive
# into the plot. Preserve the parent ID on the third house. Even IDs put
# the approach to the right of a projection, odd IDs put it on the left.
# ID, left, right, front, rear, wing centre, half width, depth, peak, garage.
houses=[
    (9100004450,-.25,6.24,-.14,8.52,2.13,1.94,2.48,3.98,False),
    (9100004452,8.58,15.77,4.2,13.43,11.18,2.11,7.23,3.54,True),
    (9000000445,17.62,24.85,4.51,12.49,22.69,1.83,2.87,3.82,True),
    (9100004454,26.53,33.58,1.49,10.05,28.96,2.02,2.18,3.65,False),
    (9100004456,35.41,42.01,3.8,11.06,37.57,1.80,1.71,3.25,False),
    (9100004459,43.48,51.25,3.45,12.59,49.12,1.89,1.64,3.84,False),
]


def rebuild(extra,heights,roof):
    old=extra[445]
    assert old['id']==9000000445 and old['points'][3]==[819.9,82.66]
    a=np.array(old['points'][3])
    u=np.array(old['points'][0])-a
    u/=np.linalg.norm(u)
    inward=u[::-1]*[1,-1]
    for key,lo,hi,front,rear,*_ in houses:
        corners=np.round([a+x*u+d*inward for x,d in
                          [(lo,front),(hi,front),(hi,rear),(lo,rear)]],5)
        h=roof(sh.Polygon(corners))
        assert h and 4<h[0]<7 and 6<h[1]<9,(key,h)
        heights[key]=h
        block=dict(id=key,name='',height=h[0],points=corners.tolist())
        if key==old['id']:extra[445]=block
        else:extra.append(block)


def frontages(buildings,roads,plans):
    road=sh.union_all([sh.LineString(r['points']) for r in roads if r['name']=='Weldon Way'])
    for key,lo,hi,_,_,centre,half,depth,peak,garage in houses:
        a,b=np.array(next(b['points'] for b in buildings if b['id']==key)[:2])
        u=(b-a)/np.linalg.norm(b-a)
        n=u[::-1]*[-1,1]
        door=a+u*(hi-lo)*(.237 if key%2 else .763)
        hit=road.intersection(sh.LineString([door,door+n*21]))
        # The end plot has a dogleg path to the turning head, drawn in Swift.
        run=0 if hit.is_empty else round(hit.distance(sh.Point(door))-2.7,2)
        assert 0<=run<=16
        wing=dict(x=round(centre-lo,3),half=half,depth=depth,peak=peak,garage=garage)
        if garage:
            p=a+u*wing['x']
            # The long garage opens directly towards the turning head.
            # Snapping both drives to the nearer side spur would run one
            # across its neighbour's entrance.
            target=p+(depth+(9 if depth>5 else 0))*n
            wing['driveEnd']=list(sh.shortest_line(sh.Point(target),road).coords[-1])
        plans[key]=dict(a=a.tolist(),b=b.tolist(),splits=[],style='brick',runs=[run],drives=[False],wing=wing)
