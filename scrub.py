"""Fit clumps along the southwest edge omitted by the two bypass verge strips."""
from pathlib import Path
import json
import xml.etree.ElementTree as ET

import numpy as np
from rasterio.features import rasterize
from scipy.ndimage import uniform_filter, distance_transform_edt, maximum_filter
import shapely as sh
from shapely.ops import transform

from fringe import inputs, read
from verges import existing


def data():
    town, en, local, grid, (ground, first, last) = inputs()
    a, b = town['closure']
    edge = transform(en, sh.LineString(town['boundary'][a:b+1]))
    # Crop in national grid coordinates, leaving room for the kernel.
    l, s, r, n = edge.bounds
    i, j = map(int, (~grid)*(l-32, n+32))
    crop = np.s_[j:j+int(n-s)+65, i:i+int(r-l)+65]
    grid = grid*grid.translation(i, j)
    h = (first-ground)[crop]
    split = (first-last)[crop] > .55
    row, col = np.indices(h.shape)
    hold = ((row+j+2*(col+i)) % 5 == 0)

    def mask(items):
        return rasterize([(p, 1) for p in items], out_shape=h.shape, transform=grid, dtype='uint8') > 0

    zone = mask([edge.buffer(18)])
    old = np.vstack((existing(town), read('fringe')['groves'], np.array(read('verges'))[:, :4]))
    old = sh.buffer(sh.points(*en(*old[:, :2].T)), old[:, 3])
    covered = mask(old[sh.intersects(old, edge.buffer(26))])
    forbidden = [sh.LineString(r['points']).buffer(r['width']/2+.8) for r in town['roads']]
    forbidden += [sh.Polygon(t['points']).buffer(1.3) for t in town['buildings']+read('survey')['buildings']]
    forbidden += [sh.Polygon(p).buffer(.8) for p in town['lots']+town['bays']]
    forbidden += [sh.LineString(p).buffer(1.5) for p in town['streams']]
    # Also exclude the source pitch outlines, including run-off around the goals.
    lon, lat = town['origin']
    osm = ET.parse('thame.osm')
    nodes = {p.get('id'): ((float(p.get('lon'))-lon)*69060, (lat-float(p.get('lat')))*111260)
             for p in osm.findall('node')}
    for way in osm.findall("way/tag[@k='leisure'][@v='pitch']/.."):
        pts = [nodes[p.get('ref')] for p in way.findall('nd') if p.get('ref') in nodes]
        if len(pts) >= 3:
            forbidden.append(sh.Polygon(pts).buffer(2))
    nearby = sh.intersects(forbidden, sh.LineString(town['boundary'][a:b+1]).buffer(32))
    keep = sh.union_all([transform(en, p) for p, use in zip(forbidden, nearby) if use])
    # OS buildings across the boundary may not have a model in the game.
    import shapefile
    with shapefile.Reader('build/os.zip/OS OpenMap Local (ESRI Shape File) SP/data/SP_Building.shp') as src:
        others = [sh.geometry.shape(obj.__geo_interface__).buffer(1.3)
                  for obj in src.iterShapes(bbox=edge.buffer(26).bounds)]
    keep = sh.union_all([keep]+others)
    return grid, en, local, h, split, hold, zone, covered, keep


def fit(grid, en, local, h, split, hold, zone, covered, keep):
    # Withhold one cell in five from both height estimates and neighbourhood votes.
    density = uniform_filter((split & ~hold).astype(float), 5)
    live = (h > .9) & (h < 28) & (density > .11) & ~hold
    free = distance_transform_edt(~covered)
    taken = covered.copy()
    dy, dx = np.ogrid[-5:6, -5:6]
    distance = np.hypot(dy, dx)
    radii = [3.65, 3.15, 2.65, 2.25, 1.85, 1.5]
    disks = [(r, distance<=r) for r in radii]
    roots = []
    sh.prepare(keep)
    for size in (7, 5, 3):
        votes = uniform_filter((live & ~taken).astype(float), size)
        score = np.where(zone & live & ~taken & (free>1.5), votes+.002*np.minimum(h,12), 0)
        peaks = np.argwhere((score == maximum_filter(score, size)) & (score > .32))
        for i,j in sorted(peaks, key=lambda a: -score[tuple(a)]):
            if taken[i,j]:
                continue
            e,n = grid*(j+.5,i+.5)
            patch = np.s_[i-5:i+6,j-5:j+6]
            for r, disk in disks:
                active = disk & live[patch] & ~taken[patch]
                if active.sum() < max(5, .61*(disk & ~hold[patch]).sum()):
                    continue
                if keep.intersects(sh.Point(e,n).buffer(r*1.35+.65)):
                    continue
                top = np.percentile(h[patch][active], 83)
                if top < 1.15 or top > 18:
                    continue
                x,z = local(e,n)
                roots.append([round(float(v),3) for v in (x,z,top,r)])
                taken[patch] |= distance <= max(2.25,r*1.15)
                break
    return roots


if __name__ == '__main__':
    roots = fit(*data())
    print(len(roots), 'southwest clumps')
    Path('scrub.json').write_text(json.dumps(roots,separators=(',',':'))+'\n')
