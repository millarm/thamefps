"""Shared by houses.py and layout.py: where files are, and the land they cover.

Usage: SOUTH=<folder> THAME=<thamefps checkout> python3 houses.py, then layout.py.
The SOUTH folder holds two files that are not in the repository:
  osm.json    ways from OpenStreetMap: [{"id", "t": tags, "p": [[x, z], ...]}]
  aerial.png  Esri World Imagery at 5 pixels a metre, from (40, 780) to (1080, 1340).
              It is used for the shade of each roof, and to check the result by eye.
"""
import os
from shapely.geometry import Polygon
HERE = os.path.dirname(os.path.abspath(__file__))+'/'
WORK = os.environ.get('SOUTH', '.')+'/'
T = os.environ.get('THAME', '.')+'/'
ZONE = Polygon([(52,836),(205,826),(262,842),(300,832),(385,838),(425,842),(540,848),(533,900),(531,925),(520,1012),(478,1015),(460,1095),(400,1094),(345,1070),(262,1070),(258,1090),(60,1090),(40,1040)]).union(
    Polygon([(540,972),(600,966),(665,985),(760,1013),(795,1025),(860,1037),(930,1063),(1000,1095),(1034,1112),(1026,1215),(1010,1290),(940,1262),(880,1252),(760,1230),(748,1190),(755,1150),(690,1150),(540,1105)]))
