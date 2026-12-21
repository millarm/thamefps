"""Half-metre terrain around the Thame Park Road crossing, in local east/south metres."""
import numpy as np
from bridge_terrain import axis, mix, sample, write

corner=(550, 690)
h,along=sample(corner)

# The trail crosses the road obliquely. Measure each station parallel to
# the road between lines parallel to the disused railway.
o=[586.53363564,722.15555172]
u=axis([588.32,713.25],[584.24,733.59])
n=u[::-1]*[1,-1]
t=axis([512,704.48],[605.57,726.67])
v=t[::-1]*[-1,1]
across=along(o,n)
station=along(o,v)/(u@v)
# Retain the surveyed slope down the eastern footpath. The DTM interpolates
# across the walls, so cut back to the trail grade between the abutments.
h=mix(h,72.19-.0048*across,np.minimum.reduce([(station+5.45)*1.5,(8.05-station)*1.5,(9-abs(across))/3]))
# Smooth the two approach joints, keeping the carriageway below its finish.
h=mix(h,78.47,np.minimum.reduce([np.maximum(-station-6,station-8)/2,
      (17-abs(station))/5,(7-abs(across))/1.8]))
h=mix(h,np.minimum(h,78.42),np.minimum.reduce([7-abs(across),station+9.1,11.7-station]))

write('parkroad',corner,h)
