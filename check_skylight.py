"""Audit the Metal horizon texture and compare matched street cameras."""
import argparse
import json
from pathlib import Path

import numpy as np
from check_windows import read


def check_field():
    path = Path('build/skyfield.bin')
    assert path.stat().st_size == 3200*2304*2*4
    sky = np.memmap(path, dtype=np.uint8, mode='r', shape=(2, 2304, 3200, 4))
    # Angular mean must decrease with height. Both samples carry the same
    # terrain datum. Check the texture against the actual game survey.
    assert np.all(sky[1, :, :, 0] <= sky[0, :, :, 0])
    assert np.array_equal(sky[0, :, :, 3], sky[1, :, :, 3])
    grid = np.array(json.loads(Path('survey.json').read_text())['elevation']).reshape(225, 311)
    z, x = np.mgrid[0:224, 0:310]
    actual = sky[0, 52+z*10, 50+x*10, 3].astype(float)*32/255-16
    expected = (.90*grid[:-1, :-1]+.05*grid[:-1, 1:]+.05*grid[1:, :-1]-grid[110, 155])/100
    assert np.max(abs(actual-expected)) < .064

    def along(p, n):
        q = p+n*.82+[1599.5, 1151.5]
        i, j = np.floor(q).astype(int)
        x, y = q-[i, j]
        taps = sky[:, j:j+2, i:i+2].astype(float)/255
        row = taps[:, 0]*(1-y)+taps[:, 1]*y
        s = row[:, 0]*(1-x)+row[:, 1]*x
        return np.clip(s[:, 0]+np.pi*.5*((s[:, 1:3]-.5)@n), 0, 1)

    # Real gables facing each other across two narrow gaps, versus the
    # same houses' front walls. Use geometry from the packaged footprints.
    plans = {b['id']: np.array(b['points']) for b in json.loads(Path('survey.json').read_text())['buildings']}
    street, passage = [], []
    for key in [9000001275, 9100012752, 9100012753]:
        a, b, c, _ = plans[key]
        u = (b-a)/np.linalg.norm(b-a)
        n = u[::-1]*[-1, 1]
        street.append(along((a+b)*.5, n))
        if key != 9100012753:
            passage.append(along((b+c)*.5, u))
    street, passage = np.array(street), np.array(passage)
    print('Arnold Way sky loss at 1 and 5 m, street', street.round(3), 'gaps', passage.round(3))
    assert street.max() < .18 and passage[:, 0].min() > .65
    assert (passage[:, 0]-passage[:, 1]).min() > .30


def compare(before):
    def loss(name):
        return (read(before/(name+'.png'))-read('build/'+name+'.png')).mean(0)

    passage = loss('bell-passage')
    court = loss('swan-court')
    house = loss('arnold-centre')
    # Both sides of the covered passage, the left brick return in the
    # court and the gable beside the blue garage should lose diffuse light.
    for patch in [passage[240:490, 180:300], passage[280:480, 740:825],
                  court[340:510, 85:180], house[410:550, 147:203]]:
        print('Median wall RGB reduction', round(float(np.median(patch)), 2))
        assert 6 < np.median(patch) < 34
    # Sky, paving and the sunlit part of the street-facing wall.
    for patch in [court[28:140, 485:585], court[670:750, 430:750], house[455:525, 815:852]]:
        print('Control median absolute change', np.median(abs(patch)))
        assert np.median(abs(patch)) < 2


if __name__ == '__main__':
    parser = argparse.ArgumentParser()
    parser.add_argument('--before', type=Path)
    args = parser.parse_args()
    check_field()
    if args.before:
        compare(args.before)
