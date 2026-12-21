"""Check Thame Park Road over the Phoenix Trail."""
from check_bridge import check_bridge

check_bridge('parkroad', bridge_id=105280857, path_id=105280854, path_type='footway',
             crossing=(586.53363564,722.15555172), corner=(550,690), level=78.52,
             camera=(566.1,717.31), fov=53, pitch=.08,
             portal=5.055, middle=1.28, radius=4.98, spring=75.24, rise=2.25)
