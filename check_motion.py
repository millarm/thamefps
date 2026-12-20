"""Measure horizontal motion in the encoded half-speed comparison."""
import shutil
import subprocess

import numpy as np


def encoder():
    executable = shutil.which('ffmpeg')
    if executable:
        return executable
    import imageio_ffmpeg
    return imageio_ffmpeg.get_ffmpeg_exe()


def check_scene(stream, name):
    # Compare narrow central strips to limit the effect of perspective.
    # A right turn moves the scene left. Minimise absolute luma differences
    # independently for both views, away from titles and the dividing line.
    steps = []
    previous = None
    for _ in range(132):
        data = stream.read(1920 * 1080)
        if len(data) != 1920 * 1080:
            raise ValueError(f'Incomplete comparison at {name}')
        image = np.frombuffer(data, np.uint8).reshape((1080, 1920))
        strips = np.stack([image[245:810, x-108:x+108] for x in (480, 1440)]).astype('f')
        if previous is not None:
            costs = np.stack([abs(previous - strips[:, :, 28-k:188-k]).mean(axis=(1, 2))
                              for k in range(3, 24)])
            steps.append(costs.argmin(axis=0) + 3)
        previous = strips[:, :, 28:188]
    shifts = np.array(steps)
    deviation = shifts.std(axis=0)
    print(name, 'median shift and standard deviation (px), fixed / smoothed',
          np.median(shifts, axis=0), deviation.round(2))
    assert np.all((shifts[:, 1] >= 9) & (shifts[:, 1] <= 13))
    assert deviation[0] > 1 and deviation[1] < deviation[0] * .5


with subprocess.Popen([encoder(), '-v', 'error', '-xerror', '-i', 'build/Thame-Motion.mp4',
                       '-pix_fmt', 'gray', '-f', 'rawvideo', '-'], stdout=subprocess.PIPE) as video:
    try:
        for location in ['Town Hall', 'Phoenix Trail', 'Bell Lane']:
            check_scene(video.stdout, location)
        assert not video.stdout.read(1), 'Unexpected frames after Bell Lane'
        assert video.wait() == 0
    finally:
        if video.poll() is None:
            video.terminate()
