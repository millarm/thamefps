"""Check the B4445 crossing of the Phoenix Trail."""
from check_bridge import check_bridge

check_bridge('chinnor', bridge_id=105280331, path_id=40405024, path_type='steps',
             crossing=(995.93054622,802.25289902), corner=(960,770), level=79.51,
             camera=(976.22,797.46), fov=52, pitch=.074,
             portal=5.155, middle=-1.18, radius=4.94, spring=76.24, rise=2.24)
