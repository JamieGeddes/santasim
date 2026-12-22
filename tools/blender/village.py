"""Depot and village props: chimney, trees, sweets, workshop, conveyor, sack, star, lamp post."""
import math
import random

from mathutils import Vector

from lib import TAU, Builder, at, smooth_path
from presents import bow


def squircle(half, z, n=24, power=0.4, wobble=None):
    out = []
    for k in range(n):
        a = TAU * (k + 0.5) / n
        c, s = math.cos(a), math.sin(a)
        r = half + (wobble(k) if wobble else 0)
        out.append((r * math.copysign(abs(c) ** power, c), r * math.copysign(abs(s) ** power, s), z))
    return out


def chimney():
    b = Builder()
    rng = random.Random(4)
    half, deep, row_h = 0.53, 0.13, 0.30
    for row in range(4):
        spans = [0.31, 0.31, 0.31] if row % 2 == 0 else [0.155, 0.31, 0.31, 0.155]
        for side in range(4):
            x = -half
            for w in spans:
                cx = x + w / 2
                if row % 2:
                    cx = -cx
                b.box((cx, half - deep / 2, row_h * (row + 0.5)), (w - 0.018, deep, row_h - 0.022),
                      rng.choice(["brick", "brick", "brick_light"]), r=0.022, seg=1, drop=("-y",),
                      fn=lambda v, m=at(rot=(0, 0, 90 * side)): m @ v)
                x += w
    # Mortar shell, dark flue and floor
    sq = lambda h, z: squircle(h, z, 16, 0.12)
    b.rings([sq(0.505, 0.0), sq(0.505, 1.22)], "mortar", cap=(True, False))
    b.rings([sq(0.40, 1.24), sq(0.40, 0.05)], "soot", cap=(False, False), recalc=False)
    b.rings([sq(0.40, 0.05), [(0, 0, 0.05)]], "soot", cap=(False, False), recalc=False)
    # Stone cap
    cap = [(0.40, 1.19), (0.555, 1.19), (0.60, 1.23), (0.60, 1.40), (0.565, 1.44), (0.43, 1.44), (0.395, 1.40), (0.395, 1.19)]
    b.rings([squircle(h, z, 24, 0.22) for h, z in cap], "stone", cap=(False, False))
    b.build("Chimney")
    s = Builder()
    drip = [rng.uniform(-0.07, 0.0) for _ in range(24)]
    lump = [rng.uniform(-0.015, 0.02) for _ in range(24)]
    rings = []
    for h, z, d in ((0.425, 1.43, 0), (0.42, 1.52, 0), (0.46, 1.585, 1), (0.52, 1.595, 1), (0.575, 1.55, 1), (0.598, 1.47, 1), (0.60, 1.42, 2)):
        ring = squircle(h, z, 24, 0.25)
        rings.append([(x, y, zz + (lump[k] if d == 1 else drip[k] if d == 2 else 0)) for k, (x, y, zz) in enumerate(ring)])
    s.rings(rings, "snow", closed=True)
    s.build("Snow")


def pine_snowy():
    b = Builder()
    rng = random.Random(2)
    b.lathe([(0, 0), (0.2, 0), (0.15, 0.25), (0.14, 0.8)], "dark_wood", seg=10)
    n = 20
    tiers = [(0.45, 1.30, 1.25), (1.25, 1.06, 1.15), (2.0, 0.80, 1.05), (2.7, 0.55, 1.3)]
    for t, (z, r, h) in enumerate(tiers):
        turn = rng.uniform(0, 1)

        def ring(f, dz, wave, scale=1.0):
            out = []
            for k in range(n):
                a = TAU * (k + turn) / n
                w = 1 if k % 2 else -1
                rr = r * f * scale * (1 + wave * w)
                out.append((rr * math.cos(a), rr * math.sin(a), z + dz * h - (0.09 * w * wave * 8 * r if wave else 0)))
            return out
        b.rings([[(0, 0, z + 0.12)], ring(0.8, 0.06, 0.08), ring(1.0, 0.0, 0.1), ring(0.93, 0.13, 0.06), ring(0.55, 0.48, 0),
                 ring(0.22, 0.82, 0), [(0, 0, z + h)]], "pine")
        b.rings([ring(0.72, 0.30, 0.08, 1.0), ring(0.74, 0.36, 0.05, 1.03), ring(0.56, 0.53, 0, 1.1), ring(0.22, 0.86, 0, 1.25),
                 [(0, 0, z + h + 0.05)]], "snow", cap=(True, False))
    b.build("PineSnowy", sharp=70)


def snowman():
    b = Builder(18)
    b.ball((0, 0, 0.36), (0.42, 0.40, 0.38), "snow", fn=lambda v: Vector((v.x, v.y, max(v.z, 0))))
    b.ball((0, 0, 0.86), (0.31, 0.30, 0.29), "snow")
    b.ball((0, 0, 1.25), (0.225, 0.22, 0.21), "snow")
    b.tube([(0, 0.20, 1.24), (0, 0.32, 1.235), (0, 0.45, 1.21)], [0.042, 0.03, 0.006], "orange", seg=8)
    for s in (1, -1):
        b.ball((0.08 * s, 0.195, 1.31), (0.026, 0.02, 0.034), "black", seg=8)
        b.ball((0.135 * s, 0.17, 1.22), (0.035, 0.02, 0.027), "rosy", rot=(0, 0, -38 * s), seg=8)
        b.tube([(0.27 * s, 0, 0.92), (0.46 * s, 0.03, 1.05), (0.64 * s, 0.05, 1.22)], [0.026, 0.021, 0.016], "dark_wood", seg=6)
        b.tube([(0.54 * s, 0.04, 1.12), (0.65 * s, 0.05, 1.12)], [0.016, 0.01], "dark_wood", seg=6)
        b.ball((0.64 * s, 0.05, 1.22), (0.062, 0.05, 0.068), "green", seg=10)
    for a in (-32, -16, 0, 16, 32):
        t = math.radians(a)
        b.ball((0.115 * math.sin(t) * 1.4, 0.205 - 0.02 * abs(a) / 32, 1.165 + 0.055 * (1 - math.cos(t)) * 3), 0.014, "black", seg=6)
    for z, y in ((0.98, 0.275), (0.86, 0.30), (0.74, 0.28)):
        b.ball((0, y, z), (0.03, 0.02, 0.03), "black", seg=8)
    b.ring((0, 0, 1.075), 0.195, 0.05, "red", seg=18)
    b.box((0.12, 0.27, 0.94), (0.11, 0.045, 0.27), "red", r=0.018, rot=(-6, -8, 0))
    b.box((0.135, 0.283, 0.83), (0.115, 0.05, 0.05), "white", r=0.012, rot=(-6, -8, 0), seg=1)
    tilt = (-6, 9, 0)
    b.lathe([(0, -0.01), (0.25, -0.01), (0.25, 0.02), (0.16, 0.025), (0.15, 0.1), (0.165, 0.27), (0, 0.275)], "black",
            m=at((0.015, -0.01, 1.41), tilt), seg=18)
    b.lathe([(0.163, 0.03), (0.163, 0.085)], "red", m=at((0.015, -0.01, 1.41), tilt), seg=18, cap=(False, False))
    b.build("Snowman")


def candy_cane():
    b = Builder()
    path = [(0, 0, 0.1 + 0.15 * i) for i in range(10)]
    path += [(0.30 - 0.30 * math.cos(math.radians(a)), 0, 1.60 + 0.30 * math.sin(math.radians(a))) for a in range(0, 200, 28)]
    path = smooth_path(path, 3)
    b.tube([(p[0] - 0.12, p[1], p[2]) for p in path], 0.1, ("red", "white"), seg=16, up=(0, 1, 0), twist=0.55, mat_of=lambda i, k: int(k % 16 >= 8))
    b.ball((-0.12, 0, 0.02), (0.26, 0.24, 0.12), "snow", seg=14, fn=lambda v: Vector((v.x, v.y, max(v.z, 0))))
    g = Builder()
    bow(g, 0, 0.26, "green")
    m = at((-0.12, 0.09, 1.18), (90, 0, 180))
    b2 = len(b.verts)
    b.verts += [m @ v for v in g.verts]
    b.weights += g.weights
    b.names.append("green")
    b.mats += [len(b.names) - 1] * len(g.mats)
    b.faces += [[b2 + i for i in f] for f in g.faces]
    b.build("CandyCane")


def star():
    b = Builder()
    pts = []
    for k in range(10):
        a = TAU * k / 10
        r = 0.42 if k % 2 == 0 else 0.245
        for off in ((-0.055, 0.055) if k % 2 == 0 else (0,)):
            pts.append((r * math.sin(a + off * 2.2), r * math.cos(a + off * 2.2)))
    n = len(pts)
    closed = smooth_path([pts[-1]] + pts + pts[:2], 4)[4:4 + n * 4]
    rings = []
    for f, d in ((0, 0.14), (0.35, 0.125), (0.7, 0.095), (0.92, 0.055), (1, 0.0), (0.92, -0.055), (0.7, -0.095), (0.35, -0.125), (0, -0.14)):
        rings.append([(0, d, 0.36)] if f == 0 else [(x * f, d, 0.36 + z * f) for x, z in closed])
    b.rings(rings, "star")
    low = min(v.z for v in b.verts)
    b.verts = [v - Vector((0, 0, low)) for v in b.verts]
    b.build("Star", sharp=80, weighted=False)


def lamp_post():
    b = Builder(12)
    b.lathe([(0, 0), (0.2, 0), (0.2, 0.08), (0.13, 0.16), (0.11, 0.42), (0.07, 0.5), (0.052, 0.6), (0.045, 2.3), (0.075, 2.36), (0.05, 2.42), (0.14, 2.5)],
            "dark_green")
    b.ring((0, 0, 0.56), 0.062, 0.022, "gold", tseg=6)
    b.ring((0, 0, 2.32), 0.055, 0.02, "gold", tseg=6)
    b.lathe([(0.115, 2.49), (0.165, 2.82)], "lamp", seg=6, cap=(True, True))
    for k in range(6):
        a = TAU * k / 6
        b.tube([(0.12 * math.cos(a), 0.12 * math.sin(a), 2.49), (0.172 * math.cos(a), 0.172 * math.sin(a), 2.83)], 0.013, "dark_green", seg=5, ends="flat")
    b.lathe([(0, 2.81), (0.235, 2.81), (0.235, 2.84), (0.1, 2.93), (0, 2.95)], "dark_green")
    b.lathe([(0.22, 2.845), (0.232, 2.865), (0.18, 2.93), (0.09, 2.985), (0, 3.0)], "snow")
    # Wreath with bow
    b.ring((0, 0.09, 1.95), 0.17, 0.052, "pine", rot=(90, 0, 0), seg=16, tseg=6)
    for k in range(6):
        a = TAU * (k + 0.5) / 6
        b.ball((0.17 * math.sin(a), 0.145, 1.95 + 0.17 * math.cos(a)), 0.024, "gold", seg=6)
    for s in (1, -1):
        b.ball((0.062 * s, 0.155, 1.79), (0.066, 0.03, 0.045), "red", rot=(0, -14 * s, 0), seg=8)
        b.box((0.04 * s, 0.15, 1.71), (0.045, 0.018, 0.14), "red", r=0.0, rot=(0, -14 * s, 0))
    b.ball((0, 0.17, 1.79), 0.032, "red", seg=8)
    b.build("LampPost")


def sack():
    b = Builder(20)

    def lumpy(v):
        a = math.atan2(v.y, v.x)
        f = min(1.0, max(0.0, v.z / 0.2)) * min(1.0, max(0.0, (0.72 - v.z) / 0.2))
        k = 1 + f * (0.05 * math.sin(3 * a + 1) + 0.035 * math.sin(5 * a + v.z * 9))
        return Vector((v.x * k, v.y * k, max(v.z, 0.0)))
    b.lathe([(0, 0), (0.3, 0.0), (0.39, 0.09), (0.415, 0.25), (0.38, 0.45), (0.28, 0.62), (0.225, 0.69), (0.265, 0.77), (0.31, 0.82), (0.29, 0.82), (0.21, 0.74), (0, 0.72)],
            "red", sub=2, fn=lumpy)
    b.ring((0, 0, 0.82), 0.3, 0.042, "white", seg=20)
    b.ring((0, 0, 0.69), 0.232, 0.026, "gold", seg=20, tseg=6)
    for s in (1, -1):
        b.tube([(0.02 * s, 0.25, 0.69), (0.1 * s, 0.32, 0.7), (0.12 * s, 0.33, 0.64), (0.02 * s, 0.26, 0.68)], 0.016, "gold", seg=5, sub=2)
        b.tube([(0.01 * s, 0.26, 0.68), (0.05 * s, 0.32, 0.58), (0.06 * s, 0.36, 0.5)], [0.016, 0.016, 0.026], "gold", seg=5)
    # Presents peeping out
    b.box((-0.12, -0.06, 0.88), (0.25, 0.25, 0.25), "p_rocket", rot=(12, -14, 20), r=0.02, seg=1)
    b.box((-0.12, -0.06, 0.88), (0.06, 0.262, 0.262), "white", rot=(12, -14, 20), r=0.0)
    b.ball((0.13, -0.08, 0.86), 0.13, "p_ball", seg=14)
    b.ball((0.05, 0.12, 0.88), (0.115, 0.1, 0.1), "p_teddy", seg=14)
    b.ball((0.05, 0.205, 0.86), (0.045, 0.035, 0.035), "cream", seg=8)
    b.ball((0.05, 0.237, 0.872), 0.016, "black", seg=6)
    for s in (1, -1):
        b.ball((0.05 + 0.085 * s, 0.11, 0.96), (0.04, 0.028, 0.04), "p_teddy", seg=8)
        b.ball((0.05 + 0.045 * s, 0.205, 0.905), 0.013, "black", seg=6)
    b.build("Sack")


def conveyor():
    """2 m tile along Y. Belt top at 0.80. Ribs repeat every 0.25 m, so sliding them loops."""
    b = Builder()
    for s in (1, -1):
        b.box((0.47 * s, 0, 0.75), (0.12, 2.0, 0.24), "red", r=0.03)
        b.box((0.47 * s, 0, 0.885), (0.09, 2.0, 0.04), "gold", r=0.012, seg=1)
        for y in (-0.7, 0.7):
            b.box((0.44 * s, y, 0.33), (0.1, 0.12, 0.62), "white", r=0.02, seg=1)
            b.box((0.44 * s, y, 0.03), (0.17, 0.2, 0.06), "red", r=0.02, seg=1)
        for i in range(8):
            b.ball((0.532 * s, -0.875 + 0.25 * i, 0.75), (0.014, 0.036, 0.036), "white", seg=8)
    for y in (-0.7, 0.7):
        b.box((0, y, 0.3), (0.84, 0.07, 0.07), "white", r=0.015, seg=1)
    b.box((0, 0, 0.66), (0.86, 2.0, 0.06), "dark_red", r=0)
    b.build("Conveyor")
    belt = Builder()
    belt.box((0, 0, 0.745), (0.84, 2.0, 0.09), "rubber", r=0)
    belt.build("Belt")
    ribs = Builder()
    for i in range(8):
        y = -0.875 + 0.25 * i
        ribs.slab([(-0.36, -0.045), (0, 0.045), (0.36, -0.045), (0.36, -0.015), (0, 0.075), (-0.36, -0.015)], 0.012, "steel", m=at((0, y, 0.794)))
    ribs.build("BeltRibs")


def workshop():
    """Timber workshop, door facing forward."""
    b = Builder(12)
    w, d, h, rise = 7.6, 6.0, 3.3, 2.7
    b.box((0, 0, 0.2), (w + 0.35, d + 0.35, 0.4), "stone", r=0.08, drop=("-z",))
    b.box((0, 0, h / 2 + 0.3), (w, d, h), "red", r=0.06, drop=("-z", "+z"))
    gable = [(-w / 2, 0), (w / 2, 0), (0, rise)]
    b.slab(gable, d, "red", m=at((0, 0, h + 0.28), (90, 0, 0)))
    for x in (-w / 2, w / 2):
        for y in (-d / 2, d / 2):
            b.box((x, y, h / 2 + 0.35), (0.34, 0.34, h - 0.05), "white", r=0.05, seg=1)
    for y in (d / 2 + 0.02, -d / 2 - 0.02):
        b.box((0, y, h + 0.27), (w + 0.1, 0.16, 0.26), "white", r=0.04, seg=1)
    # Roof: timber decks under thick snow
    slope = math.degrees(math.atan2(rise, w / 2))
    run = math.hypot(rise, w / 2) + 0.75
    for s in (1, -1):
        ux, uz = math.cos(math.radians(slope)), -math.sin(math.radians(slope))
        mid = run / 2 - 0.02
        cx, cz = s * ux * mid, h + 0.3 + rise + uz * mid
        nx, nz = s * -uz, ux
        b.box((cx + nx * 0.08, 0, cz + nz * 0.08), (run, d + 1.1, 0.2), "dark_wood", rot=(0, s * slope, 0), r=0.04, seg=1)
        b.box((cx + nx * 0.29, 0, cz + nz * 0.29), (run + 0.02, d + 1.0, 0.32), "snow", rot=(0, s * slope, 0), r=0.15, seg=3)
        # Icicle-like drips under the eaves
        ex, ez = s * ux * (run - 0.12), h + 0.3 + rise + uz * (run - 0.12)
        for i in range(9):
            y = -d / 2 - 0.2 + (d + 0.4) * i / 8
            b.lathe([(0.0, -0.32 - 0.12 * (i % 3)), (0.075, 0.1)], "snow", m=at((ex, y, ez + 0.05)), seg=6)
    b.tube([(0, -d / 2 - 0.45, h + rise + 0.72), (0, d / 2 + 0.45, h + rise + 0.72)], 0.24, "snow", seg=10)
    front = d / 2
    # Double door under an arch, 2.5 m tall
    arch = lambda hw, hh: [(-hw, 0), (hw, 0), (hw, hh)] + [(hw * math.cos(math.radians(a)), hh + hw * 0.62 * math.sin(math.radians(a))) for a in range(20, 161, 20)] + [(-hw, hh)]
    wall = lambda x, y, z: at((x, y, z), (90, 0, 0))
    b.slab(arch(1.28, 1.9), 0.3, "white", m=wall(0, front + 0.05, 0.38), r=0.05, seg=1)
    b.slab(arch(1.08, 1.85), 0.2, "dark_green", m=wall(0, front + 0.14, 0.38))
    b.box((0, front + 0.25, 1.6), (0.05, 0.03, 2.4), "black", r=0)
    for s in (1, -1):
        b.box((0.55 * s, front + 0.25, 1.95), (0.55, 0.04, 0.6), "window", r=0)
        b.box((0.55 * s, front + 0.26, 1.95), (0.05, 0.05, 0.62), "white", r=0)
        b.box((0.55 * s, front + 0.26, 1.95), (0.57, 0.05, 0.05), "white", r=0)
        b.box((0.55 * s, front + 0.25, 1.0), (0.6, 0.05, 0.7), "green", r=0.02, seg=1)
        b.ball((0.14 * s, front + 0.29, 1.3), 0.06, "gold", seg=8)
        # Candy-striped posts either side
        b.lathe([(0.12, 0.4 + 0.24 * i) for i in range(12)], ("red", "white"), m=at((1.62 * s, front + 0.42, 0)), seg=10, mat_of=lambda i, k: i % 2)
        b.ball((1.62 * s, front + 0.42, 3.12), 0.19, "gold", seg=10)
    b.box((0, front + 0.55, 0.12), (3.7, 1.1, 0.24), "stone", r=0.05, seg=1)
    b.box((0, front + 0.45, 0.3), (3.6, 0.8, 0.22), "stone", r=0.05, seg=1)

    def window(m, ww=1.0, hh=1.15):
        f = lambda v: m @ v
        b.box((0, 0.03, 0), (ww + 0.26, 0.16, hh + 0.26), "white", r=0.04, seg=1, fn=f)
        b.box((0, 0.1, 0), (ww, 0.06, hh), "window", r=0, fn=f)
        b.box((0, 0.13, 0), (0.07, 0.05, hh), "white", r=0, fn=f)
        b.box((0, 0.13, 0), (ww, 0.05, 0.07), "white", r=0, fn=f)
        b.box((0, 0.16, -hh / 2 - 0.13), (ww + 0.4, 0.34, 0.12), "snow", r=0.05, seg=1, fn=f)
    for s in (1, -1):
        window(at((2.65 * s, front, 1.95)))
        for y in (-1.5, 1.5):
            window(at((s * w / 2, y, 1.95), (0, 0, -90 * s)))
        window(at((1.9 * s, -front, 1.95), (0, 0, 180)))
    # Attic clock and star
    b.lathe([(0.62, -0.06), (0.62, 0.1), (0.54, 0.14), (0, 0.14)], ("gold", "gold", "window"), m=at((0, front, 4.55), (-90, 0, 0)), seg=20,
            mat_of=lambda i, k: i)
    b.box((0.0, front + 0.16, 4.72), (0.06, 0.03, 0.36), "black", r=0)
    b.box((0.11, front + 0.16, 4.5), (0.26, 0.03, 0.06), "black", r=0, rot=(0, 25, 0))
    # Fairy lights along the front gable
    for s in (1, -1):
        for i in range(1, 8):
            t = i / 8
            b.ball((s * (w / 2 + 0.35) * t, front + 0.62, h + 0.3 + rise * (1 - t * (w / 2 + 0.35) / (w / 2)) - 0.1), 0.075, "lamp", seg=6)
    # Chimney
    b.box((-2.2, -1.2, h + rise + 0.2), (0.95, 0.95, 2.2), "brick", r=0.05, seg=1)
    b.box((-2.2, -1.2, h + rise + 1.3), (1.15, 1.15, 0.22), "stone", r=0.05, seg=1)
    b.box((-2.2, -1.2, h + rise + 1.48), (1.1, 1.1, 0.2), "snow", r=0.09)
    b.build("Workshop")


MODELS = {"chimney": chimney, "pine_snowy": pine_snowy, "snowman": snowman, "candy_cane": candy_cane, "workshop": workshop,
          "conveyor": conveyor, "sack": sack, "star": star, "lamp_post": lamp_post}
