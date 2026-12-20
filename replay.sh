#!/bin/bash
# Optional capture. The game itself has no video encoder dependency.
set -eu
cd "$(dirname "$0")"
if command -v ffmpeg >/dev/null; then
    encoder=$(command -v ffmpeg)
else
    if [ ! -x build/geo/bin/python ]; then python3 -m venv build/geo; fi
    if ! build/geo/bin/python -c 'import imageio_ffmpeg' 2>/dev/null; then
        build/geo/bin/pip install imageio-ffmpeg
    fi
    encoder=$(build/geo/bin/python -c 'import imageio_ffmpeg;print(imageio_ffmpeg.get_ffmpeg_exe())')
fi
course=${1:-1}
case "$course" in
    1) movie=build/Thame-Replay.mp4 ;;
    [2-5]) movie=build/Thame-Course-$course.mp4 ;;
    *) echo "Choose a course from 1 to 5" >&2; exit 1 ;;
esac
tmp=$(mktemp -d build/capture.XXXXXX)
mkfifo "$tmp/frames"
trap 'unlink "$tmp/frames"; if [ -f "$tmp/video.mp4" ]; then unlink "$tmp/video.mp4"; fi; rmdir "$tmp"' EXIT
"$encoder" -hide_banner -loglevel error -nostdin -f rawvideo -pixel_format rgba -video_size 1920x1080 -framerate 60 -i "$tmp/frames" -c:v libx264 -preset veryfast -crf 18 -pix_fmt yuv420p "$tmp/video.mp4" &
encoder_pid=$!
if ! build/Thame.app/Contents/MacOS/Thame --test --render --replay --course "$course" --movie "$tmp/frames"; then
    kill "$encoder_pid" 2>/dev/null || true
    exit 1
fi
wait "$encoder_pid"
"$encoder" -hide_banner -loglevel error -nostdin -y -i "$tmp/video.mp4" -i build/replay.wav -c:v copy -c:a aac -b:a 192k -movflags +faststart "$movie"
