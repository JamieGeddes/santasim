"""Flying goose, facing forward. WingL and WingR are separate nodes that pivot at the shoulder."""
from lib import Builder


def goose():
    z = 0.26
    b = Builder(14)
    b.tube([(0, -0.44, z + 0.05), (0, -0.3, z + 0.01), (0, -0.05, z), (0, 0.14, z + 0.03), (0, 0.26, z + 0.09), (0, 0.38, z + 0.155), (0, 0.48, z + 0.19)],
           [0.045, 0.13, 0.185, 0.155, 0.088, 0.06, 0.058], "white", seg=14, sub=2)
    b.ball((0, 0.55, z + 0.215), (0.098, 0.115, 0.095), "white", seg=16)
    b.ball((0, -0.46, z + 0.07), (0.1, 0.13, 0.03), "grey", rot=(-14, 0, 0), seg=10)
    b.tube([(0, 0.63, z + 0.205), (0, 0.70, z + 0.192), (0, 0.765, z + 0.185)], [0.047, 0.04, 0.026], "orange", seg=10, flat=1.3, up=(1, 0, 0))
    for s in (1, -1):
        b.ball((0.068 * s, 0.605, z + 0.25), (0.024, 0.024, 0.036), "black", rot=(0, 0, -35 * s), seg=10)
        b.ball((0.072 * s, 0.626, z + 0.262), 0.009, "white", seg=6)
        b.ball((0.078 * s, 0.60, z + 0.19), (0.022, 0.026, 0.017), "rosy", seg=8)
        b.tube([(0.07 * s, -0.18, z - 0.13), (0.075 * s, -0.36, z - 0.12)], [0.02, 0.016], "orange", seg=6)
        b.ball((0.078 * s, -0.42, z - 0.115), (0.045, 0.075, 0.016), "orange", seg=8)
    b.ring((0, 0.375, z + 0.15), 0.068, 0.028, "red", rot=(-62, 0, 0), seg=14)
    b.tube([(0.02, 0.36, z + 0.225), (0.04, 0.27, z + 0.25), (0.05, 0.17, z + 0.225), (0.07, 0.06, z + 0.25)],
           [0.014, 0.017, 0.018, 0.02], "red", seg=6, sub=3, flat=2.4, up=(1, 0, 0))
    b.verts = [v.__class__((v.x, v.y - 0.12, v.z)) for v in b.verts]
    low = min(v.z for v in b.verts)
    for v in b.verts:
        v.z -= low
    b.build("Goose")
    for name, s in (("WingR", 1), ("WingL", -1)):
        w = Builder(12)
        root = (0.13 * s, -0.10, z + 0.075 - low)
        x, y, h = root
        w.ball((x + 0.2 * s, y, h + 0.02), (0.25, 0.17, 0.035), "white", rot=(0, -6 * s, 0), seg=12)
        w.ball((x + 0.44 * s, y - 0.02, h + 0.035), (0.2, 0.14, 0.028), "white", rot=(0, 0, -8 * s), seg=12)
        for i, (dx, dy, turn) in enumerate(((0.60, 0.0, -14), (0.585, -0.075, -26), (0.52, -0.135, -40))):
            w.ball((x + dx * s, y + dy, h + 0.035 - 0.006 * i), (0.14, 0.042, 0.018), "grey", rot=(0, 0, turn * s), seg=10)
        w.build(name, origin=root)


MODELS = {"goose": goose}
