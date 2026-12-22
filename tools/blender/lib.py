"""Shared helpers for the Santa game models (Blender 5.2).

Modelling space: X right, Y forward, Z up, metres. The glTF exporter turns Blender +Y into
Godot -Z, so a model that faces +Y here faces -Z in the game.
"""
import math
import os

import bmesh
import bpy
from mathutils import Euler, Matrix, Quaternion, Vector

OUT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../assets/models/custom"))
FPS = 30
TAU = math.tau

# name: (sRGB hex, roughness, metallic, emission strength)
PALETTE = {
    "red": ("d6241f", 0.6, 0, 0),
    "dark_red": ("8f1620", 0.7, 0, 0),
    "white": ("fbf7f0", 0.8, 0, 0),
    "snow": ("f2f8ff", 0.7, 0, 0),
    "skin": ("ffc9a3", 0.6, 0, 0),
    "rosy": ("ff7f78", 0.6, 0, 0),
    "black": ("1d1a20", 0.45, 0, 0),
    "gold": ("ffc233", 0.35, 0.35, 0),
    "green": ("1f9447", 0.65, 0, 0),
    "dark_green": ("12633a", 0.7, 0, 0),
    "ginger": ("e0702a", 0.7, 0, 0),
    "fur": ("a9683a", 0.75, 0, 0),
    "cream": ("f7e0ba", 0.75, 0, 0),
    "hoof": ("4a2c20", 0.6, 0, 0),
    "nose": ("3a2320", 0.3, 0, 0),
    "wood": ("9c5f33", 0.75, 0, 0),
    "dark_wood": ("6b3f26", 0.8, 0, 0),
    "steel": ("8d9aab", 0.4, 0.3, 0),
    "rubber": ("33363f", 0.85, 0, 0),
    "brick": ("b9492f", 0.85, 0, 0),
    "brick_light": ("d4694a", 0.85, 0, 0),
    "mortar": ("8a6a5e", 0.95, 0, 0),
    "stone": ("c9c2b8", 0.85, 0, 0),
    "soot": ("17131a", 1.0, 0, 0),
    "orange": ("ff8a1f", 0.6, 0, 0),
    "whitewash": ("fff6e6", 0.85, 0, 0),
    "terracotta": ("d9663a", 0.8, 0, 0),
    "turquoise": ("17b3b0", 0.6, 0, 0),
    "leaf": ("2fa84f", 0.65, 0, 0),
    "pine": ("1c7a4c", 0.8, 0, 0),
    "grey": ("8f8a86", 0.8, 0, 0),
    "window": ("ffb040", 0.5, 0, 1.6),
    "lamp": ("ffcb70", 0.5, 0, 3.0),
    "star": ("ffc020", 0.4, 0, 1.2),
    # Presents.COLOURS
    "p_box": ("e8413c", 0.55, 0, 0),
    "p_teddy": ("f0a531", 0.75, 0, 0),
    "p_rocket": ("3f8cff", 0.45, 0, 0),
    "p_ball": ("41b85c", 0.4, 0, 0),
}
TWO_SIDED = {"leaf"}


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.scene.render.fps = FPS


def _linear(hex_code):
    out = []
    for i in (0, 2, 4):
        c = int(hex_code[i:i + 2], 16) / 255
        out.append(c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4)
    return (*out, 1.0)


def material(name):
    found = bpy.data.materials.get(name)
    if found:
        return found
    hex_code, rough, metal, emit = PALETTE[name]
    m = bpy.data.materials.new(name)
    if not m.node_tree:
        m.use_nodes = True
    m.use_backface_culling = name not in TWO_SIDED
    bsdf = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    colour = _linear(hex_code)
    bsdf.inputs["Base Color"].default_value = colour
    bsdf.inputs["Roughness"].default_value = rough
    bsdf.inputs["Metallic"].default_value = metal
    if emit:
        bsdf.inputs["Emission Color"].default_value = colour
        bsdf.inputs["Emission Strength"].default_value = emit
    m.diffuse_color = colour
    return m


# ---------- maths ----------

def at(loc=(0, 0, 0), rot=(0, 0, 0), scale=(1, 1, 1)):
    if isinstance(scale, (int, float)):
        scale = (scale,) * 3
    return Matrix.LocRotScale(Vector(loc), Euler([math.radians(a) for a in rot]), Vector(scale))


def mirror_x(m):
    return Matrix.Diagonal((-1, 1, 1, 1)) @ m


def smooth_path(points, sub):
    """Catmull-Rom through n-dimensional points."""
    pts = [tuple(p) for p in points]
    if sub <= 1 or len(pts) < 3:
        return pts
    out = []
    for i in range(len(pts) - 1):
        a, b, c, d = pts[max(i - 1, 0)], pts[i], pts[i + 1], pts[min(i + 2, len(pts) - 1)]
        for k in range(sub):
            t = k / sub
            out.append(tuple(
                0.5 * (2 * q + (r - p) * t + (2 * p - 5 * q + 4 * r - s) * t * t + (3 * q - p - 3 * r + s) * t ** 3)
                for p, q, r, s in zip(a, b, c, d)))
    out.append(pts[-1])
    return out


def smoothstep(x):
    x = min(1.0, max(0.0, x))
    return x * x * (3 - 2 * x)


def blend(a, b, point, direction, width):
    """Weights that hand over from bone a to bone b while crossing `point` along `direction`."""
    p, d = Vector(point), Vector(direction).normalized()

    def weigh(co):
        w = smoothstep((co - p).dot(d) / width + 0.5)
        return {a: 1 - w, b: w}
    return weigh


# ---------- mesh building ----------

class Builder:
    """Collects primitive shapes into one mesh with materials and bone weights."""

    def __init__(self, seg=16):
        self.seg = seg
        self.verts, self.faces, self.mats, self.weights, self.names = [], [], [], [], []

    def add_bm(self, bm, mat, bone=None, m=None, fn=None, recalc=True):
        if m is not None:
            bm.transform(m)
        if fn:
            for v in bm.verts:
                v.co = fn(v.co.copy())
        if recalc:
            bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        bm.verts.index_update()
        base = len(self.verts)
        slot_of = lambda n: self.names.index(n) if n in self.names else (self.names.append(n) or len(self.names) - 1)
        for v in bm.verts:
            self.verts.append(v.co.copy())
            self.weights.append(bone(v.co) if callable(bone) else ({bone: 1.0} if bone else {}))
        for f in bm.faces:
            self.faces.append([base + v.index for v in f.verts])
            name = mat[f.material_index % len(mat)] if isinstance(mat, (list, tuple)) else mat
            self.mats.append(slot_of(name))
        bm.free()

    def rings(self, rings, mat, closed=False, cap=(True, True), mat_of=None, **kw):
        """Skin a list of vertex loops. A loop with one point is a pole."""
        bm = bmesh.new()
        loops = [[bm.verts.new(p) for p in ring] for ring in rings]
        pairs = list(zip(loops, loops[1:])) + ([(loops[-1], loops[0])] if closed else [])
        for i, (a, b) in enumerate(pairs):
            n = max(len(a), len(b))
            for k in range(n):
                j = (k + 1) % n
                quad = [a[k % len(a)], a[j % len(a)], b[j % len(b)], b[k % len(b)]]
                quad = list(dict.fromkeys(quad))
                if len(quad) > 2:
                    f = bm.faces.new(quad)
                    if mat_of:
                        f.material_index = mat_of(i, k)
        if not closed:
            for loop, wanted, flip in ((loops[0], cap[0], True), (loops[-1], cap[1], False)):
                if wanted and len(loop) > 2:
                    bm.faces.new(loop[::-1] if flip else loop)
        self.add_bm(bm, mat, **kw)

    def ball(self, loc, r, mat, bone=None, rot=(0, 0, 0), seg=None, rows=None, power=1.0, **kw):
        """Ellipsoid. A power below 1 squares it off."""
        seg = seg or self.seg
        rows = rows or max(5, seg * 5 // 8)
        r = (r, r, r) if isinstance(r, (int, float)) else r
        p = lambda x: math.copysign(abs(x) ** power, x)
        rings = [[(0, 0, -1)]]
        for i in range(1, rows):
            a = -math.pi / 2 + math.pi * i / rows
            rings.append([(p(math.cos(a)) * p(math.cos(TAU * k / seg)), p(math.cos(a)) * p(math.sin(TAU * k / seg)),
                           p(math.sin(a))) for k in range(seg)])
        rings.append([(0, 0, 1)])
        self.rings(rings, mat, bone=bone, m=at(loc, rot, r), **kw)

    def lathe(self, profile, mat, bone=None, m=None, seg=None, sub=1, squash=1.0, cap=(True, True), **kw):
        """Spin (radius, z) pairs around Z. squash scales Y."""
        seg = seg or self.seg
        rings = []
        for r, z in smooth_path(profile, sub):
            if r < 1e-4:
                rings.append([(0, 0, z)])
            else:
                rings.append([(r * math.cos(TAU * k / seg), r * squash * math.sin(TAU * k / seg), z) for k in range(seg)])
        self.rings(rings, mat, bone=bone, m=m, cap=cap, **kw)

    def tube(self, points, radius, mat, bone=None, seg=None, sub=1, closed=False, ends="round", flat=1.0, up=None,
             twist=0.0, **kw):
        """Sweep a circle along a path. radius is a number or one per point. twist turns each ring, in radians."""
        seg = seg or max(6, self.seg // 2)
        radii = [radius] * len(points) if isinstance(radius, (int, float)) else list(radius)
        path = [(*p, r) for p, r in zip(points, radii)]
        if closed and sub > 1:
            n = len(path)
            ext = smooth_path([path[-1]] + path + path[:2], sub)
            path = ext[sub:sub + n * sub]
        else:
            path = smooth_path(path, sub)
        pts = [Vector(p[:3]) for p in path]
        rad = [max(p[3], 0.0005) for p in path]
        n = len(pts)
        tangents = []
        for i in range(n):
            a = pts[(i - 1) % n] if closed else pts[max(i - 1, 0)]
            b = pts[(i + 1) % n] if closed else pts[min(i + 1, n - 1)]
            tangents.append((b - a).normalized())
        side = Vector(up) if up else tangents[0].orthogonal()
        frames = []
        for t in tangents:
            side = (Vector(up) if up else side)
            side = (side - t * side.dot(t)).normalized()
            frames.append((side.copy(), t.cross(side)))
        if twist:
            frames = [(u * math.cos(i * twist) + w * math.sin(i * twist), w * math.cos(i * twist) - u * math.sin(i * twist))
                      for i, (u, w) in enumerate(frames)]

        def loop(centre, r, frame):
            u, w = frame
            return [centre + u * (r * flat * math.cos(TAU * k / seg)) + w * (r * math.sin(TAU * k / seg)) for k in range(seg)]
        rings = [loop(p, r, f) for p, r, f in zip(pts, rad, frames)]
        if not closed and ends == "round":
            for end, sign in ((0, -1), (-1, 1)):
                extra = [loop(pts[end] + tangents[end] * sign * rad[end] * math.sin(a), rad[end] * math.cos(a), frames[end])
                         for a in (math.radians(35), math.radians(65))]
                extra.append([pts[end] + tangents[end] * sign * rad[end]])
                rings = (extra[::-1] + rings) if end == 0 else (rings + extra)
        self.rings(rings, mat, bone=bone, closed=closed, **kw)

    def ring(self, loc, radius, thick, mat, bone=None, rot=(0, 0, 0), seg=None, tseg=8, squash=1.0, puff=1.0, **kw):
        """Torus around local Z. puff stretches its height."""
        seg = seg or self.seg
        rings = []
        for i in range(seg):
            a = TAU * i / seg
            rings.append([((radius + thick * math.cos(TAU * k / tseg)) * math.cos(a),
                           (radius + thick * math.cos(TAU * k / tseg)) * math.sin(a) * squash,
                           thick * puff * math.sin(TAU * k / tseg)) for k in range(tseg)])
        self.rings(rings, mat, bone=bone, closed=True, m=at(loc, rot), **kw)

    def box(self, loc, size, mat, bone=None, r=0.03, rot=(0, 0, 0), seg=2, drop=(), **kw):
        """Bevelled box centred on loc. drop removes hidden faces, e.g. ("-z",)."""
        bm = bmesh.new()
        bmesh.ops.create_cube(bm, size=1)
        bm.transform(Matrix.Diagonal((*size, 1)))
        if r > 0:
            bmesh.ops.bevel(bm, geom=bm.edges[:], offset=min(r, min(size) * 0.49), segments=seg, profile=0.5, affect="EDGES")
        for d in drop:
            axis, sign = "xyz".index(d[1]), (1 if d[0] == "+" else -1)
            limit = size[axis] / 2 - 1e-4
            bmesh.ops.delete(bm, geom=[f for f in bm.faces if all(v.co[axis] * sign > limit for v in f.verts)],
                             context="FACES")
        self.add_bm(bm, mat, bone=bone, m=at(loc, rot), **kw)

    def slab(self, outline, depth, mat, bone=None, m=None, r=0.0, seg=2, **kw):
        """Extrude a local XY outline along Z, centred, with bevelled rims."""
        bm = bmesh.new()
        low = [bm.verts.new((x, y, -depth / 2)) for x, y in outline]
        high = [bm.verts.new((x, y, depth / 2)) for x, y in outline]
        n = len(outline)
        bm.faces.new(low[::-1])
        bm.faces.new(high)
        for i in range(n):
            bm.faces.new((low[i], low[(i + 1) % n], high[(i + 1) % n], high[i]))
        if r > 0:
            rim = [e for e in bm.edges if abs(e.verts[0].co.z - e.verts[1].co.z) < 1e-6]
            bmesh.ops.bevel(bm, geom=rim, offset=r, segments=seg, profile=0.5, affect="EDGES")
        self.add_bm(bm, mat, bone=bone, m=m, **kw)

    def sheet(self, grid, mat, thick=0.0, **kw):
        """Surface through a grid of points, optionally thickened."""
        bm = bmesh.new()
        vs = [[bm.verts.new(p) for p in row] for row in grid]
        for a, b in zip(vs, vs[1:]):
            for i in range(len(a) - 1):
                bm.faces.new((a[i], a[i + 1], b[i + 1], b[i]))
        if thick:
            bm.normal_update()
            bmesh.ops.solidify(bm, geom=bm.faces[:], thickness=thick)
        self.add_bm(bm, mat, recalc=bool(thick), **kw)

    def swell(self, bones, centre, factor):
        """Scale every vertex fully owned by the given bones about a point."""
        c = Vector(centre)
        for i, ws in enumerate(self.weights):
            if sum(ws.get(n, 0) for n in bones) > 0.99:
                self.verts[i] = c + (self.verts[i] - c) * factor

    def build(self, name, armature=None, sharp=42, weighted=True, origin=None):
        mesh = bpy.data.meshes.new(name)
        shift = Vector(origin) if origin else Vector()
        mesh.from_pydata([v - shift for v in self.verts], [], self.faces)
        for n in self.names:
            mesh.materials.append(material(n))
        mesh.polygons.foreach_set("material_index", self.mats)
        mesh.polygons.foreach_set("use_smooth", [True] * len(self.faces))
        mesh.update()
        mesh.set_sharp_from_angle(angle=math.radians(sharp))
        ob = bpy.data.objects.new(name, mesh)
        ob.location = shift
        bpy.context.scene.collection.objects.link(ob)
        if weighted:
            mod = ob.modifiers.new("normals", "WEIGHTED_NORMAL")
            mod.keep_sharp = True
        if armature:
            groups = {}
            for i, ws in enumerate(self.weights):
                for bone, w in ws.items():
                    if w > 0.001:
                        if bone not in groups:
                            groups[bone] = ob.vertex_groups.new(name=bone)
                        groups[bone].add([i], w, "REPLACE")
            ob.parent = armature
            ob.modifiers.new("rig", "ARMATURE").object = armature
        return ob


def empty(name, loc):
    ob = bpy.data.objects.new(name, None)
    ob.location = loc
    ob.empty_display_size = 0.2
    bpy.context.scene.collection.objects.link(ob)
    return ob


# ---------- rigs and animation ----------

def rig(name, bones):
    """bones: {name: (head, tail, parent or None)}, parents listed first."""
    arm = bpy.data.objects.new(name, bpy.data.armatures.new(name))
    bpy.context.scene.collection.objects.link(arm)
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.mode_set(mode="EDIT")
    for b, (head, tail, parent) in bones.items():
        e = arm.data.edit_bones.new(b)
        e.head, e.tail = head, tail
        if parent:
            e.parent = arm.data.edit_bones[parent]
    bpy.ops.object.mode_set(mode="OBJECT")
    for pb in arm.pose.bones:
        pb.rotation_mode = "QUATERNION"
    return arm


def quat(value):
    if isinstance(value, Quaternion):
        return value
    return Euler([math.radians(a) for a in value]).to_quaternion()


def apply_pose(arm, pose):
    """pose: {bone: {"r": euler degrees or quaternion, "t": offset, "s": scale}}.

    Rotations and offsets use armature axes relative to the parent: +rx swings a hanging limb
    forward, -ry raises a right arm outwards, +rz turns left.
    """
    for pb in arm.pose.bones:
        p = pose.get(pb.name, {})
        rest = pb.bone.matrix_local.to_quaternion()
        pb.rotation_quaternion = rest.inverted() @ quat(p.get("r", (0, 0, 0))) @ rest
        pb.location = rest.inverted() @ Vector(p.get("t", (0, 0, 0)))
        s = p.get("s", 1.0)
        pb.scale = (s, s, s) if isinstance(s, (int, float)) else s


def reach(shoulder, elbow, hand, target, pole):
    """Two-bone IK. Returns (upper, lower) rotations for apply_pose."""
    s, e, h, t = (Vector(v) for v in (shoulder, elbow, hand, target))
    a, b = (e - s).length, (h - e).length
    d = t - s
    dist = min(max(d.length, abs(a - b) + 0.005), (a + b) * 0.995)
    d.normalize()
    side = Vector(pole)
    side = (side - d * side.dot(d)).normalized()
    cos_a = (a * a + dist * dist - b * b) / (2 * a * dist)
    new_elbow = s + d * (a * cos_a) + side * (a * math.sqrt(max(0, 1 - cos_a * cos_a)))
    new_hand = s + d * dist
    q1 = (e - s).rotation_difference(new_elbow - s)
    # Smallest bend relative to the turned upper arm, so the sleeve never wrings
    q2 = (h - e).rotation_difference(q1.inverted() @ (new_hand - new_elbow))
    return q1, q2


def animate(arm, name, seconds, pose_at, loop=True, soles=None, lift=None, root="Hips"):
    """Bake pose_at(phase 0..1) into an action.

    Looping actions get Godot's "-loop" suffix: its importer turns looping on and strips the suffix.
    soles: {bone: [rest points]} keeps the lowest sole on the ground, plus lift(phase).
    """
    act = bpy.data.actions.new(name + ("-loop" if loop else ""))
    arm.animation_data_create()
    arm.animation_data.action = act
    frames = round(seconds * FPS)
    last = {}
    for f in range(frames + 1):
        phase = f / frames
        pose = pose_at(0.0 if loop and f == frames else phase)
        apply_pose(arm, pose)
        if soles:
            bpy.context.view_layer.update()
            low = min((arm.pose.bones[b].matrix @ arm.data.bones[b].matrix_local.inverted() @ Vector(p)).z
                      for b, pts in soles.items() for p in pts)
            entry = dict(pose.get(root, {}))
            t = Vector(entry.get("t", (0, 0, 0)))
            t.z += -low + (lift(phase) if lift else 0)
            entry["t"] = t
            apply_pose(arm, {**pose, root: entry})
        for pb in arm.pose.bones:
            q = pb.rotation_quaternion
            if pb.name in last and last[pb.name].dot(q) < 0:
                pb.rotation_quaternion = -q
            last[pb.name] = pb.rotation_quaternion.copy()
            for channel in ("location", "rotation_quaternion", "scale"):
                pb.keyframe_insert(channel, frame=f)
    act.use_fake_user = True
    track = arm.animation_data.nla_tracks.new()
    track.name = act.name
    track.strips.new(act.name, 0, act)
    track.mute = True
    arm.animation_data.action = None
    apply_pose(arm, {})
    return act


# ---------- export ----------

def export(name):
    dg = bpy.context.evaluated_depsgraph_get()
    tris, low, high = 0, Vector((1e9,) * 3), Vector((-1e9,) * 3)
    for ob in bpy.context.scene.objects:
        if ob.type != "MESH":
            continue
        ev = ob.evaluated_get(dg)
        tris += sum(len(p.vertices) - 2 for p in ev.data.polygons)
        for v in ev.data.vertices:
            co = ob.matrix_world @ v.co
            low = Vector(map(min, low, co))
            high = Vector(map(max, high, co))
    os.makedirs(OUT, exist_ok=True)
    bpy.ops.export_scene.gltf(
        filepath=os.path.join(OUT, name + ".glb"), export_format="GLB", export_yup=True, export_apply=True,
        export_animations=bool(bpy.data.actions), export_animation_mode="NLA_TRACKS",
        export_force_sampling=True, export_optimize_animation_size=True, export_def_bones=False,
        export_cameras=False, export_lights=False, export_texcoords=False)
    size = high - low
    print(f"MODEL {name}: {size.x:.2f}w {size.z:.2f}h {size.y:.2f}l base {low.z:.3f} tris {tris} "
          f"mats {len(bpy.data.materials)}")
