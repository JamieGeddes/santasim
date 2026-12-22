"""Reindeer: 1.4 m at the shoulder, rigged, with a separate "Nose" mesh."""
import math

from mathutils import Vector

from lib import TAU, Builder, animate, blend, rig

LEGS = {"FL": (-0.15, 0.36), "FR": (0.15, 0.36), "BL": (-0.16, -0.38), "BR": (0.16, -0.38)}
KNEE, HOCK = 0.50, 0.10


def reindeer():
    bones = {
        "Root": ((0, 0, 0), (0, 0.2, 0), None),
        "Body": ((0, -0.1, 1.05), (0, 0.35, 1.1), "Root"),
        "Neck": ((0, 0.42, 1.2), (0, 0.62, 1.58), "Body"),
        "Head": ((0, 0.62, 1.6), (0, 0.95, 1.6), "Neck"),
        "Tail": ((0, -0.58, 1.2), (0, -0.74, 1.3), "Body"),
        "EarL": ((-0.14, 0.60, 1.78), (-0.32, 0.56, 1.82), "Head"),
        "EarR": ((0.14, 0.60, 1.78), (0.32, 0.56, 1.82), "Head"),
    }
    for tag, (x, y) in LEGS.items():
        bones["Upper" + tag] = ((x, y, 0.95), (x, y, KNEE), "Body")
        bones["Lower" + tag] = ((x, y, KNEE), (x, y, HOCK), "Upper" + tag)
    arm = rig("ReindeerRig", bones)
    b = Builder(20)
    trunk = blend("Body", "Neck", (0, 0.46, 1.28), (0, 0.5, 0.85), 0.3)

    b.tube([(0, -0.46, 1.10), (0, -0.25, 1.095), (0, 0.05, 1.07), (0, 0.32, 1.10), (0, 0.42, 1.13)],
           [0.22, 0.285, 0.29, 0.285, 0.23], "fur", "Body", seg=20, sub=2)
    b.tube([(0, 0.34, 1.16), (0, 0.48, 1.33), (0, 0.58, 1.52), (0, 0.63, 1.64)], [0.225, 0.175, 0.145, 0.14], "fur", trunk, seg=16, sub=2)
    b.ball((0, 0.02, 0.93), (0.215, 0.42, 0.16), "cream", "Body", seg=16)
    # Chest ruff
    for loc, r in (((0, 0.60, 1.17), (0.15, 0.12, 0.16)), ((0.085, 0.60, 1.29), (0.1, 0.09, 0.13)), ((-0.085, 0.60, 1.29), (0.1, 0.09, 0.13)),
                   ((0, 0.665, 1.42), (0.105, 0.08, 0.12))):
        b.ball(loc, r, "cream", trunk, seg=12)
    b.ball((0, -0.665, 1.27), (0.07, 0.12, 0.075), "fur", "Tail", rot=(-38, 0, 0), seg=12)
    b.ball((0, -0.705, 1.275), (0.05, 0.1, 0.055), "cream", "Tail", rot=(-38, 0, 0), seg=10)

    for tag, (x, y) in LEGS.items():
        back = tag[0] == "B"
        knee = blend("Lower" + tag, "Upper" + tag, (0, 0, KNEE), (0, 0, 1), 0.12)
        s = 1 if x > 0 else -1
        off = -0.035 if back else 0.0
        b.tube([(x * 0.9, y - off, 1.02), (x, y, 0.82), (x, y + off * 0.5, KNEE), (x, y + off, 0.3)], [0.13, 0.115, 0.07, 0.058],
               "fur", knee, seg=12, sub=2)
        b.lathe([(0.055, 0.33), (0.066, 0.30), (0.066, 0.12), (0.06, 0.09)], "cream", "Lower" + tag, seg=12,
                fn=lambda v, x=x, y=y + off: v + Vector((x, y, 0)))
        b.lathe([(0, 0), (0.082, 0), (0.084, 0.03), (0.064, 0.115), (0, 0.125)], "hoof", "Lower" + tag, seg=12, squash=1.12,
                fn=lambda v, x=x, y=y + off + 0.01: v + Vector((x, y, 0)))

    H = "Head"
    b.ball((0, 0.70, 1.71), (0.17, 0.19, 0.175), "fur", H, seg=18)
    b.tube([(0, 0.76, 1.67), (0, 0.9, 1.63), (0, 1.0, 1.62)], [0.125, 0.108, 0.1], "cream", H, seg=16, sub=2)
    b.tube([(-0.065, 1.045, 1.575), (-0.03, 1.085, 1.558), (0.03, 1.085, 1.558), (0.065, 1.045, 1.575)], 0.009, "hoof", H, seg=6, sub=2)
    for s in (1, -1):
        b.ball((0.107 * s, 0.828, 1.765), (0.03, 0.03, 0.05), "white", H, rot=(0, 0, -30 * s), seg=12)
        b.ball((0.110 * s, 0.846, 1.765), (0.022, 0.02, 0.038), "nose", H, rot=(0, 0, -30 * s), seg=10)
        b.ball((0.108 * s, 0.864, 1.781), 0.0085, "white", H, seg=6)
        b.ball((0.225 * s, 0.58, 1.80), (0.115, 0.03, 0.055), "fur", "Ear" + ("R" if s > 0 else "L"), rot=(0, -16 * s, 14 * s), seg=12)
        b.ball((0.228 * s, 0.596, 1.80), (0.085, 0.022, 0.035), "cream", "Ear" + ("R" if s > 0 else "L"), rot=(0, -16 * s, 14 * s), seg=10)
        beam = [(0.07, 0.64, 1.84), (0.15, 0.58, 1.97), (0.27, 0.53, 2.08), (0.33, 0.54, 2.22), (0.30, 0.60, 2.34)]
        tines = [[(0.14, 0.59, 1.955), (0.155, 0.70, 2.02), (0.15, 0.77, 2.10)],
                 [(0.25, 0.54, 2.06), (0.35, 0.55, 2.10), (0.42, 0.58, 2.17)],
                 [(0.31, 0.54, 2.16), (0.245, 0.55, 2.23), (0.215, 0.57, 2.31)]]
        flip = lambda pts: [(p[0] * s, p[1], p[2]) for p in pts]
        b.tube(flip(beam), [0.04, 0.036, 0.034, 0.03, 0.02], "cream", H, seg=8, sub=2)
        for t in tines:
            b.tube(flip(t), [0.03, 0.026, 0.017], "cream", H, seg=7, sub=2)

    # Harness: blanket, girth, collar and bells
    r = 0.302
    rows = []
    for y, grow in ((-0.24, 0), (-0.22, 0.012), (0.18, 0.012), (0.20, 0)):
        rows.append([((r + grow) * math.sin(a), y, 1.075 + (r + grow) * math.cos(a)) for a in (math.radians(d) for d in range(-105, 106, 15))])
    b.sheet(rows, "red", thick=0.012, bone="Body")
    for y in (-0.235, 0.195):
        b.tube([((r + 0.008) * math.sin(math.radians(d)), y, 1.075 + (r + 0.008) * math.cos(math.radians(d))) for d in range(-105, 106, 15)],
               0.02, "gold", "Body", seg=6)
    b.ring((0, 0.475, 1.31), 0.185, 0.034, "red", trunk, rot=(-31, 0, 0), seg=20)
    for a in (-60, -20, 20, 60):
        t = math.radians(a)
        b.ball((0.225 * math.sin(t), 0.475 + 0.225 * math.cos(t) * 0.857, 1.31 - 0.225 * math.cos(t) * 0.515), 0.036, "gold", trunk, seg=10)
    head = (("Head", "EarL", "EarR"), (0, 0.66, 1.62), 1.2)
    b.swell(*head)
    b.build("Reindeer", arm)

    n = Builder(16)
    n.ball((0, 1.10, 1.665), (0.066, 0.058, 0.055), "nose", H)
    n.swell(*head)
    n.build("Nose", arm)

    sin = lambda p, k=1, o=0.0: math.sin(TAU * (p * k + o))
    cos = lambda p, k=1, o=0.0: math.cos(TAU * (p * k + o))

    def idle(p):
        flick = max(0.0, sin(p, 1, 0.1)) ** 12 * sin(p, 6)
        paw = max(0.0, sin(p, 1, -0.3)) ** 3
        return {
            "Body": {"t": (0, 0, 0.0), "s": 1 + 0.008 * sin(p)},
            "Neck": {"r": (4 * sin(p), 0, 5 * sin(p, 1, 0.2))},
            "Head": {"r": (-4 * sin(p, 1, 0.1), 5 * sin(p, 1, 0.35), 8 * sin(p, 1, 0.15))},
            "Tail": {"r": (0, 0, 16 * sin(p, 4) * max(0.0, sin(p)))},
            "EarR": {"r": (0, 24 * flick, 0)}, "EarL": {"r": (0, -8 * sin(p, 1, 0.4), 0)},
            "UpperFR": {"r": (30 * paw, 0, 0)}, "LowerFR": {"r": (-62 * paw, 0, 0)},
        }

    def gallop(p):
        pose = {
            "Body": {"r": (9 * sin(p, 1, 0.05), 0, 0), "t": (0, 0, 0.07 * sin(p, 1, 0.3))},
            "Neck": {"r": (-9 * sin(p, 1, 0.12) - 8, 0, 0)},
            "Head": {"r": (4 * sin(p, 1, 0.25) + 6, 0, 0)},
            "Tail": {"r": (-22 + 16 * sin(p, 1, 0.4), 0, 0)},
            "EarR": {"r": (0, 10 + 14 * sin(p, 1, 0.45), -28)}, "EarL": {"r": (0, -10 - 14 * sin(p, 1, 0.45), 28)},
        }
        for tag, o in (("FR", 0.0), ("FL", -0.09), ("BR", 0.46), ("BL", 0.37)):
            front = tag[0] == "F"
            swing = (48 if front else 44) * cos(p, 1, o) + (6 if front else -4)
            fold = max(0.0, -sin(p, 1, o + 0.04))
            pose["Upper" + tag] = {"r": (swing, 0, 0)}
            pose["Lower" + tag] = {"r": (-10 - (78 if front else 58) * fold, 0, 0)}
        return pose

    animate(arm, "idle", 3.2, idle)
    animate(arm, "gallop", 0.6, gallop)


MODELS = {"reindeer": reindeer}
