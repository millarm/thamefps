"""Measure the live engine's manually rendered 32-second stereo route."""
from pathlib import Path
import warnings

import numpy as np
from scipy.io import wavfile
from scipy.signal import stft, welch

warnings.filterwarnings('ignore', category=wavfile.WavFileWarning)
rate, audio = wavfile.read(Path('build/outdoors.wav'))
assert rate == 48000 and audio.shape == (32*rate, 2)
assert np.all(np.isfinite(audio)) and .04 < abs(audio).max() < 1


def section(a, b):
    return audio[round(a*rate):round(b*rate)].astype(float)


def db(rms):
    return 20*np.log10(np.maximum(1e-10, rms))


def level(a, b):
    return db(np.sqrt(np.mean(section(a, b)**2)))


def balance(a, b):
    l, r = db(np.sqrt(np.mean(section(a, b)**2, axis=0)))
    return l-r


def band(a, b, low, high):
    f, p = welch(section(a, b), rate, nperseg=4800, axis=0)
    return db(np.sqrt(p[(f>=low) & (f<high)].mean(axis=1).sum()*10))


for i, place in enumerate(('Cornmarket', 'Elms', 'west bank', 'turned', 'crossing', 'railway', 'warning', 'paused')):
    start, end = 4*i+.5, 4*i+4
    print(f'{place:12s} {level(start,end):6.1f} dBFS, left minus right {balance(start,end):5.1f} dB')

# The listener faces across the deck, then turns in place. The stream
# should also change sides when crossing the deck with a fixed heading.
assert balance(8.5, 12) > 1 and balance(12.5, 16) < -1
assert balance(16.3, 17) > 1 and balance(19, 20) < -1
assert abs(level(8.5, 12)-level(12.5, 16)) < 4
assert band(20.5, 24, 450, 1600) > band(.5, 4, 450, 1600)+4
assert band(25, 25.3, 700, 770) > band(24.4, 25, 700, 770)+10
assert level(26, 28) < level(24.4, 25)-2
assert level(27, 28) > -65 and level(28.5, 32) < -110

# Distinguish the intermittent pitched phrases from broadband stream noise.
# Measure the signal before the drone warning and count separate notes.
freq, times, spectrum = stft(section(8, 24.9).mean(1), rate, nperseg=1024)
calls = abs(spectrum[(freq > 1200) & (freq < 4200)])
prominence = calls.max(axis=0) / np.maximum(1e-10, np.median(calls, axis=0))
tones = times[prominence > 12]
notes = [group for group in np.split(tones, np.flatnonzero(np.diff(tones) > .09)+1) if len(group) >= 3]
assert len(notes) >= 2
assert band(20.5, 24, 9000, 20000) < band(20.5, 24, 850, 3200)-5
print('Distinct tonal notes above the brook', len(notes))
