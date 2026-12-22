"""Audit Metal attachment allocations from two live runs and optional render logs."""
import argparse
from pathlib import Path


def allocations(log, tile):
    samples = set()
    sizes = {}
    count = 0
    for line in log.read_text().splitlines():
        if not line.startswith('MSAA storage '):
            continue
        w, h, n, transient, total, multisample = map(int, line.split()[2:])
        key = w, h, n
        count += 1
        samples.add(n)
        assert w > 0 and h > 0 and n in (1, 2, 4), line
        assert transient == (2 if n > 1 and tile else 0), line
        if n == 1 or tile:
            assert multisample == 0, line
        else:
            assert multisample >= 8*w*h*n, line
        # Depth32 and R8 remain readable after the scene pass.
        assert total-multisample >= 5*w*h, line
        assert sizes.setdefault(key, (total, multisample)) == (total, multisample), line
    assert count, f'{log} has no --audit-msaa records'
    print(log, count, 'attachment configurations, sample counts', sorted(samples))
    return sizes


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('private', type=Path)
    parser.add_argument('tile', type=Path)
    parser.add_argument('--render', type=Path)
    parser.add_argument('--resize', type=Path)
    args = parser.parse_args()
    control = allocations(args.private, False)
    active = allocations(args.tile, True)
    key = 1920, 1080, 2
    before, saved = control[key]
    after, _ = active[key]
    assert before-after == saved
    print('1080p backing bytes', before, 'to', after, 'saved', saved)
    if args.render:
        captures = allocations(args.render, True)
        assert {k[2] for k in captures} == {1, 2, 4}
    if args.resize:
        resized = allocations(args.resize, True)
        assert len({k[:2] for k in resized if k[2] == 2}) >= 5


if __name__ == '__main__':
    main()
