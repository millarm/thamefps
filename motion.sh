#!/bin/bash
set -eu
cd "$(dirname "$0")"
if command -v ffmpeg >/dev/null; then
    encoder=$(command -v ffmpeg)
else
    encoder=$(build/geo/bin/python -c 'import imageio_ffmpeg;print(imageio_ffmpeg.get_ffmpeg_exe())')
fi
tmp=$(mktemp -d build/motion.XXXXXX)
mkfifo "$tmp/frames"
trap 'unlink "$tmp/frames"; rmdir "$tmp"' EXIT
"$encoder" -hide_banner -loglevel error -nostdin -y -f rawvideo -pixel_format rgba -video_size 1920x1080 -framerate 527/20 -i "$tmp/frames" -c:v libx264 -preset veryfast -crf 16 -pix_fmt yuv420p -movflags +faststart build/Thame-Motion.mp4 &
pid=$!
if ! build/Thame.app/Contents/MacOS/Thame --compare-motion "$tmp/frames"; then
    kill "$pid" 2>/dev/null || true
    exit 1
fi
wait "$pid"
