"""Audit synthetic main-queue deliveries against actual Metal presentation times."""
import csv
from bisect import bisect_left
from pathlib import Path
import math
import statistics
import sys

from check_frames import audit


def check(frames, events):
    audit(frames)
    with frames.open(newline='') as stream:
        rows = list(csv.DictReader(stream))
    polls = [float(r['draw_s']) + float(r['acquire_ms']) / 1000 for r in rows]
    shown = [float(r['presented_s']) for r in rows]
    previous = 0
    during_wait, during_deferral = [], []
    dispatch, to_poll, to_display, delayed = [], [], [], []
    with events.open(newline='') as stream:
        for i, event in enumerate(csv.DictReader(stream)):
            sent = float(event['sent_s'])
            received = float(event['received_s'])
            frame = int(event['frame'])
            if not previous < sent <= received <= polls[-1] or sent < polls[0]:
                raise ValueError(f'Invalid event time at {i}')
            if frame != bisect_left(polls, received):
                raise ValueError(f'Incorrect receiving frame at {i}')
            previous = sent
            dispatch.append(1000*(received-sent))
            to_poll.append(1000*(polls[frame]-sent))
            to_display.append(1000*(shown[frame]-sent))
            first = bisect_left(polls, sent)
            delayed.append(frame-first)
            wait = float(rows[first].get('poll_wait_ms', 0))
            setup = float(rows[first]['acquire_ms'])-wait
            if wait and polls[first]-wait/1000 <= sent:
                during_deferral.append(frame > first)
            elif float(rows[first]['draw_s']) <= sent and setup >= 5:
                during_wait.append(frame > first)
    duration = polls[-1]-polls[0]
    if not 200 < len(dispatch)/duration < 260:
        raise ValueError('Insufficient delivery coverage or wrong probe frequency')
    late = sum(n > 0 for n in delayed)
    print(f'{len(dispatch)} probe messages, {late} reached a later poll ({late/len(dispatch):.1%})')
    print(f'{len(during_wait)} sent during setup spanning at least 5 ms, '
          f'{sum(during_wait)} reached a later poll')
    if during_deferral:
        print(f'{len(during_deferral)} sent after drawable acquisition during the optional wait, '
              f'{sum(during_deferral)} reached a later poll')
    for name, times in [('main dispatch',dispatch), ('to input poll',to_poll), ('to display',to_display)]:
        if not all(math.isfinite(x) and x >= 0 for x in times):
            raise ValueError(f'Invalid {name} times')
        times.sort()
        print(f'  {name} (ms) median {statistics.median(times):.2f}, '
              f'p95 {times[len(times)*95//100]:.2f}, max {times[-1]:.2f}')


if __name__ == '__main__':
    check(*map(Path,sys.argv[1:] or ['build/live.csv','build/events.csv']))
