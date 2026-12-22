"""Santa's sleigh: a bathtub-like hull with gold trim, runners, bench and an open cargo bed."""
import math

from lib import TAU, Builder, empty, smoothstep

POWER = 0.55
FLOOR = 0.40


def hull(v, inset=0.0):
    """Half width, centre y and half length at height fraction v."""
    f = v ** 0.6
    front, back = 0.72 + 0.50 * f, -1.0 - 0.38 * f
    return 0.53 + 0.25 * f - inset, (front + back) / 2, (front - back) / 2 - inset


def top_z(y):
    back = smoothstep((-0.35 - y) / 0.95) * 0.42
    front = smoothstep((y - 0.45) / 0.75) * 0.30
    return 0.86 + back + front


def signed_pow(x, p):
    return math.copysign(abs(x) ** p, x)


def loop(v, inset, bottom, seg):
    w, yc, l = hull(v, inset)
    out = []
    for k in range(seg):
        a = TAU * (k + 0.5) / seg
        y = yc + l * signed_pow(math.sin(a), POWER)
        out.append((w * signed_pow(math.cos(a), POWER), y, bottom + (top_z(y) - bottom) * v))
    return out


def side_point(y, v, side, out=0.0):
    w, yc, l = hull(v)
    s = min(1, abs((y - yc) / l)) ** (1 / POWER)
    x = w * math.sqrt(max(0, 1 - s * s)) ** POWER
    return (side * (x + out), y, 0.30 + (top_z(y) - 0.30) * v)


def sleigh():
    b = Builder()
    seg = 36
    steps = [0, 0.06, 0.25, 0.5, 0.75, 1.0]
    outer = [loop(v, 0, 0.30, seg) for v in steps]
    inner = [loop(v, 0.06, FLOOR, seg) for v in reversed(steps)]
    b.rings(outer + inner, ("red", "dark_red"), mat_of=lambda i, k: int(i >= len(steps)), cap=(True, False))
    b.box((0, -0.14, FLOOR - 0.01), (1.0, 1.72, 0.04), "wood", r=0.0)
    rim = [((p[0] + q[0]) / 2, (p[1] + q[1]) / 2, p[2]) for p, q in zip(outer[-1], inner[0])]
    b.tube(rim, 0.052, "gold", closed=True, seg=7)
    for s in (1, -1):
        # Scroll on the flank
        pts = []
        for i in range(22):
            t = i / 21
            a = math.radians(200 + 560 * t)
            r = 0.06 + 0.15 * t
            pts.append(side_point(-0.78 + r * math.cos(a), 0.56 + 1.25 * r * math.sin(a), s, 0.012))
        for i in range(1, 9):
            t = i / 8
            pts.append(side_point(-0.62 + 1.35 * t, 0.62 - 0.26 * math.sin(math.pi * t) + 0.12 * t, s, 0.012))
        b.tube(pts, [0.026] * 24 + [0.026 - 0.002 * i for i in range(6)], "gold", seg=5)
        # Runner with a front curl
        x = s * 0.56
        run = [(x, -1.55, 0.14), (x, -1.40, 0.05), (x, -1.1, 0.045), (x, 0.0, 0.045), (x, 0.9, 0.045), (x, 1.22, 0.09),
               (x, 1.46, 0.27), (x, 1.53, 0.50), (x, 1.40, 0.68), (x, 1.22, 0.66), (x, 1.17, 0.52), (x, 1.27, 0.46)]
        b.tube(run, [0.045] * 9 + [0.042, 0.038, 0.034], "gold", seg=7, sub=2)
        for y in (-0.85, 0.05, 0.75):
            b.tube([(x, y, 0.05), (x * 0.96, y - 0.02, 0.2), (x * 0.8, y, 0.36)], [0.04, 0.032, 0.045], "gold", seg=8, sub=2)
    # Bench: seat, padded back
    b.box((0, 0.22, 0.56), (1.08, 0.46, 0.34), "dark_red", r=0.05, drop=("-z",))
    b.box((0, 0.24, 0.75), (1.22, 0.50, 0.13), "cream", r=0.055, seg=3)
    for x in (-0.4, 0, 0.4):
        b.box((x, -0.06, 0.99), (0.42, 0.15, 0.46), "cream", r=0.07, seg=3, rot=(8, 0, 0))
    b.box((0, -0.14, 0.82), (1.28, 0.08, 0.84), "dark_red", r=0.03, rot=(8, 0, 0))
    # Front lantern and bells on the nose
    b.tube([(0, 1.18, 0.9), (0, 1.34, 0.98), (0, 1.42, 0.92)], 0.022, "gold", seg=6, sub=2)
    b.lathe([(0.075, 0.66), (0.085, 0.69), (0.085, 0.84), (0.05, 0.9), (0, 0.92)], ("gold", "lamp"), seg=10,
            mat_of=lambda i, k: int(i == 1), m=None, fn=lambda v: v + type(v)((0, 1.42, 0)))
    b.ball((0, 1.42, 0.665), (0.08, 0.08, 0.03), "gold", seg=10)
    b.build("Sleigh")
    empty("Seat", (0, 0.24, 0.81))
    empty("Cargo", (0, -0.72, FLOOR))
    empty("Harness", (0, 1.22, 0.55))


MODELS = {"sleigh": sleigh}
