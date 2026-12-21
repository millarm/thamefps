"""Explicit British National Grid registration for Thame roof samples.

Use OSGB36 to WGS 84 (9) for original longitude/latitude footprints. Keep
the previous (6) operation when sampling a footprint itself generated with
(6), so its raster cells cannot shift with changes to local PROJ installs.
"""
import hashlib
from pathlib import Path
from pyproj import Transformer

GRID = Path('build/registration/uk_os_OSTN15_NTv2_OSGBtoETRS.tif')
DIGEST = '5d6ed64d2119952c4c559fa1fccbc594b6520fc3ec3ef2fc10be13202c4384fa'
# PROJ pipelines for EPSG:4326 -> EPSG:27700, with longitude first.
PROJECTION = ('step proj=tmerc lat_0=49 lon_0=-2 k=0.9996012717 '
              'x_0=400000 y_0=-100000 ellps=airy')
HELMERT = ('step proj=push v_3 step proj=cart ellps=WGS84 '
           'step inv proj=helmert x=446.448 y=-125.157 z=542.06 '
           'rx=0.15 ry=0.247 rz=0.842 s=-20.489 convention=position_vector '
           'step inv proj=cart ellps=airy step proj=pop v_3')


def registration(*, legacy=False):
    if legacy:
        shift = HELMERT
    else:
        if not GRID.is_file() or hashlib.sha256(GRID.read_bytes()).hexdigest() != DIGEST:
            raise RuntimeError('Missing or changed OSTN15 grid. Run bash fetch-grid.sh')
        shift = f'step inv proj=hgridshift grids=./{GRID}'
    return Transformer.from_pipeline(
        f'proj=pipeline step proj=unitconvert xy_in=deg xy_out=rad {shift} {PROJECTION}')
