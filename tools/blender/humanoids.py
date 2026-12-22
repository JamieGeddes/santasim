"""Santa and the elf: one shared skeleton and animation set, two bodies."""
import math

from mathutils import Vector

from lib import TAU, Builder, animate, at, blend, reach, rig, smoothstep


def side_points(points, s):
    return [(p[0] * s, *p[1:]) for p in points]


class Joints:
    """Rest positions, given for the right side (+X)."""

    def __init__(self, hips, waist, neck, crown, hat_mid, hat_tip, shoulder, elbow, hand, hip, knee, ankle, hold, grip, beard=None):
        self.__dict__.update({k: Vector(v) for k, v in locals().items() if k not in ("self", "beard")})
        self.beard = beard and tuple(Vector(v) for v in beard)

    def skeleton(self):
        up = Vector((0, 0, 0.1))
        bones = {
            "Root": ((0, 0, 0), (0, 0.15, 0), None),
            "Hips": (self.hips, self.waist, "Root"),
            "Chest": (self.waist, self.neck, "Hips"),
            "Head": (self.neck, self.crown, "Chest"),
            "Hat1": (self.crown, self.hat_mid, "Head"),
            "Hat2": (self.hat_mid, self.hat_tip, "Hat1"),
            "Carry": (self.hold, self.hold + up, "Chest"),
        }
        if self.beard:
            bones["Beard"] = (*self.beard, "Head")
        for tag, s in (("R", 1), ("L", -1)):
            m = lambda v: Vector((v.x * s, v.y, v.z))
            hand_end = self.hand + (self.hand - self.elbow).normalized() * 0.08
            bones["Arm" + tag] = (m(self.shoulder), m(self.elbow), "Chest")
            bones["Forearm" + tag] = (m(self.elbow), m(hand_end), "Arm" + tag)
            bones["Leg" + tag] = (m(self.hip), m(self.knee), "Hips")
            bones["Shin" + tag] = (m(self.knee), m(self.ankle), "Leg" + tag)
            bones["Foot" + tag] = (m(self.ankle), m(self.ankle) + Vector((0, 0.12, 0)), "Shin" + tag)
        return bones

    def arms(self, right, left=None, pole=(1, -0.5, -0.8)):
        """Pose both arms so that the hands meet the targets (rest space, mirrored by default)."""
        left = left or (-right[0], right[1], right[2])
        pose = {}
        for tag, s, target in (("R", 1, right), ("L", -1, left)):
            m = lambda v: Vector((v[0] * s, v[1], v[2]))
            upper, lower = reach(m(self.shoulder), m(self.elbow), m(self.hand), target, m(pole))
            pose["Arm" + tag] = {"r": upper}
            pose["Forearm" + tag] = {"r": lower}
        return pose


def mix(a, b, t):
    return tuple(p + (q - p) * t for p, q in zip(a, b))


def track(phase, keys):
    """Eased value from [(phase, value), ...]; values are numbers or tuples."""
    for (t0, a), (t1, b) in zip(keys, keys[1:]):
        if phase <= t1:
            t = smoothstep((phase - t0) / (t1 - t0))
            return mix(a, b, t) if isinstance(a, tuple) else a + (b - a) * t
    return keys[-1][1]


def add_actions(arm, j, soles, h, throw=False):
    """h scales offsets by body height (1 for Santa)."""
    rest = tuple(j.hand)
    hold = tuple(j.grip)
    sin = lambda p, n=1, o=0.0: math.sin(TAU * (p * n + o))
    cos = lambda p, n=1, o=0.0: math.cos(TAU * (p * n + o))

    def floppy(back, side):
        return {"Hat1": {"r": (back, side, 0)}, "Hat2": {"r": (back * 1.5, side * 1.6, 0)}}

    def breathe(p, carry):
        dip = 0.5 - 0.5 * cos(p)
        if carry:
            arms = j.arms((hold[0], hold[1], hold[2] + 0.012 * h * sin(p, 1, -0.1)))
        else:
            arms = j.arms((rest[0] + 0.015 * dip, rest[1] + 0.02, rest[2] + 0.015 * dip))
        return {
            "Hips": {"r": (0, 1.6 * sin(p), 0), "t": (0.012 * h * sin(p), 0, 0)},
            "Chest": {"r": (3 if carry else 1.5 * sin(p), -1.6 * sin(p), 0), "s": 1 + 0.018 * dip},
            "Head": {"r": (-2 + 2.5 * sin(p, 1, 0.15), 3 * sin(p, 1, 0.1), 5 * sin(p, 1, 0.3))},
            "Beard": {"r": (2.5 * sin(p, 1, 0.3), 0, 0)},
            "LegR": {"r": (0, -1.6 * sin(p), 0)}, "LegL": {"r": (0, -1.6 * sin(p), 0)},
            **floppy(3 * sin(p, 1, 0.3), 5 * sin(p, 1, 0.35)), **arms,
        }

    def stride(p, swing, knee, lean, arm_swing, carry, bent):
        pose = {
            "Hips": {"r": (0, 4.5 * sin(p), 7 * cos(p)), "t": (0.02 * h * sin(p), 0, 0)},
            "Chest": {"r": (lean, -5 * sin(p), -12 * cos(p) if not carry else -7 * cos(p)), "s": 1 + 0.02 * sin(p, 2, 0.1)},
            "Head": {"r": (-lean * 0.7 + 2.5 * sin(p, 2, 0.3), 3 * sin(p, 1, 0.1), 5 * cos(p))},
            "Beard": {"r": (7 * sin(p, 2, 0.45), 0, 0)},
            **floppy(-9 * sin(p, 2, 0.55) - lean, 8 * sin(p, 1, 0.35)),
        }
        for tag, o in (("R", 0.0), ("L", 0.5)):
            angle = swing * cos(p, 1, o)
            fold = -knee * max(0.0, -sin(p, 1, o)) ** 1.2 - 6
            pose["Leg" + tag] = {"r": (angle + 4, 0, 0)}
            pose["Shin" + tag] = {"r": (fold, 0, 0)}
            toe = 14 * max(0.0, cos(p, 1, o)) - 16 * max(0.0, -cos(p, 1, o))
            pose["Foot" + tag] = {"r": (-(angle + 4 + fold) * 0.75 + toe, 0, 0)}
            s = 1 if tag == "R" else -1
            pose["Arm" + tag] = {"r": (-arm_swing * cos(p, 1, o), -4 * s, 0)}
            pose["Forearm" + tag] = {"r": (bent - 14 * cos(p, 1, o), 0, s * bent * 0.35)}
        if carry:
            bob = 0.022 * h * sin(p, 2, 0.4)
            pose.update(j.arms((hold[0], hold[1], hold[2] + bob)))
            pose["Carry"] = {"t": (0, 0, bob)}
        return pose

    def cheer(p):
        q = (p * 2) % 1
        air = max(0.0, math.sin(math.pi * (q - 0.25) / 0.6)) if 0.25 < q < 0.85 else 0.0
        crouch = 1 - smoothstep(abs((q + 0.15) % 1 - 0.2) / 0.2)
        wave = sin(p, 2)
        up = j.shoulder.z + 0.40 * h
        out = j.shoulder.x + 0.24 * h
        lift = 0.05 * h * wave - 0.1 * h * crouch
        pose = j.arms((out + 0.05 * h * wave, 0.06 * h, up + lift), (-out + 0.05 * h * wave, 0.06 * h, up + lift),
                      pole=(1, 0.1, -0.2))
        pose.update({
            "Hips": {"r": (0, 5 * sin(p), 0)},
            "Chest": {"r": (5 * air - 8 * crouch, 4 * sin(p), 0), "s": 1 + 0.05 * air - 0.03 * crouch},
            "Head": {"r": (10 * air - 4 * crouch, 6 * sin(p), 0)},
            "Beard": {"r": (16 * air - 6 * crouch, 0, 0)},
            **floppy(14 * air - 12 * crouch, 8 * sin(p)),
        })
        for tag, s in (("R", 1), ("L", -1)):
            pose["Leg" + tag] = {"r": (30 * crouch + 16 * air, -12 * s * air, 0)}
            pose["Shin" + tag] = {"r": (-58 * crouch - 45 * air, 0, 0)}
            pose["Foot" + tag] = {"r": (28 * crouch - 8 * air, 0, 0)}
        return pose

    def cheer_lift(p):
        q = (p * 2) % 1
        return 0.16 * h * math.sin(math.pi * (q - 0.25) / 0.6) if 0.25 < q < 0.85 else 0.0

    def toss(p):
        """Two-handed: from the carry hold, back over the head, release near phase 0.5, settle."""
        back = (0.2 * h, 0.12, j.shoulder.z + 0.42 * h)
        away = (0.17 * h, 0.44 * h, j.shoulder.z + 0.06 * h)
        low = (0.24 * h, 0.40 * h, j.shoulder.z - 0.22 * h)
        hand = track(p, [(0, hold), (0.17, (0.3 * h, 0.36 * h, j.shoulder.z + 0.26 * h)), (0.34, back), (0.52, away), (0.7, low), (1, rest)])
        bend = track(p, [(0, 3.0), (0.34, 16.0), (0.54, -26.0), (0.7, -20.0), (1, 0.0)])
        pose = j.arms(hand)
        knee = track(p, [(0, 0.0), (0.3, 1.0), (0.5, 0.2), (0.62, 0.7), (1, 0.0)])
        pose.update({
            "Chest": {"r": (bend, 0, 0)}, "Hips": {"r": (bend * 0.25, 0, 0)},
            "Head": {"r": (-bend * 0.5, 0, 0)},
            "Beard": {"r": (track(p, [(0, 0.0), (0.4, -8.0), (0.6, 24.0), (0.8, -6.0), (1, 0.0)]), 0, 0)},
            **floppy(track(p, [(0, 0.0), (0.38, 16.0), (0.6, -26.0), (0.82, 9.0), (1, 0.0)]), 0),
        })
        for tag in "RL":
            pose["Leg" + tag] = {"r": (24 * knee - bend * 0.25, 0, 0)}
            pose["Shin" + tag] = {"r": (-44 * knee, 0, 0)}
            pose["Foot" + tag] = {"r": (20 * knee, 0, 0)}
        return pose

    animate(arm, "idle", 2.4, lambda p: breathe(p, False), soles=soles)
    animate(arm, "walk", 0.8, lambda p: stride(p, 30, 50, -4, 30, False, 22), soles=soles)
    animate(arm, "run", 0.54, lambda p: stride(p, 46, 88, -15, 48, False, 72), soles=soles,
            lift=lambda p: 0.07 * h * (0.5 - 0.5 * cos(p, 2)))
    animate(arm, "carry_idle", 2.4, lambda p: breathe(p, True), soles=soles)
    animate(arm, "carry_walk", 0.8, lambda p: stride(p, 27, 48, 5, 0, True, 0), soles=soles)
    animate(arm, "cheer", 1.2, cheer, soles=soles, lift=cheer_lift)
    if throw:
        animate(arm, "throw", 0.8, toss, loop=False, soles=soles)


def flat_sole(v):
    v.z = max(v.z, 0.0)
    return v


# ---------- Santa ----------

def santa():
    j = Joints(hips=(0, 0, 0.50), waist=(0, 0, 0.74), neck=(0, 0, 1.06), crown=(0, 0, 1.38), hat_mid=(0.03, -0.03, 1.58),
               hat_tip=(0.23, -0.10, 1.56), shoulder=(0.235, 0, 0.98), elbow=(0.375, -0.01, 0.80), hand=(0.445, 0.05, 0.585),
               hip=(0.125, 0, 0.50), knee=(0.13, 0, 0.29), ankle=(0.135, 0, 0.10), hold=(0, 0.68, 0.70), grip=(0.27, 0.42, 0.75),
               beard=((0, 0.15, 1.14), (0, 0.2, 0.9)))
    arm = rig("SantaRig", j.skeleton())
    b = Builder(20)
    torso = blend("Hips", "Chest", (0, 0, 0.72), (0, 0, 1), 0.3)

    def belly(v):
        push = math.exp(-((v.z - 0.68) / 0.2) ** 2)
        if v.y > 0:
            v.y *= 1 + 0.2 * push
        return v

    def coat_r(z):
        pts = [(0.42, 0.315), (0.5, 0.335), (0.62, 0.355), (0.74, 0.35), (0.86, 0.3), (0.98, 0.235), (1.07, 0.14)]
        for (z0, r0), (z1, r1) in zip(pts, pts[1:]):
            if z <= z1:
                return r0 + (r1 - r0) * (z - z0) / (z1 - z0)
        return pts[-1][1]

    # Coat, fur trims, belt
    b.lathe([(0.2, 0.43), (0.315, 0.42), (0.335, 0.5), (0.355, 0.62), (0.35, 0.74), (0.3, 0.86), (0.235, 0.98), (0.13, 1.07)],
            "red", torso, seg=28, sub=2, fn=belly)
    b.ring((0, 0, 0.435), 0.315, 0.048, "white", "Hips", seg=28, puff=1.15, fn=belly)
    front = [(0, (coat_r(z)) * (1 + 0.2 * math.exp(-((z - 0.68) / 0.2) ** 2)) + 0.004, z) for z in (0.45, 0.54, 0.63, 0.72, 0.81, 0.9, 0.98)]
    b.tube(front, 0.02, "white", torso, seg=8, flat=2.4, up=(1, 0, 0))
    b.lathe([(0.35, 0.575), (0.372, 0.585), (0.374, 0.655), (0.352, 0.668)], "black", torso, seg=28, cap=(False, False), fn=belly)
    b.box((0, 0.45, 0.62), (0.17, 0.035, 0.135), "gold", torso, r=0.016)
    b.box((0, 0.462, 0.62), (0.095, 0.03, 0.066), "black", torso, r=0.01, seg=1)
    b.ring((0, 0.005, 1.045), 0.155, 0.062, "white", "Chest", seg=18)

    for tag, s in (("R", 1), ("L", -1)):
        knee = blend("Shin" + tag, "Leg" + tag, (0, 0, 0.29), (0, 0, 1), 0.12)
        ankle = blend("Foot" + tag, "Shin" + tag, (0, 0, 0.13), (0, 0, 1), 0.08)
        b.tube(side_points([(0.12, 0, 0.52), (0.13, 0, 0.38), (0.133, 0, 0.26)], s), [0.14, 0.125, 0.105], "red", knee, seg=12, sub=2)
        b.lathe([(0, 0.07), (0.088, 0.07), (0.09, 0.16), (0.1, 0.27)], "black", ankle, m=at((0.135 * s, 0, 0)), seg=14)
        b.ball((0.14 * s, 0.055, 0.075), (0.1, 0.17, 0.1), "black", "Foot" + tag, rot=(0, 0, -7 * s), seg=16, power=0.9, fn=flat_sole)
        b.ring((0.135 * s, 0, 0.275), 0.092, 0.04, "white", "Shin" + tag, seg=14)
        # Arm
        sh, el, ha = (Vector((v.x * s, v.y, v.z)) for v in (j.shoulder, j.elbow, j.hand))
        d = (ha - el).normalized()
        cuff = el + (ha - el) * 0.66
        elbow = blend("Arm" + tag, "Forearm" + tag, el, ha - sh, 0.12)
        b.tube([sh + Vector((-0.06 * s, 0, 0.02)), sh, (sh + el) / 2, el, cuff], [0.088, 0.1, 0.1, 0.092, 0.082], "red", elbow, seg=12, sub=2)
        rot = d.to_track_quat("Z", "Y").to_euler()
        rot = tuple(math.degrees(a) for a in rot)
        b.ring(cuff, 0.076, 0.036, "white", "Forearm" + tag, rot=rot, seg=14)
        b.ball(ha + d * 0.02, (0.068, 0.076, 0.088), "dark_green", "Forearm" + tag, rot=rot, seg=14)
        b.ball(ha + Vector((-0.045 * s, 0.05, 0.02)), (0.026, 0.03, 0.045), "dark_green", "Forearm" + tag, rot=(20, 0, 0), seg=10)

    # Head
    H = "Head"
    b.ball((0, 0.015, 1.24), (0.19, 0.18, 0.19), "skin", H, seg=22)
    b.ball((0, 0.205, 1.235), (0.046, 0.042, 0.042), "rosy", H, seg=12)
    b.ball((0, -0.06, 1.235), (0.2, 0.16, 0.18), "white", H, seg=16)
    for s in (1, -1):
        b.ball((0.115 * s, 0.155, 1.21), (0.05, 0.028, 0.042), "rosy", H, rot=(0, 0, -32 * s), seg=12)
        b.ball((0.068 * s, 0.183, 1.29), (0.021, 0.016, 0.034), "black", H, rot=(0, 0, -14 * s), seg=10)
        b.ball((0.062 * s, 0.198, 1.302), 0.0075, "white", H, seg=6)
        b.ball((0.076 * s, 0.182, 1.347), (0.046, 0.024, 0.018), "white", H, rot=(0, 14 * s, -20 * s), seg=10)
        b.tube([(0.005 * s, 0.215, 1.195), (0.06 * s, 0.235, 1.178), (0.125 * s, 0.205, 1.168), (0.168 * s, 0.165, 1.2)],
               [0.03, 0.044, 0.034, 0.012], "white", H, seg=10, sub=2)
    b.ball((0, 0.205, 1.135), (0.034, 0.026, 0.022), "dark_red", H, seg=10)

    # Beard: overlapping curls that swing together
    curl = blend("Beard", "Head", (0, 0, 1.10), (0, 0, 1), 0.16)
    b.ball((0, 0.17, 1.02), (0.185, 0.13, 0.15), "white", curl, seg=18)
    b.ball((0, 0.275, 0.855), (0.095, 0.08, 0.11), "white", curl, seg=14)
    for s in (1, -1):
        for loc, r in (((0.18, 0.05, 1.20), (0.048, 0.075, 0.09)), ((0.172, 0.115, 1.10), (0.075, 0.085, 0.085)),
                       ((0.14, 0.195, 1.0), (0.09, 0.09, 0.09)), ((0.08, 0.255, 0.92), (0.085, 0.085, 0.09))):
            b.ball((loc[0] * s, *loc[1:]), r, "white", curl, seg=12)

    # Hat
    droop = lambda v: {"Head": 1.0} if v.z < 1.40 and v.x < 0.17 else blend("Hat1", "Hat2", j.hat_mid, (1, -0.2, 0.25), 0.1)(v)
    b.ring((0, -0.005, 1.385), 0.168, 0.05, "white", H, rot=(-5, 0, 0), seg=22, puff=1.1)
    b.tube([(0, 0, 1.37), (0, -0.005, 1.46), (0.02, -0.02, 1.58), (0.075, -0.045, 1.665), (0.16, -0.075, 1.655), (0.225, -0.095, 1.57)],
           [0.172, 0.15, 0.112, 0.085, 0.062, 0.042], "red", droop, seg=16, sub=2, ends="flat")
    b.ball((0.242, -0.1, 1.52), 0.064, "white", "Hat2", seg=12)
    b.build("Santa", arm)
    soles = {"Foot" + t: [(s * 0.14, 0.2, 0.0), (s * 0.14, -0.09, 0.0)] for t, s in (("R", 1), ("L", -1))}
    add_actions(arm, j, soles, 1.0, throw=True)


# ---------- Elf ----------

def elf():
    j = Joints(hips=(0, 0, 0.33), waist=(0, 0, 0.44), neck=(0, 0, 0.60), crown=(0, 0, 0.84), hat_mid=(0, -0.05, 0.99),
               hat_tip=(-0.02, -0.17, 1.03), shoulder=(0.095, 0, 0.565), elbow=(0.18, -0.01, 0.46), hand=(0.225, 0.03, 0.335),
               hip=(0.055, 0, 0.33), knee=(0.06, 0, 0.19), ankle=(0.062, 0, 0.06), hold=(0, 0.42, 0.37), grip=(0.17, 0.20, 0.39))
    arm = rig("ElfRig", j.skeleton())
    b = Builder(18)
    torso = blend("Hips", "Chest", (0, 0, 0.44), (0, 0, 1), 0.14)
    b.lathe([(0.08, 0.30), (0.165, 0.275), (0.15, 0.33), (0.122, 0.41), (0.118, 0.48), (0.108, 0.55), (0.06, 0.605)],
            "green", torso, seg=20, sub=2, squash=0.9)
    b.ring((0, 0, 0.285), 0.158, 0.02, "white", "Hips", seg=20, squash=0.9)
    b.lathe([(0.121, 0.385), (0.134, 0.392), (0.133, 0.43), (0.12, 0.437)], "black", torso, seg=20, squash=0.9, cap=(False, False))
    b.box((0, 0.122, 0.411), (0.062, 0.02, 0.055), "gold", torso, r=0.007, seg=1)
    b.ball((0, 0.112, 0.50), 0.014, "gold", "Chest", seg=8)
    # Zigzag collar
    n = 16
    lower = [((0.155 if k % 2 else 0.1) * math.cos(TAU * k / n), (0.15 if k % 2 else 0.1) * math.sin(TAU * k / n), 0.528 if k % 2 else 0.572)
             for k in range(n)]
    upper = [(0.06 * math.cos(TAU * k / n), 0.06 * math.sin(TAU * k / n), 0.618) for k in range(n)]
    b.rings([[(0, 0, 0.55)], lower, upper], "red", bone="Chest")

    for tag, s in (("R", 1), ("L", -1)):
        knee = blend("Shin" + tag, "Leg" + tag, (0, 0, 0.19), (0, 0, 1), 0.08)
        stripes = [(0.044, 0.05 + 0.033 * i) for i in range(9)]
        b.lathe(stripes, ("red", "white"), knee, m=at((0.06 * s, 0, 0)), seg=12, mat_of=lambda i, k: i % 2)
        foot = "Foot" + tag
        b.ball((0.066 * s, 0.03, 0.04), (0.052, 0.085, 0.05), "dark_green", foot, rot=(0, 0, -7 * s), seg=14, fn=flat_sole)
        b.tube(side_points([(0.07, 0.07, 0.035), (0.078, 0.125, 0.045), (0.083, 0.155, 0.085), (0.082, 0.135, 0.115)], s),
               [0.038, 0.027, 0.018, 0.012], "dark_green", foot, seg=8, sub=2)
        b.ball((0.081 * s, 0.128, 0.125), 0.021, "gold", foot, seg=8)
        b.ring((0.062 * s, 0, 0.078), 0.044, 0.016, "white", foot, seg=12, tseg=6)
        sh, el, ha = (Vector((v.x * s, v.y, v.z)) for v in (j.shoulder, j.elbow, j.hand))
        d = (ha - el).normalized()
        cuff = el + (ha - el) * 0.72
        elbow = blend("Arm" + tag, "Forearm" + tag, el, ha - sh, 0.07)
        b.tube([sh + Vector((-0.03 * s, 0, 0)), sh, (sh + el) / 2, el, cuff], [0.04, 0.045, 0.043, 0.04, 0.038], "green", elbow, seg=10, sub=2)
        rot = tuple(math.degrees(a) for a in d.to_track_quat("Z", "Y").to_euler())
        b.ring(cuff, 0.034, 0.016, "white", "Forearm" + tag, rot=rot, seg=12, tseg=6)
        b.ball(ha + d * 0.005, (0.036, 0.04, 0.044), "red", "Forearm" + tag, rot=rot, seg=12)
        b.ball(ha + Vector((-0.026 * s, 0.027, 0.012)), (0.014, 0.017, 0.025), "red", "Forearm" + tag, seg=8)

    H = "Head"
    b.ball((0, 0.01, 0.735), (0.152, 0.138, 0.135), "skin", H, seg=22)
    b.ball((0, 0.152, 0.725), (0.023, 0.022, 0.02), "rosy", H, seg=10)
    b.tube([(-0.045, 0.133, 0.683), (-0.02, 0.142, 0.669), (0.02, 0.142, 0.669), (0.045, 0.133, 0.683)], 0.0065, "dark_red", H, seg=6, sub=2)
    b.ball((0, -0.035, 0.765), (0.158, 0.125, 0.12), "ginger", H, seg=16)
    for s in (1, -1):
        b.ball((0.092 * s, 0.113, 0.70), (0.032, 0.016, 0.025), "rosy", H, rot=(0, 0, -36 * s), seg=10)
        b.ball((0.056 * s, 0.133, 0.768), (0.02, 0.013, 0.032), "black", H, rot=(0, 0, -20 * s), seg=10)
        b.ball((0.051 * s, 0.1445, 0.781), 0.0075, "white", H, seg=6)
        b.ball((0.06 * s, 0.128, 0.818), (0.03, 0.013, 0.009), "ginger", H, rot=(0, 10 * s, -22 * s), seg=8)
        # Ear, long and pointed
        b.tube(side_points([(0.125, 0.0, 0.725), (0.175, -0.01, 0.755), (0.215, -0.02, 0.795), (0.245, -0.028, 0.835)], s),
               [0.022, 0.034, 0.022, 0.004], "skin", H, seg=8, sub=2)
        # Fringe and sideburns
        b.ball((0.075 * s, 0.09, 0.832), (0.075, 0.055, 0.032), "ginger", H, rot=(0, 24 * s, -25 * s), seg=10)
        b.ball((0.142 * s, 0.03, 0.77), (0.02, 0.035, 0.055), "ginger", H, seg=8)

    hat = lambda v: {"Head": 1.0} if v.z < 0.875 else blend("Hat1", "Hat2", j.hat_mid, (0, -1, 0.3), 0.07)(v)
    b.ring((0, -0.01, 0.862), 0.128, 0.028, "red", H, rot=(7, 0, 0), seg=20, puff=1.2)
    b.tube([(0, -0.01, 0.85), (0, -0.02, 0.91), (0, -0.045, 0.975), (-0.005, -0.095, 1.03), (-0.015, -0.155, 1.04), (-0.02, -0.2, 1.0)],
           [0.13, 0.108, 0.078, 0.054, 0.036, 0.022], "green", hat, seg=14, sub=2, ends="flat")
    b.ball((-0.022, -0.212, 0.975), 0.034, "gold", "Hat2", seg=10)
    b.build("Elf", arm)
    soles = {"Foot" + t: [(s * 0.066, 0.11, 0.0), (s * 0.066, -0.05, 0.0)] for t, s in (("R", 1), ("L", -1))}
    add_actions(arm, j, soles, 0.62)


MODELS = {"santa": santa, "elf": elf}
