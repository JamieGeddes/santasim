"""Four presents, about 0.55 m, told apart by silhouette as well as colour."""
from lib import Builder, at


def bow(b, z, size, mat):
    for side in (1, -1):
        loop = [(0, 0, 0), (0.45, 0.05, 0.42), (0.95, 0.02, 0.45), (1.0, 0, 0.12), (0.5, -0.02, 0.0), (0, 0, 0)]
        b.tube([(x * side * size, y * size, z + h * size) for x, y, h in loop], 0.075 * size, mat, sub=3, seg=6,
               flat=3.2, up=(0, 1, 0))
    b.ball((0, 0, z + 0.14 * size), 0.2 * size, mat, seg=10)


def box():
    b = Builder()
    b.box((0, 0, 0.19), (0.5, 0.5, 0.38), "p_box", r=0.035)
    b.box((0, 0, 0.40), (0.55, 0.55, 0.11), "p_box", r=0.03)
    for size in ((0.13, 0.515), (0.515, 0.13)):
        b.box((0, 0, 0.19), (*size, 0.37), "white", r=0.012, seg=1)
    for size in ((0.13, 0.57), (0.57, 0.13)):
        b.box((0, 0, 0.40), (*size, 0.13), "white", r=0.02, seg=1)
    bow(b, 0.455, 0.21, "gold")
    b.build("PresentBox")


def teddy():
    b = Builder(18)
    b.ball((0, 0, 0.17), (0.165, 0.145, 0.17), "p_teddy")
    b.ball((0, 0.07, 0.17), (0.115, 0.095, 0.12), "cream", seg=14)
    b.ball((0, 0.01, 0.41), (0.165, 0.145, 0.145), "p_teddy")
    b.ball((0, 0.125, 0.375), (0.075, 0.055, 0.056), "cream", seg=12)
    b.ball((0, 0.178, 0.395), (0.03, 0.02, 0.02), "black", seg=8)
    for s in (1, -1):
        b.ball((s * 0.125, 0, 0.525), (0.06, 0.04, 0.06), "p_teddy", seg=12)
        b.ball((s * 0.125, 0.026, 0.525), (0.036, 0.026, 0.036), "cream", seg=10)
        b.ball((s * 0.065, 0.138, 0.44), (0.019, 0.013, 0.024), "black", seg=8)
        b.tube([(s * 0.12, 0.02, 0.27), (s * 0.2, 0.09, 0.2), (s * 0.2, 0.15, 0.17)], [0.05, 0.056, 0.055], "p_teddy", seg=10, sub=2)
        b.tube([(s * 0.09, 0.05, 0.075), (s * 0.14, 0.2, 0.075)], [0.07, 0.074], "p_teddy", seg=10)
        b.ball((s * 0.146, 0.26, 0.075), (0.048, 0.022, 0.048), "cream", seg=10)
        b.ball((s * 0.065, 0.135, 0.275), (0.06, 0.028, 0.042), "red", rot=(0, s * -12, 0), seg=10)
    b.ball((0, 0.148, 0.275), 0.028, "red", seg=8)
    b.build("PresentTeddy")


def rocket():
    b = Builder(20)
    b.lathe([(0, 0.07), (0.075, 0.07), (0.115, 0.13), (0.135, 0.25), (0.12, 0.38), (0.09, 0.45)], "p_rocket", sub=2)
    b.lathe([(0.096, 0.435), (0.082, 0.47), (0.05, 0.54), (0.018, 0.585), (0, 0.6)], "red", sub=2)
    b.ring((0, 0, 0.44), 0.09, 0.014, "white", tseg=6)
    b.ring((0, 0, 0.115), 0.108, 0.016, "white", tseg=6)
    b.lathe([(0, 0.0), (0.075, 0.0), (0.05, 0.075), (0, 0.075)], "gold", seg=14)
    for y in (1, -1):
        b.ring((0, y * 0.128, 0.3), 0.048, 0.016, "white", rot=(90, 0, 0), seg=16, tseg=6)
        b.ball((0, y * 0.125, 0.3), (0.046, 0.02, 0.046), "window", seg=12)
    fin = [(0.09, 0.22), (0.17, 0.17), (0.235, 0.06), (0.235, 0.0), (0.2, 0.0), (0.15, 0.07), (0.09, 0.1)]
    for k in range(4):
        b.slab(fin, 0.045, "red", m=at(rot=(0, 0, 45 + 90 * k)) @ at(rot=(90, 0, 0)), r=0.014)
    b.build("PresentRocket")


def ball():
    b = Builder()
    tilt = (18, 14, 0)
    b.ball((0, 0, 0.28), 0.28, ("p_ball", "white"), seg=36, rows=16, rot=tilt, mat_of=lambda i, k: int(k % 12 >= 8))
    m = at((0, 0, 0.28), tilt)
    for s in (1, -1):
        b.ball((0, 0, s * 0.268), (0.07, 0.07, 0.022), "gold", seg=12, fn=lambda v: m @ v)
    b.build("PresentBall")


MODELS = {"present_box": box, "present_teddy": teddy, "present_rocket": rocket, "present_ball": ball}
