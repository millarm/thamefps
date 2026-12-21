"""Compare complete live map tours and audit preview preparation."""
import argparse
import csv
from pathlib import Path
from statistics import median

from check_frames import audit
from check_map import STOPS, actions, report_response, timing


def measure(path, enabled, quick=False):
    with path.open(newline='') as stream:
        rows = list(csv.DictReader(stream))

    def difference(i, key):
        return int(rows[i][key])-int(rows[i-1][key])

    events = actions(quick)
    selections = events['browse']
    confirmations = events['confirm']
    if quick:
        assert len(rows) == 48 * (STOPS + 1)
        report_response(rows, quick=True)
        audit(path)
        end = confirmations[0]
        for i, row in enumerate(rows):
            assert row['map_visible'] == str(5 <= i < end).lower(), (i, row['map_visible'])
            if 5 < i <= end:
                assert bool(difference(i, 'sunlight_updates')) == (i in selections), i
    else:
        timing(path)
    hits = [difference(i,'sunlight_hits') for i in selections]
    draws = [difference(i,'sunlight_immediate') for i in selections]
    assert all(0<=n<=9 for n in hits)
    assert all(difference(i,'sunlight_updates')==0 for i in confirmations)
    assert all(n+d>0 for n,d in zip(hits,draws))
    if enabled:
        assert sum(hits)>0, 'No completed prediction used'
    else:
        assert not any(hits), 'Use --no-preview-prefetch for the control'
    return {
        'cpu': [float(rows[i]['encode_ms'])-float(rows[i]['acquire_ms']) for i in selections],
        'gpu': [float(rows[i]['gpu_ms']) for i in selections],
        'response': [float(rows[i]['sample_to_present_ms']) for i in selections],
        'browse': [float(rows[i]['interval_ms']) for i in selections],
        'confirm': [float(rows[i]['interval_ms']) for i in confirmations],
        'intervals': [float(row['interval_ms']) for row in rows[1:]],
        'hits': hits, 'installed': [h+d for h,d in zip(hits,draws)],
        'prepared': [int(rows[-1]['sunlight_prepared'])-int(rows[0]['sunlight_prepared'])],
        'work': [float(rows[-1]['prefetch_gpu_ms'])-float(rows[0]['prefetch_gpu_ms'])],
    }


def compare(enabled, control, single=False, quick=False, paired=False):
    assert len(enabled)==len(control)>0
    groups = []
    for state,paths in [(True,enabled),(single or paired,control)]:
        tours = [measure(path,state,quick) for path in paths]
        groups.append({key:sum((t[key] for t in tours),[]) for key in tours[0]})
    if single or paired:
        for inputs, expected in [(enabled, 2), (control, 1 if single else 2)]:
            for path in inputs:
                with path.open(newline='') as stream:
                    counts = [int(row['sunlight_prepared']) for row in csv.DictReader(stream)]
                assert max(b-a for a,b in zip(counts, counts[1:])) == expected, path
    assert groups[0]['installed']==groups[1]['installed'], 'Different map transitions'
    for label,group in zip(('Prepared','Control'),groups):
        print(label,len(group['gpu']),'selections')
        print('  prepared',sum(group['prepared']),'hits',sum(group['hits']),
              'installed',sum(group['installed']),'background GPU ms',round(sum(group['work']),2))
        for key in ('cpu','gpu','response'):
            print(' ',key,'median and max ms',round(median(group[key]),2),round(max(group[key]),2))
        for key in ('browse','confirm','intervals'):
            print(' ',key,'over 25 ms',sum(t>25 for t in group[key]),'of',len(group[key]))


if __name__=='__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--enabled',nargs='+',type=Path,required=True)
    parser.add_argument('--control',nargs='+',type=Path,required=True)
    mode = parser.add_mutually_exclusive_group()
    mode.add_argument('--paired',action='store_true',
                      help='require two-tile batches on both paths when comparing renderer changes')
    mode.add_argument('--single',action='store_true',
                        help='compare paired preview preparation with --single-preview-tile')
    parser.add_argument('--quick',action='store_true',
                        help='audit continuous --quick-browse tours with a reversal')
    args = parser.parse_args()
    compare(args.enabled,args.control,args.single,args.quick,args.paired)
