"""Compare complete live map tours with and without preview prefetch."""
import argparse
import csv
from pathlib import Path
from statistics import median

from check_map import STOPS, timing


def measure(path, enabled):
    timing(path)
    with path.open(newline='') as stream:
        rows = list(csv.DictReader(stream))

    def difference(i, key):
        return int(rows[i][key])-int(rows[i-1][key])

    # The first block includes an extra reverse selection. The final block
    # previews the next pin but cancels instead of travelling.
    selections = sorted([48*i+12 for i in range(STOPS+1)]+[18])
    confirmations = [48*i+28 for i in range(STOPS)]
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
        'browse': [float(rows[i]['interval_ms']) for i in selections],
        'confirm': [float(rows[i]['interval_ms']) for i in confirmations],
        'intervals': [float(row['interval_ms']) for row in rows[1:]],
        'hits': hits, 'installed': [h+d for h,d in zip(hits,draws)],
        'prepared': [int(rows[-1]['sunlight_prepared'])-int(rows[0]['sunlight_prepared'])],
        'work': [float(rows[-1]['prefetch_gpu_ms'])-float(rows[0]['prefetch_gpu_ms'])],
    }


def compare(enabled, control):
    assert len(enabled)==len(control)>0
    groups = []
    for state,paths in [(True,enabled),(False,control)]:
        tours = [measure(path,state) for path in paths]
        groups.append({key:sum((t[key] for t in tours),[]) for key in tours[0]})
    assert groups[0]['installed']==groups[1]['installed'], 'Different map transitions'
    for label,group in zip(('Prepared','Control'),groups):
        print(label,len(group['gpu']),'selections')
        print('  prepared',sum(group['prepared']),'hits',sum(group['hits']),
              'installed',sum(group['installed']),'background GPU ms',round(sum(group['work']),2))
        for key in ('cpu','gpu'):
            print(' ',key,'median and max ms',round(median(group[key]),2),round(max(group[key]),2))
        for key in ('browse','confirm','intervals'):
            print(' ',key,'over 25 ms',sum(t>25 for t in group[key]),'of',len(group[key]))


if __name__=='__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--enabled',nargs='+',type=Path,required=True)
    parser.add_argument('--control',nargs='+',type=Path,required=True)
    args = parser.parse_args()
    compare(args.enabled,args.control)
