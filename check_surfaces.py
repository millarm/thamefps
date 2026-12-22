"""Audit the recorded AVAudioEngine stereo mix after --test --render."""
from pathlib import Path
import sys
import warnings
import numpy as np
from scipy.io import wavfile

# AVAudioFile includes a Core Audio metadata chunk that SciPy skips.
warnings.filterwarnings("ignore", message=r"Chunk \(non-data\) not understood.*",
                        category=wavfile.WavFileWarning)
rate, audio = wavfile.read(Path('build/surfaces.wav'))
assert rate == 48000 and audio.shape == (38*19200, 2)
assert np.all(np.isfinite(audio)) and 0.1 < np.max(np.abs(audio)) < 1
bursts = audio.astype(float).reshape(38, 19200, 2)
# Each buffer was scheduled at the start of its 400 ms slot. The attack
# must arrive within a millisecond of its authored time. Scatter clips
# leave 32 ms for the initial weapon pulse before the debris sound.
audible = np.max(np.abs(bursts), axis=2) > 0.001
assert audible.any(axis=1).all()
onsets = audible.argmax(axis=1)
onsets[30:] -= round(0.032 * rate)
print('Attack delay beyond authored timing in samples', onsets.min(), onsets.max())
assert 0 <= onsets.min() and onsets.max() < rate // 1000
power = np.mean(bursts**2, axis=1)
assert np.min(power) > 1e-6
balance = 10*np.log10(power[:, 0]/power[:, 1])
assert min(balance[:30:2]) > 1 and max(balance[1:30:2]) < -1
assert np.max(np.abs(balance[30:])) < 0.1
mono = bursts.mean(axis=2)
assert np.max(np.abs(mono[:, -720:])) < 0.0001
names = ['asphalt', 'stone', 'setts', 'grass', 'wood', 'metal', 'glass', 'water']
assert len(names)==len(mono)-30
assert np.max(np.abs(np.corrcoef(mono[30:])[-1,:-1]))<.85
for i, name in enumerate(names[:5]):
    voices = mono[6*i:6*i+6]
    correlations = np.corrcoef(voices)
    largest = np.max(np.abs(correlations-np.eye(6)))
    assert largest < 0.95
    print(f'{name} steps, maximum correlation between takes {largest:.3f}')
# Distinct modes in the wood, metal, glass and water impact tails. Ignore
# attacks, where the broadband pulse masks the ringing frequencies.
tails = np.abs(np.fft.rfft(mono[30:, 3600:13200], axis=1))
peaks = np.argmax(tails, axis=1)*rate/9600
print('Dominant impact decay frequencies (Hz)', peaks)
for i, expected in [(4, 274), (5, 1190), (6, 2795), (7, 515)]:
    assert abs(peaks[i]-expected) <= 5
print(f'Peak {np.max(np.abs(audio)):.3f}, alternating footstep balance {balance[0]:.1f} / {balance[1]:.1f} dB')

# Compare the first 100 ms of each asphalt step with 60 Hz frame starts
# from the normal High Street run. Effects can overlap, so require several
# strong matches rather than an exact copy of every step.
if '--high-street' in sys.argv:
    replay_rate, mix = wavfile.read(Path('build/replay.wav'))
    assert replay_rate == rate and mix.shape[1] == 2 and np.max(np.abs(mix)) < 1
    steps = bursts[:6, :4800].reshape(6, -1)
    blocks = np.lib.stride_tricks.sliding_window_view(mix.reshape(-1), 9600)[::1600]

    def normalize(x):
        return x/np.maximum(np.linalg.norm(x, axis=1, keepdims=True), 1e-10)

    scores = np.einsum('ij,kj->ik', normalize(blocks.astype(float)), normalize(steps))
    assert np.isfinite(scores).all()
    counts = np.sum(scores > 0.85, axis=0)
    print('High Street replay, matching frames per asphalt take', counts)
    assert np.min(counts) >= 5 and np.min(scores.max(axis=0)) > 0.95
    assert np.all(scores.argmax(axis=1)[np.flatnonzero(scores.max(axis=1) > 0.85)[:6]] == np.arange(6))
