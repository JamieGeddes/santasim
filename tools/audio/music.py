"""Six seamless loops. Carols are traditional and public domain; the other three tunes are original."""
from synth import Loop, bell, block, brush, conga, guitar, hz, kick, music_box, pad, pluck, shaker, sleigh_bell, steel, vibes

CHORDS = {
    "": (0, 4, 7), "m": (0, 3, 7), "7": (0, 4, 7, 10), "m7": (0, 3, 7, 10), "M7": (0, 4, 7, 11), "m6": (0, 3, 7, 9),
}
ROOTS = {"C": 0, "C#": 1, "D": 2, "Eb": 3, "E": 4, "F": 5, "F#": 6, "G": 7, "Ab": 8, "A": 9, "Bb": 10, "B": 11}


def chord(name):
    """Root pitch class and intervals for names such as Bbm6."""
    size = 2 if name[1:2] in ("#", "b") else 1
    return ROOTS[name[:size]], CHORDS[name[size:]]


def pitch(midi):
    return 440.0 * 2 ** ((midi - 69) / 12)


def voicing(name, low=55):
    """Chord notes folded into the octave above `low`, so changes move smoothly."""
    root, steps = chord(name)
    return sorted(low + (root + s - low) % 12 for s in steps)


def bass_note(name, step=0, low=36):
    root, steps = chord(name)
    return low + (root - low) % 12 + (steps[step] if step < len(steps) else 12)


def tune(text):
    """Parses "G4:1.5 F4:.5 -:1" into (note or None, start, length), and the total length."""
    at, out = 0.0, []
    for word in text.replace("|", " ").split():
        name, _, length = word.partition(":")
        beats = float(length or 1)
        out.append((None if name == "-" else name, at, beats))
        at += beats
    return out, at


def play(loop, text, instrument, start=0.0, gain=0.5, pan=0.0, octave=0, swing=False, harmony=None):
    notes, length = tune(text)
    for name, at, _ in notes:
        if name is None:
            continue
        if swing and at % 1 == 0.5:
            at += 1 / 6
        loop.add(instrument(hz(name) * 2 ** octave), start + at, gain, pan)
    return length


def bars(names):
    """Splits "G D/G C" into (chord, start in bars, length in bars)."""
    out = []
    for bar, cell in enumerate(names.split()):
        parts = cell.split("/")
        out += [(name, bar + i / len(parts), 1 / len(parts)) for i, name in enumerate(parts)]
    return out


def pads(loop, names, per_bar, gain=0.1):
    for name, at, length in bars(names):
        for i, note in enumerate(voicing(name)):
            loop.add(pad(pitch(note), round(length * per_bar * loop.beat * 1.12, 4)), at * per_bar, gain, (-0.5, 0.5, 0.0, 0.25)[i])


def menu():
    """Waltzing music box: We Wish You a Merry Christmas."""
    wish = ("G4 G4:.5 A4:.5 G4:.5 F#4:.5 | E4 E4 E4 | A4 A4:.5 B4:.5 A4:.5 G4:.5 | F#4 D4 D4 |"
            "B4 B4:.5 C5:.5 B4:.5 A4:.5 | G4 E4 D4:.5 D4:.5 | E4 A4 F#4 | G4:2 D4")
    tidings = ("G4 G4 G4 | F#4:2 F#4 | G4 F#4 E4 | D4:2 A4 | B4 A4:.5 A4:.5 G4:.5 G4:.5 | D5 D4 D4:.5 D4:.5 | E4 A4 F#4 | G4:2 D4")
    chords = "G C A7 D B7 Em C/D G " + "G D A7 D G G C/D G " + "G C A7 D B7 Em C/D G"
    loop = Loop(72, 118)
    for i, part in enumerate((wish, tidings, wish)):
        play(loop, part, music_box, i * 24, 0.5, -0.1, 1)
        play(loop, part, bell, i * 24, 0.16 if i != 1 else 0.3, 0.25, 0)
    pads(loop, chords, 3, 0.11)
    for name, at, length in bars(chords):
        loop.add(pluck(pitch(bass_note(name))), at * 3, 0.42)
        if length == 1:
            for beat in (1, 2):
                for note in voicing(name)[:3]:
                    loop.add(guitar(pitch(note)), at * 3 + beat, 0.09, 0.3)
    for beat in range(72):
        if beat % 3:
            loop.add(sleigh_bell(), beat, 0.11, 0.4)
    loop.space(0.24)
    return loop


def depot():
    """Busy workshop: Deck the Halls with wood blocks, played twice."""
    fa = "G4:1.5 F4:.5 E4 D4 | C4 D4 E4 C4 | D4:.5 E4:.5 F4:.5 D4:.5 E4:1.5 D4:.5 | C4 B3 C4:2 |"
    middle = "D4:1.5 E4:.5 F4 D4 | E4:1.5 F4:.5 G4 D4 | E4:.5 F#4:.5 G4 A4:.5 B4:.5 C5 | B4 A4 G4:2 |"
    last = "G4:1.5 F4:.5 E4 D4 | C4 D4 E4 C4 | A4:.5 A4:.5 A4:.5 A4:.5 G4:1.5 F4:.5 | E4 D4 C4:2"
    melody = fa + fa + middle + last
    chords = " ".join(["C C G7/C G7/C"] * 2 + ["G7 C/G C/D G", "C C F/C G7/C"])
    loop = Loop(128, 132)
    play(loop, melody, music_box, 0, 0.5, -0.15, 1)
    play(loop, melody, guitar, 0, 0.26, 0.2, 0)
    play(loop, melody, bell, 64, 0.34, -0.15, 1)
    play(loop, melody, vibes, 64, 0.26, 0.2, 0)
    pads(loop, chords + " " + chords, 4, 0.07)
    for name, at, length in bars(chords + " " + chords):
        for beat in range(int(length * 4)):
            loop.add(pluck(pitch(bass_note(name, 0 if beat % 2 == 0 else 2)), 0.45), at * 4 + beat, 0.42)
            for note in voicing(name)[:3]:
                loop.add(guitar(pitch(note), 0.25), at * 4 + beat + 0.5, 0.085, 0.35)
    for beat in range(128):
        loop.add(block(820 if beat % 2 else 1080), beat + (0.5 if beat % 4 == 3 else 0), 0.16, -0.4)
        loop.add(shaker(), beat + 0.5, 0.14, 0.4)
        if beat % 2 == 0:
            loop.add(kick(), beat, 0.32)
        if beat >= 64:
            loop.add(sleigh_bell(), beat, 0.12, 0.2)
    loop.space(0.16)
    return loop


def flight_village():
    """Galloping sleigh ride: Jingle Bells, chorus then verse."""
    half = "B4 B4 B4:2 | B4 B4 B4:2 | B4 D5 G4:1.5 A4:.5 | B4:4 |"
    chorus = (half + "C5 C5 C5:1.5 C5:.5 | C5 B4 B4 B4:.5 B4:.5 | B4 A4 A4 B4 | A4:2 D5:2 |"
              + half + "C5 C5 C5:1.5 C5:.5 | C5 B4 B4 B4:.5 B4:.5 | D5 D5 C5 A4 | G4:4 |")
    verse = ("D4 B4 A4 G4 | D4:3 D4:.5 D4:.5 | D4 B4 A4 G4 | E4:4 | E4 C5 B4 A4 | F#4:4 | D5 D5 C5 A4 | B4:4 |"
             "D4 B4 A4 G4 | D4:4 | D4 B4 A4 G4 | E4:3 E4 | E4 C5 B4 A4 | D5 D5 D5 D5 | E5 D5 C5 A4 | G4:2 D5:2")
    chords = "G G G G C G A7 D G G G G C G D7 G " + "G G G C Am D D7 G G G G C Am D D7 G"
    loop = Loop(128, 184)
    play(loop, chorus, bell, 0, 0.42, -0.1, 1)
    play(loop, chorus, guitar, 0, 0.26, 0.15, 0)
    play(loop, verse, vibes, 64, 0.5, 0.1, 0)
    play(loop, verse, music_box, 64, 0.26, -0.2, 1)
    pads(loop, chords, 4, 0.09)
    for name, at, _ in bars(chords):
        for beat in range(4):
            if beat % 2 == 0:
                loop.add(pluck(pitch(bass_note(name, beat)), 0.5), at * 4 + beat, 0.45)
                loop.add(kick(), at * 4 + beat, 0.3)
            else:
                loop.add(brush(), at * 4 + beat, 0.16, 0.1)
                for note in voicing(name)[:3]:
                    loop.add(guitar(pitch(note), 0.25), at * 4 + beat, 0.1, -0.35)
    for beat in range(128):
        loop.add(sleigh_bell(), beat, 0.24 if beat % 2 == 0 else 0.15, 0.35)
        loop.add(sleigh_bell(2), beat + 0.5, 0.07, 0.35)
    loop.space(0.2)
    return loop


def flight_city():
    """Original swing for the big city: vibraphone, walking bass and brushes."""
    opening = ("-:.5 C5:.5 A4 C5:.5 D5:.5 F5 | -:.5 E5:.5 D5:.5 A4:1.5 -:1 | -:.5 D5:.5 Bb4 D5:.5 F5:.5 G5 | -:.5 E5:.5 C5:.5 Bb4:1.5 -:1 |"
               "-:.5 G5:.5 E5 C5:.5 E5:.5 G5 | F#5:1.5 D5:.5 A4 -:1 | Bb4:.5 D5:.5 F5:.5 D5:1.5 G4 | E5:1.5 D5:.5 C5 -:1 |")
    answer = ("-:.5 A5:.5 F5 C5:.5 D5:.5 F5 | Eb5:1.5 C5:.5 A4 -:1 | -:.5 Bb4:.5 D5 F5:.5 A5:.5 G5 | F5:.5 Db5:.5 Bb4:2 -:1 |"
              "-:.5 G5:.5 E5 C5:.5 A4:.5 C5 | D5:.5 F#5:.5 A5 C5:2 | Bb4:.5 D5:.5 G5 E5:.5 C5:.5 D5 | F5:3 -:1 |")
    bridge = ("D5:2 F5:1.5 A5:.5 | G5:2 Db5:2 | C5:2 E5:1.5 A5:.5 | F#5:3 -:1 | F5:1.5 D5:.5 Bb4 D5 | E5:1.5 C#5:.5 A4 C#5 | D5:.5 F5:.5 A5 G5:.5 F5:.5 D5 | E5 C5 G4 -:1")
    chords = ("FM7 Dm7 Gm7 C7 Am7 D7 Gm7 C7 FM7 F7 BbM7 Bbm6 Am7 D7 Gm7/C7 FM7 "
              "BbM7 Bbm6 FM7 D7 Gm7 A7 Dm7 C7")
    loop = Loop(96, 138)
    length = play(loop, opening + answer + bridge, vibes, 0, 0.5, -0.1, 0, True)
    assert length == 96, length
    play(loop, answer, music_box, 32, 0.2, 0.3, 1, True)
    pads(loop, chords, 4, 0.075)
    changes = bars(chords)
    for index, (name, at, size) in enumerate(changes):
        following = bass_note(changes[(index + 1) % len(changes)][0])
        # Walk through the chord, then lean into the next root from a semitone away.
        walk = [bass_note(name, step) for step in (0, 1, 2)] + [following + (1 if following < bass_note(name, 2) else -1)]
        if size < 1:
            walk = [walk[0], walk[3]]
        for beat, note in enumerate(walk):
            loop.add(pluck(pitch(note), 0.5), at * 4 + beat, 0.5)
        for beat in ((1 + 2 / 3, 3) if size == 1 else (1,)):
            for note in voicing(name, 57):
                loop.add(guitar(pitch(note), 0.3), at * 4 + beat, 0.08, 0.35)
    for beat in range(96):
        loop.add(shaker(), beat, 0.17, 0.35)
        if beat % 2:
            loop.add(brush(), beat, 0.2, 0.2)
            loop.add(shaker(5), beat + 2 / 3, 0.13, 0.35)
            loop.add(sleigh_bell(), beat, 0.1, -0.3)
        elif beat % 4 == 0:
            loop.add(kick(), beat, 0.26)
    loop.space(0.2)
    return loop


def flight_coast():
    """Original island tune: steel pan, off-beat guitar and hand drums."""
    first = ("E5:1.5 G5:1.5 E5 | A5:1.5 F5:1.5 C5 | D5:1.5 G5:1.5 B4 | C5:1.5 E5:.5 -:2 |"
             "C5:1.5 E5:1.5 A5 | G5:.5 F5 A4:1.5 C5 | B4:1.5 D5:1.5 F5 | E5:1.5 C5:.5 -:2 |")
    second = ("A5 A5:.5 G5:.5 F5 A5 | G5 G5:.5 F5:.5 D5 G5 | G5:1.5 E5:1.5 B4 | C5:1.5 A4:.5 -:2 |"
              "F5:.5 A5 C5:1.5 F5 | D5:.5 G5 B4:1.5 D5 | E5:1.5 D5:1.5 C5 | G4:1.5 C5:.5 -:2 |")
    close = ("E5:.5 E5:.5 G5 E5:.5 G5:.5 C6 | A5:1.5 C6:.5 A5:2 | B5:.5 B5:.5 G5 D5:.5 F5:.5 G5 | E5:1.5 G5:.5 E5:2 |"
             "A5:1.5 E5:1.5 C5 | F5:1.5 C5:1.5 A4 | B4:.5 D5:.5 F5 A5:.5 G5:.5 B4 | C5:1.5 G4:.5 -:2")
    chords = "C F G C Am F G C F G Em Am F G C C C F G C Am F G7 C"
    loop = Loop(96, 146)
    length = play(loop, first + second + close, steel, 0, 0.5, -0.05)
    assert length == 96, length
    play(loop, close, bell, 64, 0.2, 0.3, 0)
    pads(loop, chords, 4, 0.08)
    for name, at, _ in bars(chords):
        start = at * 4
        for beat, step in ((0, 0), (1.5, 2), (2.5, 3), (3, 2)):
            loop.add(pluck(pitch(bass_note(name, step)), 0.45), start + beat, 0.44)
        for beat in range(4):
            for note in voicing(name, 60)[:3]:
                loop.add(guitar(pitch(note), 0.22), start + beat + 0.5, 0.1, 0.35)
        for beat, f, gain in ((0, 160, 0.3), (1.5, 230, 0.2), (2, 230, 0.16), (3, 160, 0.24), (3.5, 230, 0.2)):
            loop.add(conga(f), start + beat, gain, -0.35)
        for half in range(8):
            loop.add(shaker(), start + half / 2, 0.17 if half % 2 else 0.1, 0.45)
        for beat in (0, 1.5, 3):
            loop.add(block(1350), start + beat, 0.08, -0.5)
        loop.add(sleigh_bell(), start + 2, 0.12, 0.1)
    loop.space(0.18)
    return loop


def results():
    """Original fireside waltz: warm, proud and unhurried."""
    melody = ("F#5:2 A5 | E5:2 C#5 | D5:2 F#5 | C#5:2 A4 | B4 D5 G5 | F#5:2 D5 | E5 G5 B5 | A5:3 |"
              "F#5 G5 A5 | C#6:2 A5 | B5:2 F#5 | A5:2 F#5 | G5 F#5 E5 | F#5 D5 A4 | B4 E5 C#5 | D5:3 |"
              "G5:2 B5 | A5:2 F#5 | G5:2 E5 | F#5:2 D5 | B4 D5 G5 | F#5 A5 D5 | E5 D5 C#5 | D5:3")
    chords = "D A Bm F#m G D Em A D A Bm F#m G D Em/A D G D Em Bm G D A7 D"
    loop = Loop(72, 108)
    length = play(loop, melody, bell, 0, 0.42, -0.1)
    assert length == 72, length
    play(loop, melody, music_box, 0, 0.2, 0.2, 1)
    pads(loop, chords, 3, 0.15)
    for name, at, size in bars(chords):
        loop.add(pluck(pitch(bass_note(name)), 1.0), at * 3, 0.42)
        if size < 1:
            continue
        notes = voicing(name, 62)[:3]
        for i, note in enumerate((notes[0], notes[1], notes[2], notes[1])):
            loop.add(guitar(pitch(note)), at * 3 + 1 + i * 0.5, 0.12, 0.3 if i % 2 else -0.3)
        loop.add(sleigh_bell(), at * 3 + 2, 0.12, 0.3)
        loop.add(shaker(), at * 3 + 1, 0.1, -0.3)
    loop.space(0.28)
    return loop


TRACKS = {f.__name__: f for f in (menu, depot, flight_village, flight_city, flight_coast, results)}
