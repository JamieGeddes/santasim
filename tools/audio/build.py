"""Builds all game audio: python3 tools/audio/build.py [name ...]"""
import os
import sys
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

import music
import sfx
from synth import write_ogg

ROOT = Path(__file__).resolve().parents[2]
MUSIC_RMS = -20.5


def build(name):
    os.chdir(ROOT)
    if name in music.TRACKS:
        loop = music.TRACKS[name]()
        return write_ogg(f"assets/audio/music/{name}.ogg", [loop.left, loop.right], rms=MUSIC_RMS)
    return write_ogg(f"assets/audio/sfx/{name}.ogg", [getattr(sfx, name)()], peak=sfx.PEAKS[name])


if __name__ == "__main__":
    names = sys.argv[1:] or [*sfx.PEAKS, *music.TRACKS]
    with ProcessPoolExecutor(max_workers=6) as pool:
        for path in pool.map(build, names):
            print(path)
