"""Every sound effect in docs/DESIGN.md. Each function returns mono samples; PEAKS sets loudness in dBFS."""
import math

from synth import RATE, bell, block, brush, hz, kick, layer, music_box, noise, read_audio, resonate, shape, sleigh_bell, tone

PEAKS = {
    "ui_move": -15, "ui_accept": -10, "ui_back": -11, "pickup": -8, "place": -7, "throw": -9, "drop_good": -6,
    "drop_perfect": -5, "drop_miss": -8, "star": -8, "boost": -8, "bump": -6, "land": -5, "bells": -8,
    "hohoho": -5, "honk": -8, "timer_tick": -12, "cheer": -6,
}


def ui_move():
    return layer((block(1250), 0, 1), (tone([(1880, 0.3, 0)], 0.06, 0.001, 50), 0, 1))


def ui_accept():
    return layer((music_box(hz("G5"), 0.5), 0, 1), (music_box(hz("C6"), 0.6), 0.06, 1))


def ui_back():
    return layer((music_box(hz("E5"), 0.4), 0, 1), (music_box(hz("A4"), 0.5), 0.06, 1))


def pickup():
    return layer((tone([(330, 0.8, 0), (660, 0.25, 0)], 0.16, 0.004, 9, bend=lambda t: 1 + 6 * t), 0, 1),
                 (music_box(hz("E6"), 0.4), 0.09, 0.5))


def place():
    return layer((kick(), 0, 1), (block(420), 0.005, 0.6), (brush(), 0, 0.3))


def throw():
    swoosh = noise(0.34, 0.03, 0.3, 0, 0.12, 0.2, 5)
    return layer((swoosh, 0, 2.0), (tone([(380, 0.3, 0)], 0.3, 0.08, 4, 0.12, bend=lambda t: 1 + 2.4 * t), 0, 1))


def drop_good():
    return layer(*[(bell(hz(n), 0.9), i * 0.08, 0.8) for i, n in enumerate(["C5", "E5", "G5"])], (kick(), 0, 0.6))


def drop_perfect():
    run = [(bell(hz(n), 1.3), i * 0.07, 0.7) for i, n in enumerate(["C5", "E5", "G5", "C6", "E6"])]
    sparkle = [(music_box(hz(n), 0.7), 0.42 + i * 0.05, 0.3) for i, n in enumerate(["G6", "C7", "E7", "G7"])]
    return layer(*run, *sparkle, (kick(), 0, 0.6), (sleigh_bell(), 0.35, 0.6))


def drop_miss():
    """A silly slide whistle down, then a soft bounce."""
    slide = tone([(760, 0.6, 0), (1520, 0.12, 0)], 0.46, 0.02, 0.6, 0.06, bend=lambda t: 1 - 1.25 * t, vibrato=(9, 0.02))
    boing = tone([(150, 0.8, 0), (300, 0.3, 4)], 0.4, 0.003, 7, bend=lambda t: 1 + 0.25 * math.sin(t * 60) * math.exp(-t * 7))
    return layer((slide, 0, 0.7), (boing, 0.46, 1))


def star():
    return layer((music_box(hz("B5"), 0.6), 0, 0.9), (music_box(hz("E6"), 1.0), 0.07, 1), (bell(hz("E7"), 0.7), 0.07, 0.25))


def boost():
    return layer((noise(0.95, 0.02, 0.22, 1.5, 0.16, 0.45, 8), 0, 2.4),
                 (tone([(170, 0.5, 0), (255, 0.25, 0)], 0.8, 0.1, 2.2, 0.3, bend=lambda t: 1 + 1.6 * t), 0, 0.7),
                 *[(sleigh_bell(), t, 0.5) for t in (0.05, 0.16, 0.27, 0.4)])


def bump():
    thud = tone([(95, 1.0, 0), (190, 0.3, 6)], 0.3, 0.002, 11, bend=lambda t: 1 + 0.9 * math.exp(-t * 30))
    boing = tone([(240, 0.5, 0)], 0.4, 0.01, 8, bend=lambda t: 1 + 0.18 * math.sin(t * 75) * math.exp(-t * 6))
    return layer((thud, 0, 1), (boing, 0.03, 0.6), (brush(), 0, 0.3))


def land():
    """Kenney's CC0 landing sound under a snowy thump and a shake of the harness bells."""
    recorded = read_audio("assets/audio/sfx/land_kenney.ogg")
    top = max(map(abs, recorded))
    return layer(([v / top for v in recorded], 0, 0.5), (kick(), 0, 1), (noise(0.35, 0.05, 0.35, 11, seed=4), 0.01, 0.9),
                 (sleigh_bell(), 0.05, 0.6), (sleigh_bell(), 0.17, 0.4))


def bells():
    return layer(*[(sleigh_bell(1 + i % 3), i * 0.13, 1.0 if i % 2 == 0 else 0.6) for i in range(8)],
                 (bell(hz("G6"), 1.0), 0, 0.12))


def voice(seconds, pitch, formants, breath):
    """One "ho": a puff of air opening into a rounded vowel."""
    count = int(seconds * RATE)
    phase, source = 0.0, []
    for i in range(count):
        t = i / count
        phase += pitch * (1.12 - 0.3 * t) * (1 + 0.012 * math.sin(math.tau * 5.5 * i / RATE)) / RATE
        cycle = phase % 1.0
        # Slope of a glottal pulse: a gentle opening, then a sharp close that excites the formants.
        if cycle < 0.45:
            source.append(0.35 * math.sin(math.pi * cycle / 0.45))
        elif cycle < 0.6:
            source.append(-1.0 * math.sin(math.pi * (cycle - 0.45) / 0.15) ** 0.5)
        else:
            source.append(0.0)
    vowel = [0.0] * count
    for frequency, bandwidth, level in formants:
        vowel = [a + b * level for a, b in zip(vowel, resonate(source, frequency, bandwidth))]
    shape(vowel, 0.05, seconds * 0.7)
    air = resonate(noise(0.16, 0.02, 0.4, 14, 0.03, 0.08, 9), 650, 500)
    return layer((air, 0, breath), (vowel, 0.045, 1.0))


def hohoho():
    vowel = [(480, 90, 1.0), (860, 110, 1.1), (2350, 180, 0.5), (3100, 240, 0.3)]
    return layer((voice(0.36, 118, vowel, 0.7), 0, 0.9), (voice(0.36, 112, vowel, 0.7), 0.38, 0.95),
                 (voice(0.62, 102, vowel, 0.8), 0.76, 1.0))


def honk():
    def one(seconds, pitch):
        reed = tone([(pitch * k, 0.6 / k ** 0.7, 0) for k in range(1, 12)], seconds, 0.015, 1.5, 0.06,
                    bend=lambda t: 0.86 + 0.14 * min(1, t * 22) - 0.25 * max(0, t - 0.12))
        return layer((resonate(reed, 1050, 260), 0, 1.0), (resonate(reed, 1900, 380), 0, 0.5))
    return layer((one(0.2, 330), 0, 0.9), (one(0.28, 300), 0.24, 1))


def timer_tick():
    return layer((block(1500), 0, 1), (block(1050), 0.0, 0.4))


def cheer():
    """A cluster of small, bright elf voices over bells."""
    parts = []
    for i in range(9):
        pitch = 330 * 2 ** (i / 9) * (1 + 0.013 * (i % 4))
        rise = tone([(pitch * k, 0.5 / k, 0) for k in range(1, 9)], 0.95, 0.09, 0.8, 0.5,
                    bend=lambda t, i=i: 1 + 0.35 * min(1, t * 4) - 0.18 * t, vibrato=(5 + i * 0.4, 0.014))
        body = layer((resonate(rise, 760, 160), 0, 1.0), (resonate(rise, 1500, 240), 0, 0.55))
        parts.append((body, 0.015 * (i * 5 % 9), 0.32))
    fanfare = [(bell(hz(n), 1.1), 0.1 + i * 0.09, 0.35) for i, n in enumerate(["G5", "C6", "E6", "G6"])]
    return layer(*parts, *fanfare, *[(sleigh_bell(), 0.1 * i, 0.35) for i in range(8)])
