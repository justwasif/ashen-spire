import bpy, math
from pathlib import Path
from mathutils import Vector
ROOT = Path('/home/juswasif/mel-projects/mel_desktop_build/ashen-spire')

def clear():
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.object.delete(use_global=False)
    for action in list(bpy.data.actions):
        bpy.data.actions.remove(action)

def mat(name, color, emission=0):
    material = bpy.data.materials.new(name)
    material.diffuse_color = (*color, 1)
    material.use_nodes = True
    shader = material.node_tree.nodes.get('Principled BSDF')
    shader.inputs['Base Color'].default_value = (*color, 1)
    shader.inputs['Metallic'].default_value = 0.65
    shader.inputs['Roughness'].default_value = 0.45
    if emission:
        shader.inputs['Emission Color'].default_value = (*color, 1)
        shader.inputs['Emission Strength'].default_value = emission
    return material

def cube(name, location, scale, material):
    bpy.ops.mesh.primitive_cube_add(size=1, location=location)
    obj = bpy.context.object
    obj.name = name
    obj.scale = scale
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    obj.data.materials.append(material)
    bevel = obj.modifiers.new('Chipped edges', 'BEVEL')
    bevel.width = 0.04
    bevel.segments = 1
    bpy.ops.object.modifier_apply(modifier=bevel.name)
    return obj

def skin(obj, rig, bone):
    world = obj.matrix_world.copy()
    obj.parent = rig
    obj.matrix_world = world
    group = obj.vertex_groups.new(name=bone)
    group.add(list(range(len(obj.data.vertices))), 1, 'REPLACE')
    modifier = obj.modifiers.new('Deform with rig', 'ARMATURE')
    modifier.object = rig

def export(name):
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.export_scene.gltf(filepath=str(ROOT/'assets/models'/f'{name}.glb'), export_format='GLB', export_animation_mode='NLA_TRACKS', export_force_sampling=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(ROOT/'assets/source'/f'{name}.blend'))
    print('BUILT', name)

clear()
stone = mat('Spire basalt', (0.045, 0.037, 0.07))
metal = mat('Ancient silver', (0.23, 0.18, 0.31))
magic = mat('Violet fissures', (0.45, 0.06, 0.85), 5)
for side, name in [(-1, 'DoorLeft'), (1, 'DoorRight')]:
    leaf = cube(name, (side * 1.55, 0, 3.5), (3.05, 0.65, 7), stone)
    for z in [0.5, 2.5, 4.5, 6.5]:
        piece = cube('Runic crossband', (side * 1.55, -0.38, z), (2.7, 0.12, 0.12), metal)
        piece.parent = leaf
        piece.matrix_parent_inverse = leaf.matrix_world.inverted()
    for z in [1.2, 2.7, 4.2, 5.7]:
        piece = cube('Violet fracture', (side * (0.4 + z * 0.12), -0.405, z), (0.055, 0.06, 1.7), magic)
        piece.rotation_euler.y = side * 0.45
        piece.parent = leaf
        piece.matrix_parent_inverse = leaf.matrix_world.inverted()
export('spire_door')

for name, color in [('warden', (0.55, 0.19, 0.035)), ('vharok', (0.8, 0.075, 0.015))]:
    clear()
    bpy.ops.import_scene.gltf(filepath=str(ROOT/'assets/models/ser_vael.glb'))
    rig = next(o for o in bpy.context.scene.objects if o.type == 'ARMATURE')
    for action in bpy.data.actions:
        if action.name in ['Idle', 'Run']:
            action.use_fake_user = True
    ember = mat(name+' ember', color, 3)
    iron = mat(name+' obsidian', (0.09, 0.035, 0.04))
    for obj in list(bpy.context.scene.objects):
        if obj.type == 'MESH':
            for i, material in enumerate(obj.data.materials):
                if material and any(k in material.name.lower() for k in ['amethyst', 'soul', 'lining']):
                    obj.data.materials[i] = ember
    head = rig.data.bones['Head'].head_local
    for side in [-1, 1]:
        start = rig.matrix_world @ (head + Vector((side * 0.13, -0.015, 0.18)))
        end = start + Vector((side * 0.35, 0.08, 0.65 if name == 'warden' else 0.9))
        direction = end - start
        bpy.ops.mesh.primitive_cone_add(vertices=8, radius1=0.14, radius2=0.015, depth=direction.length, location=(start+end)/2)
        horn = bpy.context.object
        horn.name = name+' crown horn'
        horn.rotation_euler = direction.to_track_quat('Z', 'Y').to_euler()
        horn.data.materials.append(ember)
        skin(horn, rig, 'Head')
    for bone in ['upperarm_l', 'upperarm_r']:
        if bone in rig.data.bones:
            point = rig.matrix_world @ rig.data.bones[bone].head_local
            armor = cube('Demon shoulder mantle', point, (0.42, 0.42, 0.32), iron)
            skin(armor, rig, bone)
    hand = rig.matrix_world @ rig.data.bones['hand_r'].head_local
    pole = cube('Halberd haft' if name == 'warden' else 'Ember sceptre', hand + Vector((0, 0, 0.5)), (0.06, 0.06, 2.5), iron)
    skin(pole, rig, 'hand_r')
    blade = cube('Crescent halberd blade', hand + Vector((0.18, 0, 1.55)), (0.65, 0.12, 0.65), ember)
    skin(blade, rig, 'hand_r')
    rig.scale *= 1.65 if name == 'warden' else 1.85
    export(name)
print('CUSTOM_ASSETS_COMPLETE')
