"""Check the six fitted Weldon Way homes against the local survey."""
import argparse
import json
from pathlib import Path

import numpy as np
import shapely as sh
from check_roof_group import compare_roofs
from weldon import houses


def read(name, folder=Path('.')):
    return json.loads((folder/(name+'.json')).read_text())


def check(before):
    town=read('town')
    survey=read('survey')
    roofs=read('roofs')
    homes=read('homes')
    buildings=town['buildings']+survey['buildings']
    ids=[row[0] for row in houses]
    plans=[sh.Polygon(next(b['points'] for b in buildings if b['id']==key)) for key in ids]
    other=[sh.Polygon(b['points']).buffer(0) for b in buildings if b['id'] not in ids]
    other.extend(sh.LineString(r['points']).buffer(r['width']/2) for r in town['roads'])
    obstacles=sh.STRtree(other)
    boundary=sh.Polygon(town['boundary']).buffer(0)
    origin=np.array(town['origin'])
    points=(np.loadtxt('build/thame-points.csv',delimiter=',')[:,::-1]-origin)*[69060,-111260]
    road=sh.union_all([sh.LineString(r['points']) for r in town['roads'] if r['name']=='Weldon Way'])
    gardens=sh.points([[p['x'],p['z']] for p in read('gardens')])
    blocks=[]
    for i,(key,block) in enumerate(zip(ids,plans)):
        home=homes[str(key)]
        assert len(np.unique(points[sh.contains_xy(block,*points.T)].round(1),axis=0))==1
        a,b=np.array(home['a']),np.array(home['b'])
        u=(b-a)/np.linalg.norm(b-a)
        n=u[::-1]*[-1,1]
        spec=home['wing']
        centre=a+spec['x']*u
        edge=centre+spec['depth']*n
        wing=sh.LineString([centre,edge]).buffer(spec['half'],cap_style='flat')
        if spec['garage']:
            end=spec['driveEnd']
            assert road.distance(sh.Point(end))<.01
            if spec['depth']>5:
                assert np.dot(np.array(end)-edge,n)>8
            drive=sh.LineString([edge,end]).buffer(1.48,cap_style='flat')
            assert not sh.contains(drive,gardens).any()
            assert boundary.covers(drive) and not any(drive.intersection(p).area>.02 for p in plans)
        area=block.union(wing)
        assert not obstacles.query(area,predicate='intersects').size
        assert boundary.covers(area)
        if i:assert 1.3<blocks[-1].distance(area)<2.4
        blocks.append(area)

    compare_roofs(origin,[810,60],ids,plans,roofs,before,9000000445,.19,26)
    print('Gaps (m)',[round(a.distance(b),2) for a,b in zip(blocks,blocks[1:])])


def check_renders():
    from PIL import Image

    def frame(name):
        image=np.array(Image.open(f'build/weldon-{name}.png').convert('RGB'),dtype=float)
        assert image.shape==(800,1200,3)
        return image

    def skyline(name):
        rgb=frame(name)
        return np.argmax(rgb[:440,:,2]<=rgb[:440,:,0]+14,axis=0)

    # The end gable rises above both eaves. Across the bend the view
    # opens up between the taller, staggered blocks.
    end=skyline('end')
    assert end[400]+38<min(end[300],end[560])
    bend=skyline('bend')
    assert 180<bend[300]<220 and bend[500]>bend[300]+30 and bend[900]<145
    gable=skyline('gable')
    assert gable[300]-gable[500]>45 and gable[900]-gable[800]>70
    # Both panelled garage doors must remain visible from the street.
    r,g,b=frame('street')[554:632,381:474].mean(axis=(0,1))
    assert r>g+18 and r>b+20
    r,g,b=frame('end')[555:700,610:792].mean(axis=(0,1))
    assert b>g+6 and g>r+15
    # Keep vegetation off the approach to the garage by the turning head.
    r,g,b=frame('end')[752:789,635:862].mean(axis=(0,1))
    assert r>g+15 and r>b+15
    print('Verified Weldon Way roof outlines, garage doors and paving in four street views')


if __name__=='__main__':
    parser=argparse.ArgumentParser()
    parser.add_argument('--before',type=Path)
    parser.add_argument('--renders',action='store_true')
    args=parser.parse_args()
    check(args.before)
    if args.renders:check_renders()
