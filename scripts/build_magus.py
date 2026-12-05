"""Builds the Hollow Magus enemy: robed demon caster with staff.
Original design in Blender on top of the Quaternius humanoid CC0 base.
Exports to assets/models/magus.glb with Idle, Run, Attack, Death.
"""
import bpy, math, os
from pathlib import Path
from mathutils import Vector, Matrix

ROOT = Path(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = ROOT / 'assets/models'
SOURCE = ROOT / 'assets/source'
BASE = next((ROOT / 'assets/packs/universal_base_characters').rglob('Superhero_Male_FullBody.gltf'))
ANIM_SRC = next((ROOT / 'assets/packs/universal_animation_library').rglob('UAL1_Standard.glb'))

def clear():
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.object.delete(use_global=False)
    for a in list(bpy.data.actions):
        bpy.data.actions.remove(a)

def material(name, color, metal=0.0, rough=0.7, glow=0.0):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes['Principled BSDF']
    b.inputs['Base Color'].default_value = (*color, 1)
    b.inputs['Metallic'].default_value = metal
    b.inputs['Roughness'].default_value = rough
    if glow:
        b.inputs['Emission Color'].default_value = (*color, 1)
        b.inputs['Emission Strength'].default_value = glow
    return m

def attach(o, rig, bone, mat):
    world = o.matrix_world.copy()
    o.parent = rig
    o.matrix_world = world
    o.data.materials.clear()
    o.data.materials.append(mat)
    v = o.vertex_groups.new(name=bone)
    v.add(list(range(len(o.data.vertices))), 1, 'REPLACE')
    o.modifiers.new('Skinning', 'ARMATURE').object = rig
    return o

def cylinder(name, p1, p2, r1, r2, rig, bone, mat, sides=8):
    p1, p2 = Vector(p1), Vector(p2)
    d = p2 - p1
    bpy.ops.mesh.primitive_cone_add(vertices=sides, radius1=r1, radius2=r2, depth=d.length, location=(p1 + p2) * 0.5)
    o = bpy.context.object
    o.name = name
    o.rotation_euler = d.to_track_quat('Z', 'Y').to_euler()
    return attach(o, rig, bone, mat)

def sphere(name, loc, radius, rig, bone, mat):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2, radius=radius, location=loc)
    o = bpy.context.object
    o.name = name
    return attach(o, rig, bone, mat)

def robe_cone(name, rig, bone, mat, top_z=1.1, bottom_z=0.1, r_top=0.22, r_bot=0.48):
    verts, faces = [], []
    rows, sides = 8, 14
    for r in range(rows):
        t = r / (rows - 1)
        z = top_z + (bottom_z - top_z) * t
        rad = r_top + (r_bot - r_top) * t
        for s in range(sides):
            a = s * math.tau / sides
            verts.append((rad * math.cos(a), rad * math.sin(a), z))
    for r in range(rows - 1):
        for s in range(sides):
            i = r * sides + s
            nxt = r * sides + (s + 1) % sides
            faces.append((i, nxt, nxt + sides, i + sides))
    data = bpy.data.meshes.new(name)
    data.from_pydata(verts, [], faces)
    data.update()
    o = bpy.data.objects.new(name, data)
    bpy.context.collection.objects.link(o)
    for p in data.polygons:
        p.use_smooth = True
    return attach(o, rig, bone, mat)

def main():
    clear()
    bpy.ops.import_scene.gltf(filepath=str(BASE))
    rig = next(o for o in bpy.context.scene.objects if o.type == 'ARMATURE')
    rig.name = 'magus_rig'

    # Retarget 4 clips from UAL: Idle, Run, Attack, Death
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=str(ANIM_SRC))
    clips = {'Idle': 'Spell_Simple_Idle_Loop', 'Run': 'Walk_Loop', 'Attack': 'Spell_Simple_Shoot', 'Death': 'Death01'}
    rig.animation_data_create()
    for label, src in clips.items():
        if src in bpy.data.actions:
            action = bpy.data.actions[src].copy()
            action.name = 'Magus_' + label
            track = rig.animation_data.nla_tracks.new()
            track.name = label
            strip = track.strips.new(label, 0, action)
            strip.action_slot = action.slots[0]
    for o in set(bpy.data.objects) - before:
        bpy.data.objects.remove(o, do_unlink=True)
    rig.animation_data.action = None

    # Materials
    robe_mat = material('Magus void robes', (0.05, 0.03, 0.09), 0.0, 0.85)
    cowl_mat = material('Magus hood cowl', (0.08, 0.04, 0.14), 0.0, 0.8)
    bone_mat = material('Charred staff bone', (0.35, 0.28, 0.22), 0.1, 0.6)
    glow_mat = material('Void orb fire', (0.75, 0.2, 1.0), 0.0, 0.2, glow=4.0)
    skin_mat = material('Magus ashen skin', (0.15, 0.12, 0.18), 0.0, 0.7)

    # Base mesh skinning
    for o in list(rig.children_recursive):
        if o.type == 'MESH':
            o.data.materials.clear()
            o.data.materials.append(skin_mat)

    # Robe body / skirt
    robe_cone('Magus robe skirt', rig, 'pelvis', robe_mat, top_z=1.05, bottom_z=0.08, r_top=0.22, r_bot=0.52)
    # Cowl / hood over head
    sphere('Magus hood back', (0, 0.05, 1.68), 0.22, rig, 'Head', cowl_mat)
    sphere('Magus void face shadow', (0, -0.06, 1.65), 0.13, rig, 'Head', robe_mat)
    # Two glowing void eyes inside hood
    sphere('Void eye l', (0.05, -0.16, 1.66), 0.022, rig, 'Head', glow_mat)
    sphere('Void eye r', (-0.05, -0.16, 1.66), 0.022, rig, 'Head', glow_mat)

    # Curved caster horns
    for sign in (-1, 1):
        cylinder(f'Caster horn {sign}', (sign * 0.10, 0.0, 1.76), (sign * 0.22, 0.08, 1.98), 0.045, 0.01, rig, 'Head', bone_mat)
        cylinder(f'Caster horn tip {sign}', (sign * 0.22, 0.08, 1.98), (sign * 0.18, 0.15, 2.12), 0.015, 0.003, rig, 'Head', bone_mat)

    # Caster staff held in hand_r
    staff_base = (-0.72, 0.06, 0.1)
    staff_top = (-0.72, 0.06, 2.15)
    cylinder('Staff shaft', staff_base, staff_top, 0.022, 0.025, rig, 'hand_r', bone_mat)
    cylinder('Staff prongs 1', staff_top, (-0.65, 0.06, 2.3), 0.018, 0.005, rig, 'hand_r', bone_mat)
    cylinder('Staff prongs 2', staff_top, (-0.79, 0.06, 2.3), 0.018, 0.005, rig, 'hand_r', bone_mat)
    sphere('Staff void orb', (-0.72, 0.06, 2.22), 0.075, rig, 'hand_r', glow_mat)

    # Join and export
    bpy.ops.object.select_all(action='DESELECT')
    meshes = [o for o in rig.children_recursive if o.type == 'MESH']
    for o in meshes:
        o.select_set(True)
    bpy.context.view_layer.objects.active = meshes[0]
    bpy.ops.object.join()
    joined = bpy.context.object
    joined.name = 'magus_demon_skin'
    rig.select_set(True)
    bpy.context.view_layer.objects.active = rig
    bpy.ops.export_scene.gltf(
        filepath=str(OUT / 'magus.glb'), use_selection=True, export_format='GLB',
        export_animation_mode='NLA_TRACKS', export_force_sampling=True
    )
    bpy.ops.wm.save_as_mainfile(filepath=str(SOURCE / 'demon_magus.blend'))
    tris = sum(len(p.vertices) - 2 for p in joined.data.polygons)
    print('MAGUS_BUILT triangles', tris, 'clips', [t.name for t in rig.animation_data.nla_tracks])

main()
