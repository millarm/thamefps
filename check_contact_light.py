"""Measure changes in fixed gameplay and High Street captures with contact light."""
from pathlib import Path
from check_frames import MAP_STOPS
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


def compare_samples(control, current):
    """Check a shader revision against fixed captures with shading enabled."""
    if control.samefile(current):
        raise ValueError("Save the reference captures in a separate directory")
    names = ['street', 'museum', 'thatch', 'thatch-sign', 'gameplay', 'map-compact']
    for i in range(1, MAP_STOPS+1):
        names.append(f'stop-{i}')
        names.append({1: 'map', 4: 'map-brook'}.get(i, f'map-stop-{i}'))
    pixels = changed = peak = 0
    for name in names:
        before = read(control / (name + '.png'))
        after = read(current / (name + '.png'))
        if before.shape != after.shape:
            raise ValueError(f'{name} dimensions changed')
        delta = np.abs(after - before).max(axis=0)
        # Allow isolated edge variation. Reject a widespread one-level
        # shift as well as a large local change, even in a single view.
        count = np.count_nonzero(delta)
        peak = max(peak, int(delta.max()))
        if delta.max() > 10 or count > delta.size / 1000:
            y, x = np.unravel_index(delta.argmax(), delta.shape)
            raise ValueError(f'{name} changed at {count}/{delta.size} pixels, '
                             f'peak {delta[y, x]:.0f} at ({x}, {y})')
        changed += count
        pixels += delta.size
    print(f'{len(names)} views, {changed}/{pixels} pixels changed, peak RGB difference {peak}')


if __name__=='__main__':
    parser=argparse.ArgumentParser()
    parser.add_argument('control',type=Path)
    parser.add_argument('--current',type=Path,default=Path('build'))
    parser.add_argument('--equivalent', action='store_true',
                        help='compare two shaded builds at fixed camera positions')
    args=parser.parse_args()
    check = compare_samples if args.equivalent else compare
    check(args.control,args.current)
