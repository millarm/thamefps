"""Cross-check The Thatch against 1 m EA returns and Metal captures."""
import json
from pathlib import Path

import numpy as np
from pyproj import Transformer
import rasterio
from scipy.optimize import least_squares

from check_windows import read, height


def survey():
    town=json.loads(Path('town.json').read_text())
    points=np.array(next(b['points'] for b in town['buildings'] if b['id']==153916967))
    centre=points[1]
    u=points[0]-points[1]
    u/=np.linalg.norm(u)
    n=np.array([-u[1],u[0]])
    elevations=np.array(json.loads(Path('survey.json').read_text())['elevation']).reshape(-1,311)/100
    ground=height(centre+14*u,elevations)
    lon,lat=town['origin']+centre/[69060,-111260]
    east,north=Transformer.from_crs(4326,27700,always_xy=True).transform(lon,lat)
    with rasterio.open('build/surface.tif') as dsm:
        assert dsm.crs.to_epsg()==27700
        i,j=dsm.index(east,north)
        r,c=np.indices((80,80))
        a,b=dsm.transform*(c+j-39.5,r+i-39.5)
        h=dsm.read(1,window=((i-40,i+40),(j-40,j+40)))-ground
    geo=Transformer.from_crs(27700,4326,always_xy=True).transform(a,b)
    delta=(np.stack(geo,axis=-1)-town['origin'])*[69060,-111260]-centre
    x,z=delta@u,delta@n
    # Fit the ridge position independently of each section's height.
    # Limit the fit to roof returns and suppress chimney outliers.
    for left,right,target in [(-.8,3.8,7.68),(5,9,6.70),(10.2,16.3,7.26),
                              (17,20,6.48),(21,26.2,5.24)]:
        mask=(x>left)&(x<right)&(z<-2.25)&(z>-7.3)&(h>2.7)
        def residual(params):
            peak,centre,slope=params
            return peak-slope*abs(centre-z[mask])-h[mask]
        fit=least_squares(residual,[6,-4.5,1.],loss='soft_l1',f_scale=.1)
        error=np.median(abs(fit.fun))
        print(f'{mask.sum()} samples, peak {fit.x[0]:.2f} m, model {target:.2f} m, median residual {error:.2f} m')
        assert mask.sum()>=14 and error<.25 and abs(fit.x[0]-target)<.10


def frontage():
    rgb=read('build/thatch.png')
    assert rgb.shape==(3,800,1200)
    # Project the casements into the fixed camera frame in main.swift.
    town=json.loads(Path('town.json').read_text())
    points=np.array(next(b['points'] for b in town['buildings'] if b['id']==153916967))
    u=points[0]-points[1]
    u/=np.linalg.norm(u)
    n=np.array([-u[1],u[0]])
    elevations=np.array(json.loads(Path('survey.json').read_text())['elevation']).reshape(-1,311)/100
    eye=height(points[1]+10.9*u+13.4*n,elevations)+1.63-height(points[1]+14*u,elevations)
    yaw=np.arctan2(14.24-10.9,13.4)
    focal=400/np.tan(np.deg2rad(61/2))

    def pixel(x,y,z):
        forward=(x-10.9)*np.sin(yaw)+(13.4-z)*np.cos(yaw)
        side=(x-10.9)*np.cos(yaw)-(13.4-z)*np.sin(yaw)
        up=(y-eye)*np.cos(.154)-forward*np.sin(.154)
        depth=forward*np.cos(.154)+(y-eye)*np.sin(.154)
        return round(600+side*focal/depth),round(400-up*focal/depth)

    centres=[]
    for x,y,z in [(7.02,4.33,.37),(12.48,3.91,.1),(17.1,3.71,.1),(24.45,3.2,.1)]:
        a,b=pixel(x-.48,y+.28,z)
        c,d=pixel(x+.48,y-.28,z)
        pane=rgb[:,b:d,a:c].mean(0)
        # Dark lights divided by bright glazing bars. Use the actual
        # centre mullion, or the two inner ones on the three-light gable.
        assert np.median(pane)<100 and np.percentile(pane,95)>125
        brightest=pane.mean(0)
        peaks=[]
        for fraction in ([.26,.74] if x<10 else [.5]):
            centre=round(fraction*(c-a))
            band=brightest[centre-5:centre+6]
            assert band.max()>105
            peaks.append(a+centre-5+np.argmax(band))
        centres.append(np.mean(peaks))

    # A perspective-invariant spacing check along the row. The lintels
    # differ in height and depth, so this is a coarse comparison only.
    def ratio(a,b,c,d):
        return (c-a)*(d-b)/((d-a)*(c-b))
    photo=ratio(242,510,691,955)  # Fork & Talk, front elevation, 1050 px wide
    game=ratio(*centres)
    print(f'Dormers at {centres}, cross-ratio {game:.3f}, photograph {photo:.3f}')
    assert abs(game/photo-1)<.06


if __name__=='__main__':
    survey()
    frontage()
