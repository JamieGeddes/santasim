"""Small synthesis toolkit. Python standard library only; ffmpeg converts the result to OGG."""
import array
import functools
import math
import random
import re
import subprocess
import tempfile
import wave
from pathlib import Path

RATE = 44100
TAU = math.tau
NOTE = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}


def hz(name):
    """Frequency of a note such as F#4 or Bb3."""
    letter, accidental, octave = re.fullmatch(r"([A-G])([#b]?)(\d)", name).groups()
    semitone = NOTE[letter] + {"#": 1, "b": -1, "": 0}[accidental] + 12 * (int(octave) + 1)
    return 440.0 * 2 ** ((semitone - 69) / 12)


def tone(partials, seconds, attack=0.004, decay=3.0, release=0.03, bend=None, vibrato=(0, 0)):
    """Sum of (frequency, level, extra decay) sines with an exponential decay."""
    count = int(seconds * RATE)
    out = [0.0] * count
    for frequency, level, extra in partials:
        if frequency > 15000:
            continue
        phase = 0.0
        fall = math.exp(-(decay + extra) / RATE)
        gain = level
        for i in range(count):
            t = i / RATE
            f = frequency * (bend(t) if bend else 1.0)
            if vibrato[1]:
                f *= 1 + vibrato[1] * math.sin(TAU * vibrato[0] * t)
            phase += TAU * f / RATE
            out[i] += math.sin(phase) * gain
            gain *= fall
    return shape(out, attack, release)


def shape(samples, attack, release):
    count = len(samples)
    rise = min(count, max(1, int(attack * RATE)))
    drop = min(count, max(1, int(release * RATE)))
    for i in range(rise):
        samples[i] *= i / rise
    for i in range(drop):
        samples[count - 1 - i] *= i / drop
    return samples


def noise(seconds, low=0.0, high=1.0, decay=0.0, attack=0.002, release=0.01, seed=1):
    """Noise between two one-pole cut-offs, each 0..1 (1 is unfiltered)."""
    rng = random.Random(seed)
    a = b = 0.0
    out = []
    fall = math.exp(-decay / RATE)
    gain = 1.0
    for _ in range(int(seconds * RATE)):
        x = rng.uniform(-1, 1)
        a += high * (x - a)
        b += low * (a - b)
        out.append((a - b) * gain)
        gain *= fall
    return shape(out, attack, release)


def resonate(samples, frequency, bandwidth):
    """Two-pole resonator, used for vowel formants."""
    r = math.exp(-math.pi * bandwidth / RATE)
    c1 = 2 * r * math.cos(TAU * frequency / RATE)
    c2 = -r * r
    gain = 1 - c1 - c2
    y1 = y2 = 0.0
    out = []
    for x in samples:
        y = gain * x + c1 * y1 + c2 * y2
        y2, y1 = y1, y
        out.append(y)
    return out


def layer(*parts):
    """Mixes (samples, start in seconds, gain) into one mono sound."""
    length = max(int(start * RATE) + len(s) for s, start, _ in parts)
    out = [0.0] * length
    for samples, start, gain in parts:
        first = int(start * RATE)
        for i, value in enumerate(samples):
            out[first + i] += value * gain
    return out


# --- Instruments. Cached, so repeated notes cost nothing. ---

@functools.lru_cache(None)
def bell(f, seconds=1.6):
    return tone([(f, 0.6, 0), (f * 2, 0.22, 1.5), (f * 3.01, 0.14, 4), (f * 5.4, 0.07, 9)], seconds, 0.002, 2.6, 0.1)


@functools.lru_cache(None)
def music_box(f, seconds=1.1):
    return tone([(f, 0.6, 0), (f * 4, 0.16, 8), (f * 9.8, 0.05, 26)], seconds, 0.002, 4.2, 0.08)


@functools.lru_cache(None)
def vibes(f, seconds=1.3):
    dry = tone([(f, 0.65, 0), (f * 3.98, 0.14, 7), (f * 9.9, 0.03, 20)], seconds, 0.003, 2.6, 0.1)
    return [v * (0.86 + 0.14 * math.sin(TAU * 5.2 * i / RATE)) for i, v in enumerate(dry)]


@functools.lru_cache(None)
def steel(f, seconds=0.9):
    return tone([(f, 0.5, 0), (f * 2.003, 0.32, 1.5), (f * 2.99, 0.13, 4), (f * 4.02, 0.08, 7)],
                seconds, 0.006, 4.4, 0.08, vibrato=(6, 0.0025))


@functools.lru_cache(None)
def pluck(f, seconds=0.7):
    """Plucked bass: rounded, warm and short."""
    return tone([(f, 0.75, 0), (f * 2, 0.3, 3), (f * 3, 0.13, 7), (f * 4, 0.05, 11)], seconds, 0.004, 3.6, 0.06)


@functools.lru_cache(None)
def guitar(f, seconds=0.5):
    return tone([(f * k, 0.5 / k ** 1.3, k * 1.6) for k in range(1, 7)], seconds, 0.003, 5.0, 0.05)


@functools.lru_cache(None)
def pad(f, seconds):
    out = tone([(f * 0.9985, 0.34, 0), (f * 1.0015, 0.34, 0), (f * 2, 0.09, 0), (f * 3, 0.03, 0)], seconds, 0.01, 0.0, 0.01)
    return shape(out, min(0.35, seconds * 0.3), min(0.45, seconds * 0.35))


@functools.lru_cache(None)
def sleigh_bell(seed=1):
    ring = tone([(f, 0.2, 0) for f in (5230, 6120, 7010, 8350, 9470)], 0.16, 0.002, 26, 0.03)
    return layer((ring, 0, 0.55), (noise(0.12, 0.6, 1.0, 34, seed=seed), 0, 0.35))


@functools.lru_cache(None)
def shaker(seed=2):
    return noise(0.07, 0.55, 1.0, 45, 0.012, 0.02, seed)


@functools.lru_cache(None)
def brush(seed=3):
    return noise(0.2, 0.25, 0.75, 19, 0.004, 0.05, seed)


@functools.lru_cache(None)
def kick():
    return tone([(52, 1.0, 0)], 0.24, 0.002, 15, 0.05, bend=lambda t: 1 + 1.6 * math.exp(-t * 38))


@functools.lru_cache(None)
def block(f=920):
    return tone([(f, 0.7, 0), (f * 2.7, 0.2, 40)], 0.09, 0.001, 48, 0.02)


@functools.lru_cache(None)
def conga(f=210):
    return tone([(f, 0.8, 0), (f * 1.6, 0.2, 20)], 0.22, 0.002, 17, 0.04, bend=lambda t: 1 + 0.35 * math.exp(-t * 45))


class Loop:
    """Stereo ring buffer. Tails wrap to the start, so the loop point cannot click."""

    def __init__(self, beats, bpm):
        self.beat = 60.0 / bpm
        # The encoder pads to whole blocks of 64 samples, which would leave a gap at the loop point.
        self.size = round(beats * self.beat * RATE / 64) * 64
        self.beat = self.size / RATE / beats
        self.left = [0.0] * self.size
        self.right = [0.0] * self.size

    def add(self, samples, beat, gain=1.0, pan=0.0):
        angle = (pan + 1) * math.pi / 4
        first = round(beat * self.beat * RATE) % self.size
        for channel, level in ((self.left, math.cos(angle) * gain), (self.right, math.sin(angle) * gain)):
            at, done = first, 0
            while done < len(samples):
                run = min(len(samples) - done, self.size - at)
                channel[at:at + run] = [a + b * level for a, b in zip(channel[at:at + run], samples[done:done + run])]
                done += run
                at = 0

    def space(self, amount=0.2):
        """Soft room: a few wrapped echoes, different on each side."""
        for name, taps in (("left", (0.031, 0.067, 0.113, 0.181, 0.263)), ("right", (0.037, 0.073, 0.127, 0.197, 0.281))):
            dry = getattr(self, name)
            wet = dry
            for i, seconds in enumerate(taps):
                shift = int(seconds * RATE)
                gain = amount * 0.8 ** i
                wet = [a + b * gain for a, b in zip(wet, dry[-shift:] + dry[:-shift])]
            setattr(self, name, wet)


def write_ogg(path, channels, peak=None, rms=None, quality=6):
    """Scales to a peak or RMS level in dBFS (soft-limiting stray peaks) and encodes to OGG Vorbis."""
    top = max(max(abs(v) for v in c) for c in channels) or 1.0
    if rms is not None:
        level = math.sqrt(sum(v * v for c in channels for v in c) / sum(len(c) for c in channels))
        gain = 10 ** (rms / 20) / level
        ceiling = 10 ** (-3 / 20)
        knee = ceiling * 0.7
        room = ceiling - knee

        def limit(v):
            v *= gain
            size = abs(v)
            return v if size <= knee else math.copysign(knee + room * math.tanh((size - knee) / room), v)
        channels = [[limit(v) for v in c] for c in channels]
    else:
        gain = 10 ** (peak / 20) / top
        channels = [[v * gain for v in c] for c in channels]
    # ffmpeg's built-in Vorbis encoder only takes stereo.
    if len(channels) == 1:
        channels = channels * 2
    data = array.array("h", (round(v * 32767) for frame in zip(*channels) for v in frame))
    path = Path(path)
    path.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory() as folder:
        source = Path(folder) / "sound.wav"
        with wave.open(str(source), "wb") as out:
            out.setnchannels(2)
            out.setsampwidth(2)
            out.setframerate(RATE)
            out.writeframes(data.tobytes())
        subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", str(source), "-c:a", "vorbis", "-strict", "-2",
                        "-q:a", str(quality), "-map_metadata", "-1", str(path)], check=True)
    return path


def read_audio(path):
    raw = subprocess.run(["ffmpeg", "-loglevel", "error", "-i", str(path), "-f", "s16le", "-ac", "1", "-ar", str(RATE), "-"],
                         check=True, capture_output=True).stdout
    samples = array.array("h")
    samples.frombytes(raw)
    return [v / 32768 for v in samples]
