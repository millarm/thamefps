"""Resolve a combined OS outline on Broadwaters Avenue from EA surface returns."""
import numpy as np

STREET = 9000001366
WEST, EAST = 9100013661, 9100013662
# Eaves and ridge above local ground. The west wing is nearly level.
HEIGHTS = {STREET: (5.05, 7.18), WEST: (3.17, 3.17), EAST: (2.79, 3.99)}


def rebuild(buildings, heights):
    block, = [b for b in buildings if b['id'] == STREET]
    assert not any(b['id'] in (WEST, EAST) for b in buildings)
    rear, a, b, far = np.array(block['points'])
    assert np.allclose([rear, a, b, far], [[199.36, 506.54], [195, 518.05],
                                            [207.95, 522.95], [212.30, 511.44]])
    # Keep the original street edge and both outer garden corners. The
    # surface drops to ground between 4.5 and 7.5 m along the back wall.
    left = a + (rear-a)*0.45
    right = b + (far-b)*0.45
    def across(l, r, metres):
        return l + (r-l)*metres/np.linalg.norm(r-l)

    for key, pts in [
        (STREET, [left, a, b, right]),
        (WEST, [rear, left, across(left, right, 4.5), across(rear, far, 4.5)]),
        (EAST, [across(rear, far, 7.5), across(left, right, 7.5), right, far]),
    ]:
        heights[key] = HEIGHTS[key]
        item = dict(id=key, name='', height=HEIGHTS[key][0], points=np.round(pts, 6).tolist())
        if key == STREET:
            block.update(item)
        else:
            buildings.append(item)


def roof(key, candidates):
    base, peak = HEIGHTS[key]
    # The long axis is street-parallel on the house and runs back into
    # the garden on the east wing. Both have a centred ridge.
    kind = 'flat' if base == peak else 'gable'
    parts = next(p for name, p, _ in candidates if name == kind)
    return kind, parts, base, peak-base
