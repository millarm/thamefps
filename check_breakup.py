"""Measure the fixed combat views from renderBreakup after --test --render."""
import numpy as np
from check_lighting import read


def cyan(tick):
    r,g,b=read(f'armour-{tick}').transpose(2,0,1)
    y,x=np.where((b>200)&(r<130)&(g>180))
    return len(x),np.ptp(x) if x.size else 0,np.ptp(y) if y.size else 0


ring=cyan(0)
shards=cyan(11)
print('Armour pixels and spans',ring,shards)
assert ring[0]>500 and 45<ring[1]<62 and 45<ring[2]<62
assert 180<shards[0]<ring[0] and min(shards[1:])>100
assert cyan(40)[0]<10

# In the early frames the casing and rotors are above row 460.
# After expiry only the next drone is left, far above this strip.
empty=read('breakup-150')
centres=[]
for tick in [6,26,62]:
    rgb=read(f'breakup-{tick}')
    delta=(empty[460:]-rgb[460:]).mean(axis=2)
    y,x=np.where(delta>8)
    print('Falling shadow',tick,len(x),np.round([x.mean(),460+y.mean()],1))
    assert 1300<len(x)<5400
    assert (delta < -8).sum()<20
    centres.append([x.mean(),y.mean()])
dx,dy=np.diff(centres,axis=0).T
assert np.all(dx < -15) and np.all(dy < -4)

# The two guards detach to opposite sides of the dark central body.
# Look for a widening gap, then the housing just above the road.
for tick,regions in [(26,[(345,418,154,300),(485,614,224,337),(643,759,145,287)]),
                     (62,[(279,438,225,370),(536,690,290,453),(743,904,212,350)]),
                     (99,[(253,415,356,481),(516,683,389,490),(859,1016,329,459)])]:
    delta=(empty-read(f'breakup-{tick}')).mean(axis=2)
    counts=[int((delta[y:b,x:r]>38).sum()) for x,r,y,b in regions]
    print('Dark pixels in left guard, body and right guard',tick,counts)
    assert min(counts)>380 and counts[1]>1450
