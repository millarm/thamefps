"""Measure changes in fixed gameplay and High Street captures with contact light."""
from pathlib import Path
import argparse
import numpy as np
from check_windows import read


def compare(control, current):
    def difference(name):
        before=read(control/(name+'.png'))
        after=read(current/(name+'.png'))
        assert before.shape==after.shape
        loss=(before-after).mean(0)
        # Multiplicative blend in linear space cannot brighten objects.
        assert (loss < -1).mean()<.0001
        return loss

    def unchanged(label,region):
        print(label,'max absolute change',round(float(abs(region).max()),2))
        assert abs(region).max()<=1

    sign=difference('thatch-sign')
    unchanged('Open sky',sign[:180,:450])
    unchanged('Board above the raised lettering',sign[210:230,662:716])
    unchanged('Board below the lettering',sign[315:343,662:716])
    wall=sign[340:375,987:1060]
    # Two strips of the same pale infill between the timbers. The first
    # follows the sloping lower rail, the second is in the open centre.
    x=np.arange(962,1090)
    y=np.rint(425-(x-925)*.15).astype(int)
    edge=sign[y[:,None]-np.arange(3,10),x[:,None]]
    print('Rail contact and open plaster, mean loss',round(edge.mean(),2),round(wall.mean(),2))
    assert 8<edge.mean()<44 and wall.mean()<2
    street=difference('street')
    unchanged('Sight and weapon',street[404:490,611:684])
    unchanged('Distant sky',street[31:111,255:775])
    unchanged('Open road',street[463:540,232:346])
    for name in ['stop-1','stop-10','museum','thatch']:
        loss=difference(name)
        coverage=(loss>4).mean()
        print(name,'coverage',round(100*coverage,2),'%')
        assert .015<coverage<.55


if __name__=='__main__':
    parser=argparse.ArgumentParser()
    parser.add_argument('control',type=Path)
    parser.add_argument('--current',type=Path,default=Path('build'))
    args=parser.parse_args()
    compare(args.control,args.current)
