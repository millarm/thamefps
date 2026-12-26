"""Check shop captures, street reflections and two depth planes on Chinnor Road."""
import json
from pathlib import Path
import warnings

import numpy as np
import rasterio
from rasterio.errors import NotGeoreferencedWarning
from scipy.ndimage import map_coordinates
from annexes import divide


def load(name):
    return json.loads(Path(name + '.json').read_text())


def read(path, region=None):
    with warnings.catch_warnings():
        warnings.simplefilter('ignore', NotGeoreferencedWarning)
        with rasterio.open(path) as src:
            return src.read([1, 2, 3], window=region).astype(float)


def height(p, elevation):
    x, y = p / 10 + [155, 110]
    i, j = int(x), int(y)
    x -= i
    y -= j
    a, b = elevation[j, i:i+2]
    c, d = elevation[j+1, i:i+2]
    if x+y <= 1:
        return (1-x-y)*a + x*b + y*c
    return (x+y-1)*d + (1-x)*c + (1-y)*b


def check_kiosk(elevation):
    # Project the door bars from the straight-on camera and the ground
    # height at each end. No fit to the output image.
    along = np.array([16.06, 15.66])
    along /= np.linalg.norm(along)
    centre = [-1.99, -1.94] + 2.26*along[::-1]*[1, -1] - 12.17*along
    eye = height(centre-3.75*along, elevation) + 1.67
    above = eye - height(centre, elevation) - .161
    r, g, b = read('build/kiosk-door.png')
    assert r.shape == (800, 1200)
    red = (r > 93) & (r > g*1.65) & (r > b*1.55)
    strength = red[:, 560:640].mean(axis=1)
    focal = 400 / np.tan(np.deg2rad(49/2))
    angle = np.arctan((.222 + .218*np.arange(9) - above)/(3.75-.454))
    expected = 400 - focal*np.tan(angle+.058)
    # Use the narrow red rails, excluding the broader top and bottom trim.
    bands = expected[1:8].round().astype(int)
    scores = strength[bands]
    assert scores.min() > .85, scores
    centres = ((expected[1:]+expected[:-1])/2).round().astype(int)
    # Check the two margin bars, then the open middle light. The lower
    # glass can reflect the red floor, so use the upper four lights here.
    for y in centres[-4:]:
        assert red[y, 544:553].sum() >= 3 and red[y, 647:656].sum() >= 3
        assert red[y, 560:640].mean() < .25
    r, g, b = read('build/kiosk-glass.png')
    cabinet = (g > r*1.1) & (g > b*1.06) & (g > 50)
    assert cabinet[120:375, 460:735].sum() > 8000
    print('K6 rail coverage', scores, 'and visible cabinet pixels', cabinet[120:375, 460:735].sum())


def check_displays():
    # Compare both meshes with the same empty shelving behind the glass.
    full, flat, empty = [read(f'build/stock-{name}.png') for name in ('full', 'flat', 'empty')]
    assert full.shape == flat.shape == empty.shape == (3, 512, 1024)
    changed = (abs(full-empty).max(0) > 5) | (abs(flat-empty).max(0) > 5)
    assert changed.sum() > 40000
    error = abs(full-flat).sum()/abs(full-empty).sum()
    correlation = np.corrcoef((full-empty)[:, changed].ravel(), (flat-empty)[:, changed].ravel())[0, 1]
    print(f'Shelf LOD, {changed.sum()} pixels, relative error {error:.3f}, correlation {correlation:.3f}')
    assert error < 0.30 and correlation > 0.72

    # The upper row by the Superdrug entrance has a printed bottle.
    # Check that the ink and paper survive both shelf representations.
    for image in (full, flat):
        body = image[:, 168:198, 291:300].mean(axis=0)
        edges = np.abs(np.diff(body, axis=0))
        print('Pharmacy label, fraction of strong vertical changes', round((edges > 18).mean(), 3))
        assert (edges > 18).mean() > 0.20

    # A pale cap, sloped shoulders and oval paper label on the rightmost
    # blue bottle behind the supermarket window. The previous box had
    # almost uniform brightness across the entire top of this region.
    pane = read('build/mirror-shop-clear.png').mean(axis=0)
    cap = pane[577:585, 922:971].mean(axis=0)
    width = np.count_nonzero(cap > 110)
    paper = pane[625:633, 941:955].mean()
    neck = pane[601:611, 941:955].mean()
    print('Supermarket cap width and paper contrast', width, round(paper-neck, 1))
    assert 15 < width < 30 and paper-neck > 32
    assert min(cap[16:32]) > 115 and max(cap[:8].max(), cap[-8:].max()) < 95

    # Hand-read centres in the Fields Commercial marketing photograph,
    # scaled to 840 px wide. Locate openings by colour against the brick
    # piers. Each strip spans a whole frontage, not individual search boxes.
    im = read('build/parade-photo.png')
    assert im.shape == (3, 528, 840)
    for a, b, left, right, expected in [(182, 239, 90, 296, [135, 195, 255]),
                                       (235, 266, 326, 551, [340, 397, 456, 514])]:
        red = (im[0]-im[2])[a:b, left:right].mean(axis=0)
        edges = np.flatnonzero(np.diff(np.r_[False, red < 25, False]))
        spans = edges.reshape(-1, 2)
        centres = left + spans[np.diff(spans, axis=1).ravel() > 12].mean(axis=1)
        assert len(centres) == len(expected)
        delta = centres-expected
        print(f'Front window offsets in pixels {delta}')
        assert max(abs(delta)) < 16 and max(abs(np.diff(delta))) < 6

    # Dark end posts against the pavement, below the posters. The bench,
    # bin and utility cabinet are separate from the two outer posts.
    shade = im[:, 370:378].mean(axis=(0, 1))
    columns = np.flatnonzero(shade[125:338] < 60)+125
    print('Shelter outer posts', columns.min(), columns.max())
    assert abs(columns.min()-169) < 10 and abs(columns.max()-319) < 10


def check_corner_reflection():
    # The leftmost café return looks across a narrow gap at the wall of
    # the Greyhound passage. A correct centre view contains no sky or road.
    # Predict the mortar spacing across a 90 degree view from the two
    # mapped edges, the 95 mm camera offset and the 78 mm brick courses.
    pts = np.array(next(b['points'] for b in load('town')['buildings'] if b['id'] == 1038773734))
    u = pts[7]-pts[8]
    centre = pts[8] + u/4
    u /= np.linalg.norm(u)
    out = u[::-1]*[-1, 1]
    wall = pts[9]-pts[8]
    normal = wall[::-1]*[-1, 1]/np.linalg.norm(wall)
    facing = -.625*u + .465*out
    facing /= np.linalg.norm(facing)
    right = facing[::-1]*[-1, 1]
    eye = centre - 3.2175*u + .3675*out + .095*facing
    gap = abs((eye-pts[8]) @ normal)
    assert .35 < gap < .37
    rgb = read('Reflections.jpg', rasterio.windows.Window(10*512, 7*512, 512, 512))
    image = rgb.mean(axis=0)
    assert image.std() > 7 and (rgb[0]-rgb[2]).mean() > 12
    def pitch(x):
        return .078*256*abs((facing + right*(x-256)/256) @ normal)/gap

    periods = []
    for x in range(140, 421, 40):
        predicted = pitch(x)
        # Rectify the oblique wall before averaging. A horizontal row
        # otherwise mixes different brick courses at the top and bottom
        # of each strip, obscuring the mortar signal in deep shade.
        columns = np.arange(x-10, x+10)
        scale = np.array([pitch(i+.5)/predicted for i in columns])
        rows = np.arange(512)-255.5
        rows = rows[abs(rows)*scale.max() <= 255.5]
        y = rows[:, None]*scale+255.5
        strip = map_coordinates(image, [y, np.broadcast_to(columns, y.shape)], order=1).mean(axis=1)
        spectrum = 2*abs(np.fft.rfft(strip-strip.mean(), n=8192))/len(strip)
        peak = 107 + np.argmax(spectrum[107:349])
        periods.append((predicted, 8192/peak, spectrum[peak]))
    predicted, measured, strength = np.array(periods).T
    print('Passage reflection, predicted and measured brick spacing (px)',
          predicted.round(1), measured.round(1))
    assert np.count_nonzero((abs(measured-predicted) < 1.5) & (strength > 2)) >= 7


def check_joins():
    # Test the production materials with a red / green / blue panorama.
    # Both sides must survive, with multiple samples between their plateaux.
    for kind in ('home', 'shop'):
        stem = f'build/join-{kind}-'
        for side, expected in [('left', (1, 0)), ('right', (2, 1))]:
            for distance in ('near', 'middle', 'far'):
                name = f'{side}-{distance}'
                strip = read(stem + name + '.png')[:, 28:36, 160:352].mean(axis=1)
                before, after = strip[:, 0], strip[:, -1]
                assert (before.argmax(), after.argmax()) == expected
                contrast = np.abs(after - before).max()
                peak = np.abs(np.diff(strip, axis=1)).max()
                centre = np.abs(strip[:, 95] - strip[:, 96]).max()
                print(kind, name, 'range', contrast, 'largest step', peak, 'centre', centre)
                assert contrast > 50 and peak < 0.30 * contrast and centre < 0.14 * contrast
        black, magenta = [read(f'{stem}border-{i}.png') for i in range(2)]
        assert black[1].mean() > 95 and np.array_equal(black, magenta), kind


def check_moving_glass():
    # The target sits BEHIND the camera. Project its warning lens from
    # the virtual eye at -2.7 m using the 36 degree vertical field of view.
    focal = 384 / np.tan(np.deg2rad(18))
    distance = 2.7 + 5.7 - 0.33
    y, x = np.indices((768, 1024))
    for kind in ('home', 'shop'):
        stem = f'build/mirror-{kind}-'
        clear = read(stem + 'clear.png')
        if kind == 'shop':
            # Upper window opposite the supermarket. The older 256 px face
            # merged the two light vertical bars into the dark pane.
            line = clear[:, 258:273].mean(axis=(0, 1))
            pane = line[815:821].mean()
            bars = [line[x-2:x+3].max() - pane for x in (809, 825)]
            print('Reflected window bar contrast', np.round(bars, 1))
            assert min(bars) > 15
        blocked = read(stem + 'blocked.png')
        assert np.array_equal(blocked, clear), kind
        for sign, tag in [(-1, 'left'), (1, 'right')]:
            delta = read(stem + tag + '.png') - clear
            cx = 511.5 + sign * focal * .65 / distance
            cy = 383.5 - focal * .18 / distance
            lens = (delta[0] - delta[1] > 28) & (np.hypot(x-cx, y-cy) < 32)
            dx, dy = x[lens].mean() - cx, y[lens].mean() - cy
            print(kind, tag, 'lens pixels', lens.sum(), 'centre error', round(dx, 2), round(dy, 2))
            assert lens.sum() > 425 and np.hypot(dx, dy) < 7
            # The clear and blocked pictures match exactly, so a small
            # difference is enough to show a dark hull before a dark house.
            changed = np.max(np.abs(delta), axis=0) > 5
            assert changed.sum() > 3800
            assert np.max(abs(x[changed] - cx)) < 185 and np.max(abs(y[changed] - cy)) < 70
            # The horizontal timber rail stays in front of the reflected hull.
            if kind == 'home':
                assert not changed[345:361].any()


def kept(group, full, count):
    """The street files draw some of these fronts again without their old views."""
    assert group <= full and len(group) == count, (len(group), sorted(group-full))
    return len(group)


def check():
    check_moving_glass()
    check_joins()
    check_displays()
    # A probe between two walls previously returned a near-uniform grey
    # square (4.5 levels RMS contrast). Read one row of frontages at a time.
    contrast = []
    for row in range(15):
        strip = rasterio.windows.Window(0, row*512, 6144, 512)
        grey = read('Reflections.jpg', strip).mean(axis=0)
        contrast.extend(grey.reshape(512, 12, 512).std(axis=(0, 2)))
    # The street files drew 23 of the shop fronts again with views of their
    # own, which leaves 60 probes of three views each.
    assert len(contrast) == 180
    check_corner_reflection()
    for i, value in enumerate(contrast):
        if i != 94:
            assert value > 15, f'Check enclosed shop capture {i}'
    print(f'{len(contrast)} shop, kiosk and shelter views, including the passage wall')

    survey = load('survey')
    homes = load('homes')
    sites = load('outer')['sites']
    restored = {str(r['building']['id']): r['home'] for r in sites}
    assert len(restored) == len(sites) == 18 and not restored.keys() & homes.keys()
    homes.update(restored)
    town = load('town')
    divide(town, survey, homes)
    buildings = town['buildings'] + [r['building'] for r in sites] + survey['buildings']
    assert homes.pop('9000001207')['style']=='south'
    for key in ['9000000470','9000000475']:
        assert homes.pop(key)['style']=='lea'
    atlas = every = load('Streetscape')
    # Shared views of the rebuilt streets have a name in common.
    atlas = [key for key in atlas if not key.startswith('street-kit/')]
    names = [str(b['id']) for b in buildings if str(b['id']) in homes]
    # The street files draw the fronts of the homes that have no view here.
    drawn = set(names)-set(atlas)
    print(len(drawn), 'homes drawn by the street files')
    assert len(names) == len(homes)
    names = [key for key in names if key not in drawn]
    assert [key for key in atlas if key.isdigit()] == names
    assert len(set(atlas)) == len(atlas)
    assert sum(key.startswith('bell/') for key in atlas) == 8
    garages = load('garages')
    streets = [key for key in atlas if key.startswith('street/')]
    assert {k for k in atlas if k.startswith('bird/')} == {'bird/front','bird/lane','bird/door',
        'bird/oriel-0-rear','bird/oriel-0-square','bird/oriel-1-rear','bird/oriel-1-square'}
    assert {k for k in atlas if k.startswith('bells/')} == {
        'bells/gable','bells/front','bells/lane','bells/west','bells/court'}
    assert {k for k in atlas if k.startswith('corner/')} == {
        'corner/garden','corner/road','corner/church','corner/gable','corner/brick','corner/back'}
    assert {k for k in atlas if k.startswith('barns/')} == {
        'barns/east','barns/hall','barns/entrance','barns/rooms','barns/west','barns/north'}
    assert {"street/950078072/5","street/950078071/1","street/950078068/1","street/950078068/0"}.issubset(streets)
    # The divided block by the Mays Field road has a front view for each house.
    assert {'9000001324','9640000578','9640000580'}.issubset(atlas)
    # The Hazelton Close cottages now use dedicated street and garden probes.
    assert not any(k.startswith('street/9000001127/') for k in streets)
    assert not any(k.startswith("street/9000001133/") for k in streets)
    assert not any(k.split('/')[1] in ('9000001037','9000001039') for k in streets)
    swan_lane={k for k in atlas if k.startswith('swan-lane/')}
    assert swan_lane == {
        f'swan-lane/{i}-{side}' for i in range(6) for side in ('court','rear','gable')
        if side!='gable' or i%3!=1}
    assert {k for k in atlas if k.startswith('bakery/')} == {'bakery/front','bakery/door','bakery/lane','bakery/wing'}
    # Ordinary end walls carry one small landing window or none, so they need
    # no reflection view. Rear and street walls of the same houses keep theirs.
    footprints = {str(b['id']): b['points'] for b in buildings}
    for name, h in homes.items():
        if name not in footprints:
            continue
        front = np.subtract(h['b'], h['a'])
        front /= np.linalg.norm(front)
        plan = footprints[name]
        for i, p in enumerate(plan):
            if f'street/{name}/{i}' not in streets:
                continue
            # Winding decides whether the capture is indexed by either end.
            # World.swift treats a wall as an end wall below a cosine of 0.5.
            sides = [np.subtract(q, p) for q in (plan[i-1], plan[(i+1) % len(plan)])]
            assert any(abs(np.dot(d, front)) >= .5*np.linalg.norm(d) for d in sides if np.any(d)), (name, i)
    assert not any(k.startswith('street/97010000') for k in streets)
    assert len(set(streets)) == 231 and not any(k.split('/')[1] in garages for k in streets)
    assert {key for key in atlas if key.startswith('east/')} == {'east/107', 'east/108', 'east/109'}
    assert {key for key in atlas if key.startswith('greyhound/')} == {'greyhound/upper', 'greyhound/court'}
    assert {key for key in atlas if key.startswith('bazaar/')} == {'bazaar/1038739039', 'bazaar/1038739040'}
    assert sum(key.startswith('bay112/') for key in atlas) == 3
    assert sum(key.startswith('high/') for key in atlas) == 8
    assert sum(key.startswith('office/') for key in atlas) == 24
    backs = {'marston/'+key for key, plan in homes.items() if plan.get('marston')}
    assert len(backs) == 13 and {key for key in atlas if key.startswith('marston/')} == backs
    assert {key for key in atlas if key.startswith('swan/')} == {
        'swan/hotel', 'swan/return', 'swan/6', 'swan/8', 'swan/10', 'swan/13', 'swan/15', 'swan/17', 'swan/19'}
    assert {key for key in atlas if key.startswith('upper/')} == {
        f'upper/{n}' for n in (5, 6, 7, 8, 10, 12, 13)}
    assert {key for key in atlas if key.startswith('horse/')} == {'horse/front','horse/lane'}
    hall = {f'hall/{side}/{bay}' for side in ('cornmarket', 'buttermarket') for bay in range(5)}
    assert {key for key in atlas if key.startswith('hall/')} == hall
    bertie = {f'bertie/{i}' for i in range(9,18)}
    assert {key for key in atlas if key.startswith('bertie/')} == bertie
    end = {f'bertie-end/{i}' for i in range(3)}
    assert {key for key in atlas if key.startswith('bertie-end/')} == end
    crescent = set()
    for block in load('crescent')['blocks']:
        if block['height'] < 6:
            continue
        plan = np.array(block['points'])
        for i, length in enumerate(np.linalg.norm(np.roll(plan,-1,axis=0)-plan,axis=1)):
            if block['id']==9200000100 and i==len(plan)-1:
                continue  # blank eastern flank above the garage link
            if length > 3.5:
                crescent.add(f"crescent/{block['id']}/{i}")
    assert len(crescent)==27 and {key for key in atlas if key.startswith('crescent/')} == crescent
    assert {key for key in atlas if key.startswith("park/")} == {"park/pavilion"}
    coach={f'coach/{i}' for i in range(9200000110,9200000113)}
    assert {key for key in atlas if key.startswith("coach/")} == coach
    park_row={f'park-{side}/{i}' for side in ('street','rear') for i in range(12)}
    kept({k for k in atlas if k.startswith(('park-street/','park-rear/'))},park_row,2)
    union=set()
    for i in range(1,16):
        sides={3:range(4),4:range(4),5:[1],6:[0,2],8:[0,2,3],13:[0,1,2],15:[0,1,3]}.get(i,[1,3])
        for j in sides:
            for span in range(2 if (i,j) in [(3,1),(4,3)] else 1):
                union.add(f'union/{i}/{j}/{span}')
    kept({k for k in atlas if k.startswith('union/')},union,38)
    oxford={f'oxford/{j}' for j in range(26) if j not in {1,3,7,9,11,14}}
    oxford.update(['oxford/dormer/0','oxford/dormer/1'])
    kept({k for k in atlas if k.startswith('oxford/')},oxford,22)
    court={f'summersbee/{j}' for j in range(19)}
    kept({k for k in atlas if k.startswith('summersbee/')},court,19)
    windmill={f'windmill/{j}' for j in range(13)}
    kept({k for k in atlas if k.startswith('windmill/')},windmill,13)
    lodges={'lodge/0/2','lodge/0/4','lodge/1/4','lodge/1/6'}
    lodges.update(f'union-east/{i}/{j}' for i,faces in enumerate([[0,2,3],[0],[0,2],[0,2],[0,1,2],[0,2,3]]) for j in faces)
    kept({k for k in atlas if k.startswith(('lodge/','union-east/'))},lodges,12)
    seymour={f'seymour/{i}/rear' for i in [0,1,3,4,5,6,7]}
    seymour.update(f'seymour/{i}/bay-{k}-{j}' for i in [0,3] for k in range(2) for j in range(3))
    seymour.update(f'seymour/{i}/{face}' for i,face in enumerate(['street','engine','link','street','court','corner','','court']) if face)
    seymour.update(['seymour/3/end','seymour/7/end','seymour/8/garden'])
    kept({k for k in atlas if k.startswith('seymour/')},seymour,29)
    gas={f'gas/{i}/street-{j}' for i,count in enumerate([10,2]) for j in range(count)}
    gas.update(f'gas/0/rear-{j}' for j in range(0,10,2))
    gas.update(['gas/1/end','gas/2/house','gas/2/garden'])
    gas.update(f'gas/{j}/return' for j in range(4,10))
    kept({k for k in atlas if k.startswith('gas/')},gas,26)
    keys={'keys/0/gable','keys/0/park','keys/4/stores'}
    keys.update(f'keys/{i}/bay-{j}' for i,count in [(1,7),(2,1),(3,3)] for j in range(count))
    kept({k for k in atlas if k.startswith('keys/')},keys,14)
    park_court={f'park-court/{i}/bay-{j}' for i,count in enumerate([2,1,1,1,2,2,2,3,1,2,3]) for j in range(count)}
    park_court.update(f'park-court/{i}/rear' for i in [*range(6),*range(10,14),15])
    park_court.update(['park-court/7/drive','park-court/7/return'])
    park_court.update('park-court/garden-'+k for k in ['west','left','right','oriel','gable','entry','side'])
    park_court.update(f'park-court/garden-{k}-{j}' for k in ['lower','upper'] for j in range(3))
    kept({k for k in atlas if k.startswith('park-court/')},park_court,17)
    westgate={f'westgate/{i}/{side}-{j}' for i,count in enumerate([3,2,4]) for j in range(count) for side in ('street','yard')}
    kept({k for k in atlas if k.startswith('westgate/')},westgate,18)
    corbetts={f'corbetts/{i}/{side}-{j}' for i,count in enumerate([3,2,3]) for j in range(count) for side in ('front','back')}
    kept({k for k in atlas if k.startswith('corbetts/')},corbetts,16)
    terrace={f'wellington/{i}/{side}' for i in range(9) for side in ('garden','street')}
    kept({k for k in atlas if k.startswith('wellington/')},terrace,12)
    grain={'grain/neighbour'}|{f'grain/street-{i}' for i in range(4)}
    # Courtyard indices are centred on the gable, with -1 at the south end.
    grain.update(f'grain/court-{i}' for i in (-1,0,1))
    grain.update(f'grain/balcony-{i}' for i in range(2))
    kept({k for k in atlas if k.startswith('grain/')},grain,10)
    michaelis={f'michaelis/{i}-{side}' for i in range(5) for side in ('front','rear')}
    michaelis.update(['michaelis/2-dormer','michaelis/4-bay'])
    kept({k for k in atlas if k.startswith('michaelis/')},michaelis,12)
    moats={'moats/'+k for k in ['0-front','0-side','0-rear','1-front','1-side','2-porch','3-garden','4-garden']}
    moats.update('moats/'+k for k in ['5-front','5-rear','5-gable','6-return','7-return','7-link'])
    kept({k for k in atlas if k.startswith('moats/')},moats,14)
    burgage={'burgage/'+k for k in ['0-back','0-court','0-end','1-gable','2-front','2-rear',
                                    '3-front','3-rear','4-bays','4-garden','5-back','5-court','6-entry']}
    kept({k for k in atlas if k.startswith('burgage/')},burgage,13)
    mercian={'mercian/'+str(i)+'-'+face for i in range(4) for face in ['front','rear','side']}
    kept({k for k in atlas if k.startswith('mercian/')},mercian,12)
    lea={'lea/'+str(i)+'-'+face for i in range(5) for face in ['front','rear']}
    kept({k for k in atlas if k.startswith('lea/')},lea,10)
    sharman={'sharman/'+str(i)+'-'+face for i in range(15) for face in ['a','b']}
    sharman.remove('sharman/6-b')
    sharman.update({'sharman/0-left','sharman/0-right','sharman/3-end','sharman/6-end','sharman/11-end'})
    kept({k for k in atlas if k.startswith('sharman/')},sharman,34)
    leisure={'leisure/'+key for key in ('entry','wing','pool','south','annex')}
    kept({k for k in atlas if k.startswith('leisure/')},leisure,5)
    # A street file now draws the office on St Andrews Court.
    assert not any(k.startswith('court/') for k in atlas)
    assert not any('/1273590942/' in k for k in streets)
    upper_row={f'upper-row/{k}' for k in ('office','nags','wide','smarts','blue','cottages','bay','corner')}
    kept({k for k in atlas if k.startswith('upper-row/')},upper_row,8)
    upper_north={f'upper-north/{k}' for k in ('cream','long','doors','tall','cafe','flintLeft','flintRight','white','tan','pilasters','tower','gabled','bakery','arches','dormers','turn')}
    kept({k for k in atlas if k.startswith('upper-north/')},upper_north,16)
    # The narrow brick house on Wellington Street has its own front.
    assert {k for k in atlas if k.startswith('rows/')}=={'rows/12'}
    # Views of the detailed models listed above.
    assert len(atlas) == 1+len(names)+len(streets)+550, len(atlas)-1-len(names)-len(streets)
    # Look for cameras buried in walls. Some narrow courts face a wall,
    # so check the three outward directions together as well as head-on.
    plain = []
    with warnings.catch_warnings():
        warnings.simplefilter('ignore', NotGeoreferencedWarning)
        with rasterio.open('Streetscape.jpg') as src:
            assert src.shape == (96*((len(every)+35)//36), 96*108)
            for row in range((len(every)+35)//36):
                cells = src.read(window=rasterio.windows.Window(0, row*96, 96*108, 96))
                grey = cells.mean(axis=0).reshape(96,36,3,96)
                for k, key in enumerate(every[row*36:row*36+36]):
                    if key.isdigit():
                        continue
                    contrast = grey[:,k].std(axis=(0,2))
                    if key.startswith('street-kit/'):
                        plain.append((max(contrast), key))
                        continue
                    if key in ('street/9000001150/3', 'street/152403944/3', 'bells/lane'):
                        # These side windows face a plain wall across a passage or lane.
                        # A buried camera would lose the views to either side too.
                        assert min(contrast[0], contrast[2]) > 25, (key, contrast)
                        continue
                    assert contrast[1] > 8 and max(contrast) > 18, (key, contrast)
                    if key.startswith('bell/'):
                        assert min(contrast) > 22, (key, contrast)
    print(len(plain), 'views on rebuilt streets, plainest', [(round(float(c),1), k) for c, k in sorted(plain)[:12]])
    print(sum(c < 12 for c, k in plain), 'below 12', sum(c < 18 for c, k in plain), 'below 18')
    print(f'Checked {len(streets)+75} town-centre, 13 Marston rear, 24 office, 12 Bertie Road and {len(crescent)+len(coach)} Crescent captures in three directions each')
    elevation = np.array(survey['elevation']).reshape(-1, 311)/100
    check_kiosk(elevation)
    key = '766732854'
    j = every.index(key)
    strip = rasterio.windows.Window(j % 36 * 288, j // 36 * 96, 288, 96)
    tiles = read('Streetscape.jpg', strip)
    row = homes[key]
    a, b = np.array(row['a']), np.array(row['b'])
    length = np.linalg.norm(b-a)
    u = (b-a)/length
    n = np.array([-u[1], u[0]])
    centre = row['splits'][0]*0.276
    focal = 384/np.tan(np.deg2rad(25.5))
    frame, pendant = [], []
    for name, shift in [('left', -0.65), ('centre', 0), ('right', 0.65)]:
        data = read('build/sash-' + name + '.png')
        assert data.shape == (3, 768, 1024)
        eye = a + u*(centre+shift) + n*2.4
        pane_x = 512 - shift*focal/2.342

        # Locate the outer edge of the light left jamb and the dark cord.
        line = data[:, 200:240].mean(axis=(0, 1))
        cols = np.arange(len(line))
        jamb = np.where((line > 190) & (abs(cols-(pane_x-218)) < 22))[0]
        # Select the widest run so pale header bricks cannot move the edge.
        jamb = max(np.split(jamb, np.where(np.diff(jamb) > 1)[0]+1), key=len)
        assert len(jamb) >= 16
        frame.append(jamb.min())
        # Reject the curved curtain edge by requiring a straight dark line.
        band = data[:, 173:235].mean(axis=0)
        # Relative contrast keeps the detector stable where the reflected
        # roof darkens the glass behind the cord.
        surround = (np.roll(band, 5, axis=1)+np.roll(band, -5, axis=1))/2
        contrast = (surround-band)/np.maximum(surround, 1)
        contrast = np.percentile(contrast, 20, axis=0)
        cord = np.where((contrast > 0.08) & (abs(cols-(531-shift*focal/4.062)) < 19))[0]
        assert 2 <= len(cord) <= 7
        pendant.append(cord.mean())

        # Independent pixel-to-atlas projection over the upper light, using
        # the known camera translation, vertical FOV and terrain at both eyes.
        y, x = np.mgrid[174:320, int(pane_x)-78:int(pane_x)+79]
        sx, sy = (x+0.5-512)/focal, (384-y-0.5)/focal
        dx = centre + shift + sx*2.342 - length/2
        dy = height(eye, elevation)+1.58 + sy*2.342 - height((a+b)/2, elevation)-2.67
        z = 19/np.sqrt(1+sx*sx+sy*sy)
        horizontal = -(sx+dx/z)
        vertical = sy+dy/z
        face = np.sign(horizontal)*(abs(horizontal) > 1)
        scale = np.maximum(abs(horizontal), 1)
        px = 47.5 + 96*(1+face) + 48*np.where(face != 0, -face/scale, horizontal)
        py = 47.5 - 48*vertical/scale
        expected = map_coordinates(tiles[2]-tiles[0], [py, px], order=1)
        actual = data[2, y, x] - data[0, y, x]
        # The lamp, its cord and the picture on the back wall are inside the
        # room, so they are not part of the reflection.
        cord_x = 531-shift*focal/4.062
        inside = ((abs(x-cord_x) < 54) & (y > 244) & (y < 312)) | (abs(x-cord_x) < 6)
        inside |= (y > 300) & (x > cord_x-100) & (x < cord_x+37)
        assert inside.mean() < .45
        correlation = np.corrcoef(expected[~inside], actual[~inside])[0, 1]
        print(name, 'reflected blue minus red correlation', round(correlation, 3))
        assert correlation > 0.80
    for label, coords, expected in [('frame', frame, 2.287), ('pendant', pendant, 4.062)]:
        measured = 1.30*focal/(coords[0]-coords[2])
        print(label, 'depth from disparity (m)', round(measured, 3))
        assert abs(measured-expected) < 0.055
        assert abs(coords[1]-(coords[0]+coords[2])/2) < 3


if __name__ == '__main__':
    check()
