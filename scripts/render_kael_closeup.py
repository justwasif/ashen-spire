"""Studio-lit front close-up of Kael's face and chest from assets/source/kael_anime.blend.

Run: blender -b -P scripts/render_kael_closeup.py
"""
import bpy, math, os
from pathlib import Path
from mathutils import Vector

ROOT = Path(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
bpy.ops.wm.open_mainfile(filepath=str(ROOT / "assets/source/kael_anime.blend"))
scene = bpy.context.scene
rig = next(o for o in bpy.data.objects if o.type == 'ARMATURE')
if rig.animation_data:
    rig.animation_data.action = None
    for t in rig.animation_data.nla_tracks:
        t.mute = True
for p in rig.pose.bones:
    p.matrix_basis.identity()
for name, sign in (('upperarm_l', 1), ('upperarm_r', -1)):
    pb = rig.pose.bones[name]
    pb.rotation_mode = 'XYZ'
    pb.rotation_euler = (0, 0, -sign * math.radians(62))
bpy.context.view_layer.update()

world = bpy.data.worlds.new("studio") if not scene.world else scene.world
scene.world = world
world.use_nodes = True
bg = world.node_tree.nodes["Background"]
bg.inputs["Color"].default_value = (0.05, 0.055, 0.075, 1)
bg.inputs["Strength"].default_value = 0.6


def light(name, kind, loc, target, energy, color, size=1.0):
    d = bpy.data.lights.new(name, kind)
    d.energy = energy
    d.color = color
    if kind == 'AREA':
        d.size = size
    o = bpy.data.objects.new(name, d)
    scene.collection.objects.link(o)
    o.location = loc
    o.rotation_euler = (Vector(target) - Vector(loc)).to_track_quat('-Z', 'Y').to_euler()


light("key", 'AREA', (-1.2, -1.6, 1.95), (0, 0, 1.55), 260, (1, .95, .9), 1.4)
light("fill", 'AREA', (1.5, -1.3, 1.5), (0, 0, 1.5), 90, (.75, .82, 1), 1.8)
light("rim", 'AREA', (0.9, 1.3, 1.9), (0, 0, 1.6), 220, (.7, .6, 1), 1.0)

cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
scene.collection.objects.link(cam)
cam.data.lens = 70
cam.location = (0, -2.1, 1.6)
cam.rotation_euler = (Vector((0, 0, 1.6)) - cam.location).to_track_quat('-Z', 'Y').to_euler()
scene.camera = cam

scene.render.resolution_x = 1100
scene.render.resolution_y = 1100
scene.render.film_transparent = False
scene.render.engine = 'CYCLES'
scene.cycles.samples = 24
scene.cycles.device = 'CPU'
scene.cycles.use_denoising = False
out = ROOT / "mel-images/kael-closeup-blender.png"
scene.render.filepath = str(out)
bpy.ops.render.render(write_still=True)
print("CLOSEUP", out)
