"""Coast region: whitewash, terracotta and turquoise."""
import math
import random

from mathutils import Vector

from lib import TAU, Builder, at, smooth_path


class House(Builder):
    """Adds wall fittings. A wall frame has its origin on the wall, +Y pointing outwards."""

    def on(self, wall, loc, size, mat, r=0.0, rot=(0, 0, 0)):
        self.box(loc, size, mat, r=r, seg=1, rot=rot, fn=lambda v: wall @ v)

    def window(self, wall, w=0.9, h=1.2, shutters="turquoise", flowers=False):
        self.on(wall, (0, 0.03, 0), (w + 0.2, 0.14, h + 0.2), "whitewash", r=0.03)
        self.on(wall, (0, 0.09, 0), (w, 0.06, h), "window")
        self.on(wall, (0, 0.12, 0), (0.06, 0.04, h), "whitewash")
        self.on(wall, (0, 0.12, h * 0.12), (w, 0.04, 0.06), "whitewash")
        self.on(wall, (0, 0.13, -h / 2 - 0.12), (w + 0.34, 0.3, 0.1), "terracotta", r=0.025)
        if shutters:
            for s in (1, -1):
                x = s * (w * 0.78 + 0.08)
                self.on(wall, (x, 0.07, 0), (w * 0.5, 0.09, h + 0.1), shutters)
        if flowers:
            self.on(wall, (0, 0.24, -h / 2 + 0.02), (w + 0.1, 0.24, 0.2), "terracotta", r=0.03)
            for i in range(5):
                x = (i - 2) * (w / 5)
                self.ball(tuple(wall @ Vector((x, 0.26, -h / 2 + 0.2))), 0.13, "rosy" if i % 2 else "leaf", seg=6, rows=4)

    def arch(self, w, h, steps=7):
        """Doorway outline, h to the crown."""
        r = w / 2
        return [(-r, 0), (r, 0)] + [(r * math.cos(math.pi * i / steps), h - r + r * math.sin(math.pi * i / steps)) for i in range(steps + 1)]

    def door(self, wall, w=1.15, h=2.3, mat="turquoise"):
        flat = at(rot=(90, 0, 0))
        big = [(x * (1 + 0.36 / w), z * (1 + 0.18 / h)) for x, z in self.arch(w, h)]
        self.slab(big, 0.2, "whitewash", m=wall @ at((0, 0.05, 0)) @ flat, r=0.03, seg=1)
        self.slab(self.arch(w, h), 0.12, mat, m=wall @ at((0, 0.12, 0)) @ flat)
        self.on(wall, (0, 0.185, h * 0.45), (0.05, 0.02, h * 0.86), "whitewash")
        self.on(wall, (0, 0.19, h * 0.70), (w * 0.62, 0.03, 0.42), "window")
        self.ball(tuple(wall @ Vector((0.14, 0.2, 1.05))), 0.055, "gold", seg=6)
        self.on(wall, (0, 0.4, 0.07), (w + 0.7, 0.9, 0.14), "terracotta", r=0.04)

    def lantern(self, wall):
        self.on(wall, (0, 0.12, 0.2), (0.06, 0.24, 0.06), "black")
        self.on(wall, (0, 0.22, 0.02), (0.18, 0.18, 0.28), "lamp")
        self.on(wall, (0, 0.22, 0.19), (0.26, 0.26, 0.07), "black")

    def block(self, x0, x1, y0, y1, z0, z1, roof=True, parapet=0.42):
        """Soft-cornered whitewashed box with a terracotta-paved flat roof inside a parapet. Roof deck is at z1."""
        cx, cy, w, d = (x0 + x1) / 2, (y0 + y1) / 2, x1 - x0, y1 - y0
        self.box((cx, cy, (z0 + z1) / 2), (w, d, z1 - z0), "whitewash", r=0.12, drop=("-z",))
        if roof:
            self.box((cx, cy, z1), (w - 0.5, d - 0.5, 0.06), "terracotta", r=0)
            t, z = 0.32, z1 + parapet / 2 - 0.15
            tall = parapet + 0.3
            for s in (1, -1):
                self.box((cx + s * (w / 2 - t / 2 + 0.03), cy, z), (t, d + 0.06, tall), "whitewash", r=0.07, seg=1, drop=("-z",))
                self.box((cx, cy + s * (d / 2 - t / 2 + 0.03), z), (w + 0.06, t, tall), "whitewash", r=0.07, seg=1, drop=("-z",))
            for s in (1, -1):
                self.box((cx, cy + s * (d / 2 + 0.04), z1 - 0.22), (w + 0.1, 0.1, 0.16), "terracotta", r=0.03, seg=1)
                self.box((cx + s * (w / 2 + 0.04), cy, z1 - 0.22), (0.1, d + 0.1, 0.16), "terracotta", r=0.03, seg=1)

    def tiles(self, x0, x1, y, z, reach=0.95):
        """Little pitched canopy of round terracotta tiles."""
        n = max(3, round((x1 - x0) / 0.36))
        for i in range(n):
            x = x0 + (x1 - x0) * (i + 0.5) / n
            self.tube([(x, y - 0.05, z + 0.38), (x, y + reach, z)], 0.17, "terracotta", seg=5, ends="flat")

    def lights(self, a, b, n, sag=0.3):
        """String of bulbs between two points."""
        for i in range(n + 1):
            t = i / n
            p = Vector(a).lerp(Vector(b), t)
            p.z -= sag * math.sin(math.pi * ((t * 2) % 1.0 if 0 < t < 1 else 0))
            self.ball(tuple(p), 0.07, "lamp", seg=6, rows=4)

    def pot(self, x, y, z=0.0, size=1.0, plant="leaf"):
        self.lathe([(0, 0), (0.17, 0), (0.25, 0.36), (0.28, 0.37), (0.28, 0.45), (0, 0.45)], "terracotta", seg=10, m=at((x, y, z), scale=size))
        for dx, dy, dz, r in ((0, 0, 0.66, 0.27), (0.14, 0.08, 0.55, 0.19), (-0.14, 0.05, 0.57, 0.18)):
            self.ball((x + dx * size, y + dy * size, z + dz * size), r * size, plant, seg=8, rows=5)
        for dx, dy, dz in ((0.12, 0.2, 0.7), (-0.1, 0.22, 0.62), (0.0, 0.1, 0.92)):
            self.ball((x + dx * size, y + dy * size, z + dz * size), 0.08 * size, "rosy", seg=6, rows=4)


FRONT = lambda x, y, z: at((x, y, z))
BACK = lambda x, y, z: at((x, y, z), (0, 0, 180))
RIGHT = lambda x, y, z: at((x, y, z), (0, 0, -90))
LEFT = lambda x, y, z: at((x, y, z), (0, 0, 90))


def coast_house_a():
    """Cottage, one storey. Roof deck 3.4 m."""
    b = House(12)
    w, d, h = 3.7, 3.1, 3.4
    b.block(-w, w, -d, d, 0, h)
    b.box((0, 0, 0.18), (2 * w + 0.12, 2 * d + 0.12, 0.36), "turquoise", r=0.04, seg=1, drop=("-z",))
    b.door(FRONT(0.0, d, 0.0))
    b.tiles(-1.1, 1.1, d, 2.62)
    for s in (1, -1):
        b.window(FRONT(2.35 * s, d, 1.75), flowers=True)
        b.window(RIGHT(w, 1.4 * s, 1.75))
        b.window(LEFT(-w, 1.4 * s, 1.75))
        b.window(BACK(1.8 * s, -d, 1.75))
        b.lights((0, d + 0.1, h + 0.42), (s * (w + 0.05), d + 0.1, h + 0.42), 8)
    b.lantern(FRONT(1.32, d, 2.0))
    b.pot(-1.25, d + 0.55)
    b.pot(1.35, d + 0.5, size=0.8)
    b.build("CoastHouseA")


def coast_house_b():
    """Town house, two storeys with a balcony. Roof deck 6.2 m."""
    b = House(12)
    w, d, h = 3.3, 3.2, 6.2
    b.block(-w, w, -d, d, 0, h)
    b.box((0, 0, 0.2), (2 * w + 0.12, 2 * d + 0.12, 0.4), "terracotta", r=0.04, seg=1, drop=("-z",))
    b.box((0, 0, 3.12), (2 * w + 0.1, 2 * d + 0.1, 0.14), "turquoise", r=0.03, seg=1)
    b.door(FRONT(-1.5, d, 0), mat="terracotta")
    b.window(FRONT(1.4, d, 1.75), w=1.3, flowers=True)
    # Balcony
    b.box((0, d + 0.6, 3.12), (4.6, 1.3, 0.2), "whitewash", r=0.05)
    for x in (-2.0, 0, 2.0):
        b.tube([(x, d + 0.02, 2.4), (x, d + 0.5, 2.75), (x, d + 0.95, 3.04)], 0.08, "dark_wood", seg=6, sub=2)
    b.box((0, d + 1.18, 4.1), (4.6, 0.1, 0.1), "turquoise", r=0.03, seg=1)
    for s in (1, -1):
        b.box((2.25 * s, d + 0.6, 4.1), (0.1, 1.2, 0.1), "turquoise", r=0.03, seg=1)
        for y in (0.3, 0.75):
            b.box((2.25 * s, d + y, 3.65), (0.06, 0.06, 0.86), "turquoise", r=0)
    for i in range(13):
        b.box((-2.25 + 0.375 * i, d + 1.18, 3.65), (0.06, 0.06, 0.86), "turquoise", r=0)
    b.lights((-2.25, d + 1.26, 4.1), (2.25, d + 1.26, 4.1), 10, 0.25)
    # Tall balcony windows and the rest
    b.window(FRONT(0, d, 4.35), w=1.2, h=1.9)
    for s in (1, -1):
        b.window(FRONT(2.35 * s, d, 4.75), w=0.7)
        for z in (1.75, 4.75):
            b.window(RIGHT(w, 1.5 * s, z))
            b.window(LEFT(-w, 1.5 * s, z))
            b.window(BACK(1.5 * s, -d, z))
    b.tiles(-1.7, 1.7, d, 5.42, 0.7)
    b.lantern(FRONT(-0.45, d, 2.05))
    b.pot(-2.6, d + 0.55)
    b.pot(2.7, d + 0.6, size=0.9)
    b.build("CoastHouseB")


def coast_house_c():
    """Stepped villa: tower block on the left (roof 6.0 m), pergola terrace on the right (roof 3.2 m)."""
    b = House(12)
    x0, xm, x1, d = -4.3, 0.6, 4.3, 3.0
    b.block(xm - 0.3, x1, -d, d - 0.4, 0, 3.2, parapet=0.5)
    b.block(x0, xm, -d, d, 0, 6.0)
    b.box(((x0 + xm) / 2, 0, 0.2), (xm - x0 + 0.12, 2 * d + 0.12, 0.4), "turquoise", r=0.04, seg=1, drop=("-z",))
    b.box(((x1 + xm) / 2, -0.2, 0.2), (x1 - xm + 0.12, 2 * d - 0.28, 0.4), "turquoise", r=0.04, seg=1, drop=("-z",))
    mid = (x0 + xm) / 2
    b.door(FRONT(mid, d, 0), w=1.3, h=2.45)
    b.tiles(mid - 1.2, mid + 1.2, d, 2.78)
    for s in (1, -1):
        b.window(FRONT(mid + 1.25 * s, d, 4.55))
        b.window(LEFT(x0, 1.4 * s, 4.55))
        b.window(LEFT(x0, 1.4 * s, 1.75))
        b.window(BACK(mid + 1.2 * s, -d, 4.55))
    b.window(BACK(mid, -d, 1.75))
    b.window(BACK(2.5, -d, 1.75))
    b.window(RIGHT(xm, 1.2, 4.6), shutters=None)
    b.window(RIGHT(x1, 0.8, 1.75))
    b.window(RIGHT(x1, -1.4, 1.75))
    b.window(FRONT(2.55, d - 0.4, 1.7), w=1.7, h=1.4, flowers=True)
    # Striped awning
    for i in range(8):
        x = 1.35 + 0.342 * i
        b.box((x, d + 0.1, 2.72), (0.342, 1.15, 0.07), "turquoise" if i % 2 else "whitewash", r=0, rot=(-22, 0, 0))
    # Pergola over the terrace
    for x in (1.35, 3.95):
        for y in (-2.5, 2.05):
            b.box((x, y, 4.35), (0.16, 0.16, 2.3), "wood", r=0.03, seg=1, drop=("-z",))
    for x in (1.35, 3.95):
        b.box((x, -0.2, 5.5), (0.16, 5.5, 0.18), "wood", r=0.03, seg=1)
    for i in range(7):
        b.box((2.6, -2.6 + 0.8 * i, 5.65), (3.4, 0.12, 0.14), "wood", r=0.02, seg=1)
    b.lights((1.35, 2.15, 5.38), (3.95, 2.15, 5.38), 8, 0.35)
    b.lights((x0, d + 0.1, 6.42), (xm, d + 0.1, 6.42), 10)
    for x, y, r in ((3.9, 2.1, 0.42), (3.6, 2.2, 0.32), (4.05, 1.6, 0.36), (4.0, 2.25, 0.3)):
        b.ball((x, y, 5.6 - 0.35 * (r < 0.35)), r, "rosy" if r < 0.35 else "leaf", seg=8, rows=5)
    b.lantern(FRONT(mid + 1.35, d, 2.05))
    b.pot(mid - 1.3, d + 0.55)
    b.pot(0.95, d + 0.35, size=0.85)
    b.build("CoastHouseC")


def beach_hut():
    b = House(12)
    w, d, base, eave, peak = 1.25, 1.3, 0.35, 2.55, 3.35
    b.box((0, 0.35, base - 0.06), (2.9, 3.5, 0.12), "wood", r=0.02, seg=1)
    for x in (-1.2, 1.2):
        for y in (-1.1, 0.4, 1.9):
            b.box((x, y, 0.15), (0.16, 0.16, 0.3), "dark_wood", r=0)
    n = 8
    top = lambda x: eave + (peak - eave) * (1 - abs(x) / w)
    for i in range(n):
        a, c = -w + 2 * w * i / n, -w + 2 * w * (i + 1) / n
        mat = "turquoise" if i % 2 else "whitewash"
        for y in (d - 0.04, -d + 0.04):
            b.slab([(a, base), (c, base), (c, top(c)), (a, top(a))], 0.08, mat, m=at((0, y, 0), (90, 0, 0)))
        ya, yc = -d + 2 * d * i / n, -d + 2 * d * (i + 1) / n
        for s in (1, -1):
            b.box((s * (w - 0.03), (ya + yc) / 2, (base + eave) / 2), (0.08, yc - ya, eave - base), mat, r=0)
    slope = math.degrees(math.atan2(peak - eave, w))
    run = math.hypot(peak - eave, w) + 0.3
    for s in (1, -1):
        c, k = math.cos(math.radians(slope)), math.sin(math.radians(slope))
        b.box((s * c * run / 2, 0.1, peak + 0.07 - k * run / 2), (run, 2 * d + 0.65, 0.12), "terracotta", r=0.03, rot=(0, s * slope, 0))
        b.box((s * c * run / 2, d + 0.44, peak + 0.05 - k * run / 2), (run, 0.08, 0.22), "whitewash", r=0.02, seg=1, rot=(0, s * slope, 0))
        b.box((0.42 * s, d + 0.03, 1.3), (0.8, 0.06, 1.9), "terracotta", r=0.02, seg=1)
        b.box((0.42 * s, d + 0.06, 1.65), (0.44, 0.05, 0.6), "window", r=0)
        b.ball((0.1 * s, d + 0.09, 1.25), 0.045, "gold", seg=6)
        b.box((1.3 * s, 1.98, 0.75), (0.09, 0.09, 0.8), "whitewash", r=0.02, seg=1)
        b.box((1.0 * s, 2.0, 1.1), (0.7, 0.09, 0.08), "whitewash", r=0.02, seg=1)
        b.lights((0, d + 0.52, peak - 0.1), (s * c * run, d + 0.52, peak - 0.1 - k * run), 5, 0.0)
    b.lathe([(0.24, -0.05), (0.24, 0.06), (0.18, 0.08), (0, 0.08)], ("whitewash", "whitewash", "window"), seg=14, mat_of=lambda i, k: i,
            m=at((0, d + 0.02, 2.72), (-90, 0, 0)))
    b.box((0, 2.25, 0.12), (1.1, 0.4, 0.24), "wood", r=0.02, seg=1)
    # Lifebuoy
    b.ring((w + 0.05, 0.2, 1.55), 0.27, 0.085, "red", rot=(0, 90, 0), seg=16, tseg=6)
    b.build("BeachHut")


def palm():
    b = Builder(10)
    rng = random.Random(7)
    path = smooth_path([(0, 0, 0), (0.12, 0, 0.9), (0.42, 0.03, 2.2), (0.62, 0.05, 3.7), (0.55, 0.05, 5.2)], 4)
    n = len(path)
    pts, radii = [], []
    for i, p in enumerate(path):
        r = 0.27 - 0.13 * i / (n - 1) + (0.1 if i == 0 else 0)
        pts += [p, tuple(Vector(p) + Vector((0, 0, 0.05)))]
        radii += [r * 1.16, r * 0.92]
    rings_mat = lambda i, k: i % 2
    b.tube(pts, radii, ("wood", "dark_wood"), seg=9, ends="flat", mat_of=rings_mat, up=(0, 1, 0), fn=lambda v: Vector((v.x, v.y, max(v.z, 0))))
    top = Vector(path[-1]) + Vector((0, 0, 0.08))
    b.ball(tuple(top), 0.2, "leaf", seg=8)
    for k in range(4):
        a = TAU * k / 4 + 0.4
        b.ball((top.x + 0.23 * math.cos(a), top.y + 0.23 * math.sin(a), top.z - 0.18), 0.145, "hoof", seg=8)

    def frond(turn, length, rise, droop):
        d, side = Vector((math.cos(turn), math.sin(turn), 0)), Vector((-math.sin(turn), math.cos(turn), 0))
        steps = 12
        rows = []
        for i in range(steps + 1):
            t = i / steps
            spine = top + d * (length * (t - 0.16 * t ** 3)) + Vector((0, 0, rise * t - droop * t ** 2.2))
            half = 0.42 * math.sin(math.pi * min(1, 0.12 + 0.88 * t)) ** 0.65 * (1.0 if i % 2 else 0.62) + 0.02
            back = d * (-0.16 if i % 2 == 0 else 0.1)
            rows.append([tuple(spine + s * side * half + back * abs(s) + Vector((0, 0, -0.2 * abs(s) * half * 2))) for s in (-1, 0, 1)])
        b.sheet(rows, "leaf")
    for k in range(8):
        frond(TAU * k / 8 + rng.uniform(-0.15, 0.15), rng.uniform(2.3, 2.7), rng.uniform(0.9, 1.2), rng.uniform(2.1, 2.6))
    for k in range(5):
        frond(TAU * k / 5 + 0.3, 1.8, 1.7, 1.5)
    b.build("Palm", sharp=60, weighted=False)


def sailing_boat():
    """6 m dinghy. The waterline sits at about 0.35 m."""
    b = House(14)
    stations = 14

    def section(t, z_scale=1.0, inset=0.0):
        y = -2.8 + 5.8 * t
        beam = 1.05 * (1 - max(0, (t - 0.45) / 0.55) ** 2.4) * (0.82 + 0.18 * min(1, t / 0.4)) + 0.015
        gun = 0.95 + 0.42 * t ** 2.2 + 0.08 * (1 - t) ** 2
        keel = 0.0 + 0.55 * max(0, (t - 0.62) / 0.38) ** 2.2
        return y, max(beam - inset, 0.004), gun, keel
    cols = 14
    rows = []
    for i in range(stations + 1):
        y, beam, gun, keel = section(i / stations)
        row = []
        for k in range(cols + 1):
            a = math.pi * k / cols
            c, s = math.cos(a), math.sin(a)
            row.append((beam * math.copysign(abs(c) ** 0.6, c), y, gun - (gun - keel) * s ** 0.75))
        rows.append(row)
    bands = lambda i, k: 0 if 3 <= k <= cols - 4 else (1 if k in (2, cols - 3) else 2)
    b.rings(rows, ("terracotta", "whitewash", "turquoise"), cap=(True, True), mat_of=bands)
    # Deck, cockpit, gunwale
    deck = [[(-section(t)[1] * 0.97, section(t)[0], section(t)[2] - 0.07), (section(t)[1] * 0.97, section(t)[0], section(t)[2] - 0.07)] for t in [i / 14 for i in range(15)]]
    b.sheet(deck, "wood", thick=0.04)
    rail = [(section(i / 14)[1], section(i / 14)[0], section(i / 14)[2]) for i in range(15)]
    b.tube(rail + [(-x, y, z) for x, y, z in reversed(rail[:-1])], 0.055, "whitewash", closed=True, seg=6)
    b.box((0, -1.35, 1.02), (1.3, 1.9, 0.26), "whitewash", r=0.06)
    b.box((0, -1.35, 1.1), (0.95, 1.55, 0.13), "dark_wood", r=0.02, seg=1)
    b.box((0, 1.25, 1.18), (0.85, 1.0, 0.36), "whitewash", r=0.09)
    b.box((0, 0.76, 1.2), (0.5, 0.05, 0.2), "window", r=0)
    for s in (1, -1):
        b.ball((0.42 * s, 1.25, 1.2), (0.03, 0.12, 0.09), "window", seg=8)
    # Mast, boom, sails
    b.tube([(0, 0.55, 0.9), (0, 0.55, 7.3)], [0.075, 0.045], "wood", seg=8)
    b.tube([(0, 0.55, 1.85), (0, -2.55, 1.95)], 0.05, "wood", seg=8)
    b.ball((0, 0.55, 7.36), 0.09, "lamp", seg=8)

    def sail(a, corner, head, belly, mats, rows_n=10, cols_n=6):
        a, corner, head = Vector(a), Vector(corner), Vector(head)
        for band in range(rows_n // 2):
            grid = []
            for i in range(3):
                v = (band * 2 + i) / rows_n
                left, right = a.lerp(head, v), corner.lerp(head, v)
                right = right + Vector((0, -0.28 * math.sin(math.pi * v), 0)) if belly > 0.3 else right
                grid.append([left.lerp(right, u) + Vector((belly * math.sin(math.pi * min(u * 0.9 + 0.05, 1)) * (1 - v) ** 0.7, 0, 0))
                             for u in [c / cols_n for c in range(cols_n + 1)]])
            b.sheet(grid, mats[band % len(mats)], thick=0.025)
    sail((0, 0.45, 2.0), (0, -2.45, 2.08), (0, 0.48, 7.1), 0.42, ("whitewash", "turquoise"))
    sail((0, 2.85, 1.5), (0, 0.75, 1.75), (0, 0.66, 6.3), 0.28, ("terracotta",))
    b.tube([(0, 2.95, 1.42), (0, 0.58, 7.0)], 0.014, "dark_wood", seg=4, ends="flat")
    b.slab([(0, 0), (-0.75, 0.16), (0, 0.36)], 0.03, "red", m=at((0, 0.5, 6.95), (0, 0, 90)) @ at(rot=(90, 0, 0)))
    for i in range(1, 10):
        t = i / 10
        b.ball((0, 0.55 - 3.2 * t, 7.25 - 5.85 * t - 0.35 * math.sin(math.pi * t)), 0.06, "lamp", seg=6, rows=4)
    # Tiller and rudder
    b.box((0, -2.88, 0.62), (0.07, 0.3, 1.05), "wood", r=0.02, seg=1)
    b.tube([(0, -2.85, 1.15), (0, -2.0, 1.32)], 0.035, "dark_wood", seg=6)
    b.build("SailingBoat")


def lighthouse():
    """16 m tower on rocks. The Lamp node sits at the light for a beam to attach to."""
    b = House(20)
    rng = random.Random(5)
    for k in range(11):
        a = TAU * k / 11 + rng.uniform(-0.15, 0.15)
        r = rng.uniform(2.5, 3.1)
        s = rng.uniform(0.75, 1.15)
        if abs(math.atan2(math.sin(a - math.pi / 2), math.cos(a - math.pi / 2))) < 0.45:
            continue
        b.ball((r * math.cos(a), r * math.sin(a), 0.25), (s, s * 0.9, s * 0.8), "grey", rot=(0, 0, rng.uniform(0, 90)), seg=7, rows=5, power=0.8,
               fn=lambda v: Vector((v.x, v.y, max(v.z, 0))))
    b.lathe([(0, 0), (2.75, 0), (2.7, 0.5), (2.5, 0.62), (0, 0.62)], "stone", seg=20)
    b.box((0, 2.9, 0.16), (1.7, 1.0, 0.32), "stone", r=0.05, seg=1)
    b.box((0, 2.65, 0.4), (1.5, 0.7, 0.36), "stone", r=0.05, seg=1)
    bands = 7
    radius = lambda z: 1.35 + 0.75 * (1 - (z - 0.6) / 11.4) ** 1.35
    zs = [0.6 + 11.4 * i / (bands * 2) for i in range(bands * 2 + 1)]
    b.lathe([(radius(z), z) for z in zs], ("whitewash", "red"), seg=28, mat_of=lambda i, k: (i // 2) % 2, cap=(False, True))
    b.door(at((0, radius(1.6) - 0.02, 0.6)), w=1.1, h=2.2)
    for z, turn in ((5.3, 0), (8.6, 0), (4.2, 125), (7.4, 235), (10.2, 180)):
        wall = at(rot=(0, 0, turn)) @ at((0, radius(z) - 0.06, z))
        b.window(wall, w=0.55, h=0.85, shutters=None)
    # Gallery
    b.lathe([(1.35, 11.7), (1.95, 12.05), (2.0, 12.1), (2.0, 12.28), (0, 12.28)], "whitewash", seg=24, cap=(False, True))
    b.ring((0, 0, 13.15), 1.9, 0.045, "turquoise", seg=24, tseg=6)
    b.ring((0, 0, 12.75), 1.9, 0.03, "turquoise", seg=24, tseg=5)
    for k in range(12):
        a = TAU * k / 12
        b.tube([(1.9 * math.cos(a), 1.9 * math.sin(a), 12.25), (1.9 * math.cos(a), 1.9 * math.sin(a), 13.15)], 0.035, "turquoise", seg=5, ends="flat")
        b.ball((1.98 * math.cos(a), 1.98 * math.sin(a), 11.98), 0.08, "lamp", seg=6, rows=4)
    b.lathe([(1.15, 12.27), (1.15, 12.75), (1.0, 12.8)], "red", seg=20, cap=(False, True))
    for k in range(8):
        a = TAU * k / 8
        b.tube([(1.02 * math.cos(a), 1.02 * math.sin(a), 12.75), (1.02 * math.cos(a), 1.02 * math.sin(a), 14.35)], 0.045, "black", seg=5, ends="flat")
    b.lathe([(0, 14.3), (1.32, 14.3), (1.32, 14.42), (1.15, 14.75), (0.72, 15.25), (0.2, 15.52), (0, 15.55)], "red", seg=20)
    b.ball((0, 0, 15.65), 0.17, "gold", seg=10)
    b.tube([(0, 0, 15.7), (0, 0, 16.2)], [0.04, 0.02], "gold", seg=6)
    b.build("Lighthouse")
    lamp = Builder(14)
    lamp.lathe([(0, 12.85), (0.42, 12.85), (0.62, 13.2), (0.66, 13.55), (0.62, 13.9), (0.42, 14.25), (0, 14.25)], "lamp", sub=1)
    lamp.build("Lamp", origin=(0, 0, 13.55))


MODELS = {"palm": palm, "coast_house_a": coast_house_a, "coast_house_b": coast_house_b, "coast_house_c": coast_house_c,
          "beach_hut": beach_hut, "sailing_boat": sailing_boat, "lighthouse": lighthouse}
