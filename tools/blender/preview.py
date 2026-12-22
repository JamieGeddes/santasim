"""Contact sheets of the exported GLBs, for checking by eye.

blender --background --factory-startup --python tools/blender/preview.py -- OUT.png SPEC [SPEC ...]
SPEC is model[:action[:phase]][@view], view being front, side, back, quarter, top or game.
"""
import math
import os
import sys

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402

import lib  # noqa: E402

VIEWS = {"front": (180, 8), "side": (90, 5), "back": (0, 12), "quarter": (148, 20), "top": (150, 65), "game": (25, 38)}
args = sys.argv[sys.argv.index("--") + 1:]
out, specs = args[0], args[1:]
CELL = 440
lib.reset()
scene = bpy.context.scene
scene.render.engine = "BLENDER_EEVEE"
scene.eevee.taa_render_samples = 16
scene.render.resolution_x = scene.render.resolution_y = CELL
scene.view_settings.view_transform = "Standard"
world = bpy.data.worlds.new("w")
scene.world = world
world.use_nodes = True
world.node_tree.nodes["Background"].inputs[0].default_value = (0.32, 0.42, 0.62, 1)
world.node_tree.nodes["Background"].inputs[1].default_value = 0.8
cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
cam.data.lens = 70
scene.collection.objects.link(cam)
scene.camera = cam
sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
sun.data.energy = 2.6
sun.data.angle = 0.2
scene.collection.objects.link(sun)
bpy.ops.mesh.primitive_plane_add(size=400)
ground = bpy.context.object
gm = bpy.data.materials.new("ground")
gm.use_nodes = True
gm.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.25, 0.32, 0.45, 1)
ground.data.materials.append(gm)
keep = set(bpy.data.objects)
tiles = []
for spec in specs:
    body, _, view = spec.partition("@")
    model, action, phase = (body.split(":") + ["", "0"])[:3] if ":" in body else (body, "", "0")
    for ob in list(bpy.data.objects):
        if ob not in keep:
            bpy.data.objects.remove(ob)
    for act in list(bpy.data.actions):
        bpy.data.actions.remove(act)
    bpy.ops.import_scene.gltf(filepath=os.path.join(lib.OUT, model + ".glb"))
    new = [o for o in bpy.data.objects if o not in keep]
    for o in new:
        if o.name.startswith("Icosphere"):
            o.hide_render = True
    new = [o for o in new if not o.name.startswith("Icosphere")]
    arm = next((o for o in new if o.type == "ARMATURE"), None)
    if arm:
        for t in arm.animation_data.nla_tracks if arm.animation_data else []:
            t.mute = True
        if arm.animation_data:
            arm.animation_data.action = None
        for pb in arm.pose.bones:
            pb.matrix_basis = Matrix()
        if action:
            act = next(a for a in bpy.data.actions if a.name.split("-")[0].split("_Arm")[0] == action
                       or a.name.startswith(action + "-"))
            arm.animation_data.action = act
            arm.animation_data.action_slot = act.slots[0]
            a, b = act.frame_range
            scene.frame_set(int(round(a + (b - a) * float(phase))))
    bpy.context.view_layer.update()
    dg = bpy.context.evaluated_depsgraph_get()
    pts = []
    for o in new:
        if o.type == "MESH":
            ev = o.evaluated_get(dg)
            pts += [ev.matrix_world @ v.co for v in ev.data.vertices]
    lo = Vector([min(p[i] for p in pts) for i in range(3)])
    hi = Vector([max(p[i] for p in pts) for i in range(3)])
    centre, radius = (lo + hi) / 2, (hi - lo).length / 2
    az, el = (math.radians(a) for a in VIEWS[view or "quarter"])
    # Azimuth 180 looks at the model's face, which points along +Y.
    d = Vector((math.sin(az) * math.cos(el), -math.cos(az) * math.cos(el), math.sin(el)))
    cam.location = centre + d * radius * 4.1
    cam.rotation_euler = (-d).to_track_quat("-Z", "Y").to_euler()
    sun.rotation_euler = (d + Vector((0.5 * -d.y, 0.5 * d.x, 0.9))).to_track_quat("Z", "Y").to_euler()
    path = f"{out}.{len(tiles)}.png"
    scene.render.filepath = path
    bpy.ops.render.render(write_still=True)
    img = bpy.data.images.load(path)
    tiles.append(list(img.pixels))
    os.remove(path)
import numpy as np  # noqa: E402

cols = min(4, len(tiles))
rows = math.ceil(len(tiles) / cols)
sheet = np.zeros((rows * CELL, cols * CELL, 4), dtype=np.float32)
for i, px in enumerate(tiles):
    r, c = rows - 1 - i // cols, i % cols
    sheet[r * CELL:(r + 1) * CELL, c * CELL:(c + 1) * CELL] = np.array(px, dtype=np.float32).reshape(CELL, CELL, 4)
img = bpy.data.images.new("sheet", cols * CELL, rows * CELL)
img.pixels.foreach_set(sheet.ravel())
img.filepath_raw = out
img.file_format = "PNG"
img.save()
