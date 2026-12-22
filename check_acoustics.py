"""Measure the 48 kHz stereo output from --acoustics or --test --render."""
import warnings

import numpy as np
from scipy.io import wavfile

warnings.filterwarnings('ignore', category=wavfile.WavFileWarning)
rate, pcm = wavfile.read('build/acoustics.wav')
assert rate == 48000 and pcm.shape == (14*rate, 2)
assert np.isfinite(pcm).all() and .1 < abs(pcm).max() < 1
clips = pcm.reshape(14, rate, 2).astype(float)


def db(x):
    return 10*np.log10(1.e-16+np.mean(x*x, axis=0))


# A turn swaps the two side returns without moving the ceiling.
dry, forward, reverse, rear, step, covered, warning, sheltered = clips[:8]
assert np.max(abs(forward-reverse[:, ::-1])) < 2.e-6
assert np.max(abs(warning-sheltered)) < 2.e-6
for clip, source in [(forward, dry), (rear, dry), (covered, step)]:
    residual = clip-source
    onset = np.flatnonzero(abs(residual).max(axis=1)>1.e-6)[0]
    print('First return, samples and dBFS', onset, db(residual).round(2))
    assert 60 < onset < 600 and np.all(db(residual)>-70)
    assert np.max(abs(residual[20000:])) < 1.e-7
    if clip is forward:
        # Right wall is 1.64 - 0.65 metres from the source at the hotel.
        first_side = np.flatnonzero(abs(residual[:, 0]-residual[:, 1])>1.e-6)[0]
        assert abs(first_side-round(2*.99*rate/343))<=2
        assert np.all(db(residual[277:350])[1] > db(residual[277:350])[0]+7)
        hotel_onset = onset
    if clip is rear:
        assert onset < hotel_onset

# Limit the analysis to rotor harmonics, excluding broadband air.
def motor(clip):
    x = clip[rate//4:]
    energy = abs(np.fft.rfft(x*np.hanning(len(x))[:, None], axis=0))**2
    freq = np.fft.rfftfreq(len(x), 1/rate)
    bands = sum(abs(freq-48*6*k/(2*np.pi)) < 5 for k in (3, 4, 7, 11))
    return 10*np.log10(1.e-16+energy[bands>0].sum(axis=0)/len(x)**2)


right, left, hidden, duck, explore, quiet = map(motor, clips[8:])
for name, level in zip(('right','left','behind wall','ducked','explore','paused'),
                       (right,left,hidden,duck,explore,quiet)):
    print(name, 'motor bands L/R dB', level.round(2))
assert right[1]>right[0]+5 and left[0]>left[1]+5
assert max(hidden)<right[1]-7 and max(duck)<right[1]-3
assert max(explore)<right[1]-9 and max(quiet)<-105
assert not np.any(clips[-1, rate//2:])

hz, game = wavfile.read('build/swan-combat.wav')
assert hz==rate and game.ndim==2 and game.shape[1]==2 and 15*hz<len(game)<17*hz
print('Full combat mix peak and dBFS', abs(game).max(), db(game).round(2))
assert np.isfinite(game).all() and .3<abs(game).max()<1 and not np.any(game[-4000:])
