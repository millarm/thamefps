#!/bin/bash
# Keep each real-time run separate so all timestamp traces survive.
set -euo pipefail
cd "$(dirname "$0")"
app=build/Thame.app/Contents/MacOS/Thame
if [[ ! -x "$app" ]]; then bash build.sh; fi
for id in 1 2 3 4 5 6 7 8 9; do
    "$app" --live-profile --full-hd --controller-replay --course "$id" |
        tee "build/course-$id.log"
    cp build/live.csv "build/course-$id.csv"
    python3 check_frames.py "build/course-$id.csv"
done
