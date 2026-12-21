"""Cross-check the museum gallery against 1 m EA returns and Metal captures."""
import json
from pathlib import Path

import numpy as np
from pyproj import Transformer
import rasterio
from scipy.signal import find_peaks

from check_windows import read, height


def survey():
    town=json.loads(Path('town.json').read_text())
    points=np.array(next(b['points'] for b in town['buildings'] if b['id']==1355446716))
    centre=(points[0]+points[-1])/2
    u=points[-1]-points[0]
    u/=np.linalg.norm(u)
    n=np.array([-u[1],u[0]])
    elevations=np.array(json.loads(Path('survey.json').read_text())['elevation']).reshape(-1,311)/100
    ground=height(centre,elevations)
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
    # Register the rectangular flat return to the footprint. This local
    # offset is estimated for this building only. Keep the game map fixed.
    x=(delta*u).sum(-1)+.86+2.09
    z=(delta*n).sum(-1)-2.36+16.46
    deck=(abs(x)<4.03)&(abs(z)<5.59)&((abs(x)>1.95)|(abs(z)>3.84))
    ridge=(abs(x)<.52)&(abs(z)<2.78)
    for name,mask,level in [('deck',deck,7.11),('ridge',ridge,8.85)]:
        residual=np.abs(h[mask]-level)
        print(name,len(residual),'samples, median height',round(float(np.median(h[mask])),3),
              'm, median absolute error',round(float(np.median(residual)),3),'m')
        assert len(residual)>=(50 if name=='deck' else 5)
        assert np.median(residual)<.07 and np.percentile(residual,90)<.14


def roof():
    plan=read('build/gallery-plan.png').mean(axis=0)
    assert plan.shape==(800,1200)
    # The overhead camera sits 21 m above the front datum. Reproject
    # the regular pitch of the lead joints and the ten glazed bays.
    focal=400/np.tan(np.deg2rad(28.5))
    for name,left,right,threshold,pitch,level,count in [
            ('lead-west',405,478,90,.593,7.184,21),
            ('lead-east',720,795,90,.593,7.184,21),
            ('west',536,578,220,.624,8.64,11),
            ('east',622,657,200,.624,8.64,11)]:
        profile=plan[:,left:right].mean(axis=1)
        # Contact shading on the glazing introduces secondary peaks at
        # pane centres. The bars have at least 20 levels of prominence
        # in both lighting modes. Retain the joint test on the lead.
        lead=name.startswith("lead-")
        ix=find_peaks(profile,prominence=8 if lead else 19,height=threshold,distance=16)[0]
        ix=ix[(ix>70)&(ix<730)]
        if lead:
            # A broad highlight midway between seams can have high
            # prominence. A 41 mm cap projects to only 2.2 pixels and
            # has dark edges. Require that local contrast on both runs.
            contrast=profile[ix]-(profile[ix-4]+profile[ix+4])/2
            ix=ix[contrast>20]
            expected=399.5+np.arange(-10,11)*pitch*focal/(21-level)
            assert len(ix)==21 and np.max(abs(ix-expected))<1.5
        print(name,len(ix),'bars, median spacing',np.median(np.diff(ix)),'px')
        assert len(ix)==count
        assert np.max(abs(np.diff(ix)-pitch*focal/(21-level)))<2.1


def frontage():
    # Rectify the four main wall corners in the museum's 1024 x 661
    # photograph and the fixed 1200 x 800 render. The mark on the left
    # is partly hidden by a tree. Only check horizontal opening positions.
    def rectify(corners,points):
        rows=[]
        rhs=[]
        for (x,y),(u,v) in zip(corners,[(0,1),(1,1),(1,0),(0,0)]):
            rows.extend([[x,y,1,0,0,0,-u*x,-u*y],[0,0,0,x,y,1,-v*x,-v*y]])
            rhs.extend([u,v])
        m=np.r_[np.linalg.solve(rows,rhs),1].reshape(3,3)
        q=np.c_[points,np.ones(len(points))]@m.T
        return q[:,0]/q[:,2]

    ref=rectify([(65,270),(895,229),(895,605),(68,555)],
                [(166,410),(353,410),(498,410),(730,410)])
    r,g,b=read('build/museum.png')[:,459:536]
    coverage=((r<97)&(g<105)&(b<112)).mean(0)
    centres=[]
    for x in [250,490,670,936]:
        mask=np.where(coverage[x-60:x+60]>.16)[0]+x-60
        assert 60<mask.max()-mask.min()<107
        centres.append(((mask.min()+mask.max())/2,497))
    game=rectify([(117,307),(1090,268),(1110,700),(102,670)],centres)
    print('Opening centre offsets (% of wall width)',np.round((game-ref)*100,2))
    assert np.max(abs(game-ref))<.03


if __name__=='__main__':
    survey()
    roof()
    frontage()
