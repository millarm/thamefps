"""Half-metre terrain around the B4445 crossing, in local east/south metres."""
import numpy as np
from bridge_terrain import axis, mix, sample, write

corner=(960, 770)
h,along=sample(corner)

# The trail crosses the road obliquely. Measure each station parallel to
# the road between lines parallel to the disused railway.
o=[995.93054622,802.25289902]
u=axis([994.39,792.30],[996.93,808.71])
n=u[::-1]*[1,-1]
t=axis([936.77,787.88],[1008.02,805.19])
v=t[::-1]*[-1,1]
across=along(o,n)
station=along(o,v)/(u@v)
# Avoid a cliff through the adjacent garage and a hump under the bridge.
h=mix(h,77.24,np.minimum.reduce([(across-3)/2,(18-across)/2,(-station-10)/3,(station+27)/4]))
h=mix(h,73.22+.012*across,np.minimum(3.1-np.abs(station),(25-np.abs(across))/6))
# Both approaches meet the road slab at 79.46 m ODN. The ground falls
# away underneath it. Preserve the existing DTM in the cutting.
h=mix(h,79.46,np.minimum.reduce([np.maximum(-station-10,station-7)/2,
      (22-np.abs(station))/5, (7-np.abs(across))/1.8]))
h=mix(h,np.minimum(h,79.41),np.minimum.reduce([7-np.abs(across),station+13,10-station]))
# Bed below the two flights and the shared landing. The grade at the
# nosings is the continuous player surface in Chinnor.swift.
a,b,c=np.array([[991.78,783.52],[1003.7,794],[1008.02,805.19]])
for start,end,first,last,top,bottom,lo,hi in [
        (a,b,11.60,15.10,79.54,77.20,9.5,17.1),
        (b,c,1.15,8.30,77.20,73.36,-1.1,10.6)]:
    forward=axis(start,end)
    d=along(start,forward)
    side=along(start,forward[::-1]*[-1,1])
    y=mix(top,bottom,(d-first)/(last-first))
    weight=np.minimum.reduce([(2.17-abs(side))/.8,(d-lo+.8)/.8,(hi-d+.9)/.9])
    h=mix(h,y-.29,weight*mix(.45,1,(d-9.5)/1.4) if first>2 else weight)
    if first<2:
        # The lower landing runs level into the trail. Keep the tread
        # body buried at its end while tapering out the cut.
        h=mix(h,73.30,np.minimum.reduce([(d-8.6)/1.3,12-d,2.1-abs(side)]))

write('chinnor',corner,h)
