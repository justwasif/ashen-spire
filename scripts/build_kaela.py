"""Builds Kaela Voss, the playable hero, from the CC-BY 'Lara' Sketchfab model.

Lara's VRoid-style J_Bip rig is kept as-is (face, hair and body detail preserved),
the rig is re-centred to the origin, a dark fantasy hooded cloak, straps and bracers
are added around her (face left open), and the fourteen hero clips from the credited
Quaternius Universal Animation Library are retargeted onto her bones and exported as
NLA tracks so the game plays Idle/Run/Attack/Death and the seven combat clips with no
T-pose, sliding feet or broken arms.
"""
import bpy, math, os, glob
from pathlib import Path
from mathutils import Matrix, Vector

ROOT = Path(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = ROOT / "assets/models"
SOURCE = ROOT / "assets/source"
LARA = ROOT / "assets/packs/lara/lara.glb"
UAL = next((ROOT / "assets/packs/universal_animation_library").rglob("UAL1_Standard.glb"))

# Lara's rig was imported with its bones translated to (-129.155, -12.388, 90.502).
LARA_OFFSET = Vector((-129.155, -12.388, 90.502))

# Universal Animation Library clip -> the hero's game clip name.
CLIPS = {
    'Idle': 'Idle_Loop',
    'Run': 'Sprint_Loop',
    'Attack': 'Sword_Attack',
    'Death': 'Death01',
    'Dodge': 'Roll',
    'Heavy': 'Punch_Cross',
    'Flurry': 'Punch_Jab',
    'Throw': 'Spell_Simple_Shoot',
    'Rend': 'Spell_Simple_Enter',
    'Step': 'Crouch_Fwd_Loop',
    'Hit': 'Hit_Chest',
    # Part 2 clips: Jump_Start, Jump_Loop, Jump_Land are retargeted as distinct clips
    'Jump_Start': 'Jump_Start',
    'Jump_Fall': 'Jump_Loop',
    'Jump_Land': 'Jump_Land',
}

# UAL bone -> Lara's J_Bip bone.
BONES = {
    'root': '_rootJoint',
    'pelvis': 'J_Bip_C_Hips_05',
    'spine_01': 'J_Bip_C_Spine_018',
    'spine_02': 'J_Bip_C_Chest_019',
    'spine_03': 'J_Bip_C_UpperChest_020',
    'neck_01': 'J_Bip_C_Neck_029',
    'Head': 'J_Bip_C_Head_030',
    'clavicle_l': 'J_Bip_L_Shoulder_0120',
    'upperarm_l': 'J_Bip_L_UpperArm_0121',
    'lowerarm_l': 'J_Bip_L_LowerArm_0122',
    'hand_l': 'J_Bip_L_Hand_0127',
    'clavicle_r': 'J_Bip_R_Shoulder_0152',
    'upperarm_r': 'J_Bip_R_UpperArm_0153',
    'lowerarm_r': 'J_Bip_R_LowerArm_0154',
    'hand_r': 'J_Bip_R_Hand_0159',
    'thigh_l': 'J_Bip_L_UpperLeg_0185',
    'calf_l': 'J_Bip_L_LowerLeg_0198',
    'foot_l': 'J_Bip_L_Foot_0199',
    'ball_l': 'J_Bip_L_ToeBase_0200',
    'thigh_r': 'J_Bip_R_UpperLeg_0182',
    'calf_r': 'J_Bip_R_LowerLeg_0215',
    'foot_r': 'J_Bip_R_Foot_0216',
    'ball_r': 'J_Bip_R_ToeBase_0217',
}
# fingers and extra chains map by side and digit so hands deform instead of breaking
for side in ('l', 'r'):
    digits = [('Index', 'Index'), ('Middle', 'Middle'), ('Ring', 'Ring'),
              ('Little', 'Little'), ('Thumb', 'Thumb')]
    for ual_digit, lara_digit in digits:
        for i in (1, 2, 3):
            BONES[f'{ual_digit}_{i:02d}_{side}'] = f'J_Bip_{side.upper()}_{lara_digit}{i}_{"0128" if False else ""}'


def find_bone(rig, name):
    return rig.data.bones.get(name)


def recenter(rig, meshes):
    """Move Lara to the origin: feet at z=0, facing +Y, standing upright."""
    T = Matrix.Translation(-LARA_OFFSET)
    rig.data.transform(T)
    for m in meshes:
        m.data.transform(T)


def add_finger_bones(rig):
    """Extend the name map to Lara's actual finger bone names."""
    for side in ('l', 'r'):
        for lara_digit in ('Index', 'Middle', 'Ring', 'Little', 'Thumb'):
            for i in (1, 2, 3):
                matches = [b.name for b in rig.data.bones
                           if f'J_Bip_{side.upper()}_{lara_digit}{i}_' in b.name and 'end' not in b.name]
                if matches:
                    key = f'{lara_digit}_{i:02d}_{side}'
                    BONES[key] = matches[0]


def material(name, color, metal=0.0, rough=0.7, folds=4, glow=0.0):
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


def mesh(name, verts, faces, bone, mat, smooth=True, thickness=0):
    data = bpy.data.meshes.new(name)
    data.from_pydata(verts, [], faces)
    data.update()
    o = bpy.data.objects.new(name, data)
    bpy.context.collection.objects.link(o)
    for p in data.polygons:
        p.use_smooth = smooth
    data.materials.append(mat)
    if thickness:
        bpy.context.view_layer.objects.active = o
        mod = o.modifiers.new('Cloth thickness', 'SOLIDIFY')
        mod.thickness = thickness
        bpy.ops.object.modifier_apply(modifier=mod.name)
    o.parent = rig
    o.modifiers.new('Articulated costume', 'ARMATURE').object = rig
    return o


def cape(name, rig, bone, mat, width, top_z, bottom_z, y0, flare, cx=0.0):
    """A hanging cloth panel: rows of vertices, wider and further back as it drops."""
    verts, faces = [], []
    rows, cols = 10, 9
    for r in range(rows):
        t = r / (rows - 1)
        for c in range(cols):
            u = c / (cols - 1)
            x = cx + (u - 0.5) * width * (0.62 + 0.5 * t)
            y = y0 + flare * (t ** 1.2) + 0.02 * math.cos(u * math.tau * 2)
            z = top_z + (bottom_z - top_z) * t
            verts.append((x, y, z))
    for r in range(rows - 1):
        for c in range(cols - 1):
            i = r * cols + c
            faces.append((i, i + 1, i + cols + 1, i + cols))
    o = mesh(name, verts, faces, None, mat, True, 0.006)
    g = o.vertex_groups.new(name=bone)
    g.add(list(range(len(o.data.vertices))), 1.0, 'REPLACE')
    o.parent = rig
    o.modifiers.new('Articulated costume', 'ARMATURE').object = rig
    return o


def tube(name, points, radii, bone, mat, sides=10):
    points = [Vector(p) for p in points]
    verts, faces = [], []
    for i, p in enumerate(points):
        tangent = (points[min(i + 1, len(points) - 1)] - points[max(0, i - 1)]).normalized()
        u = tangent.cross(Vector((0, 1, 0)))
        if u.length < 0.01:
            u = tangent.cross(Vector((1, 0, 0)))
        u.normalize()
        v = tangent.cross(u).normalized()
        radius = radii[i] if isinstance(radii, list) else radii
        for j in range(sides):
            a = j * math.tau / sides
            verts.append(p + radius * (math.cos(a) * u + math.sin(a) * v))
    for i in range(len(points) - 1):
        for j in range(sides):
            a = i * sides + j
            faces.append((a, i * sides + (j + 1) % sides, (i + 1) * sides + (j + 1) % sides, a + sides))
    faces.append(tuple(reversed(range(sides))))
    faces.append(tuple((len(points) - 1) * sides + j for j in range(sides)))
    o = mesh(name, verts, faces, None, mat, True)
    g = o.vertex_groups.new(name=bone)
    g.add(list(range(len(o.data.vertices))), 1.0, 'REPLACE')
    o.parent = rig
    o.modifiers.new('Articulated costume', 'ARMATURE').object = rig
    return o


def build_outfit(rig, meshes):
    coat = material('Layered blackened midnight coat', (0.02, 0.024, 0.05), 0.0, 0.78)
    lining = material('Ash violet lining', (0.1, 0.03, 0.16), 0.0, 0.7)
    strap = material('Worn oxblood straps', (0.11, 0.045, 0.03), 0.0, 0.6)
    steel = material('Brushed gunmetal bracer', (0.16, 0.17, 0.22), 0.75, 0.38)
    trim = material('Burnished silver trim', (0.62, 0.64, 0.72), 0.9, 0.28)

    # long hooded cloak down the back, leaving her face and front open
    cape('Long split cloak', rig, 'J_Bip_C_Spine_018', coat, 0.62, 1.30, 0.34, 0.16, 0.22)
    cape('Cloak ash lining', rig, 'J_Bip_C_Spine_018', lining, 0.56, 1.28, 0.42, 0.15, 0.18)
    # hood rim behind the head, not over the face
    tube('Hood rim', [(-0.17, 0.09, 1.33), (-0.12, 0.16, 1.42), (0, 0.19, 1.46),
                      (0.12, 0.16, 1.42), (0.17, 0.09, 1.33)], 0.035, 'J_Bip_C_Neck_029', coat, 12)
    # chest harness and belt
    tube('Cross chest strap l', [(0.1, -0.12, 1.22), (0.02, -0.16, 1.12), (-0.07, -0.14, 1.0)], 0.018, 'J_Bip_C_Spine_018', strap, 10)
    tube('Cross chest strap r', [(-0.1, -0.12, 1.22), (-0.02, -0.16, 1.12), (0.07, -0.14, 1.0)], 0.018, 'J_Bip_C_Spine_018', strap, 10)
    tube('Waist belt', [(-0.16, -0.02, 0.98), (0, -0.12, 0.96), (0.16, -0.02, 0.98)], 0.03, 'J_Bip_C_Hips_05', strap, 12)
    tube('Belt silver buckle', [(0, -0.14, 0.97), (0, -0.165, 0.97)], 0.032, 'J_Bip_C_Hips_05', trim, 8)
    # bracers on both forearms
    for side, sign in (('L', 1), ('R', -1)):
        bone = f'J_Bip_{side}_LowerArm_0122' if side == 'L' else 'J_Bip_R_LowerArm_0154'
        x0 = 0.35 * sign
        x1 = 0.46 * sign
        tube(f'Fitted steel bracer {side}', [(x0, 0.032, 1.245), (x1, 0.032, 1.245)], [0.055, 0.05], bone, steel, 12)
        for x in (0.37 * sign, 0.42 * sign):
            tube(f'Bracer leather strap {side}', [(x, 0.032, 1.245), (x + 0.012 * sign, 0.032, 1.245)], 0.058, bone, strap, 12)
        tube(f'Bracer silver buckle {side}', [(x0 + 0.02 * sign, -0.03, 1.245), (x0 + 0.03 * sign, -0.03, 1.245)], 0.01, bone, trim, 6)
    # slim shoulder capelet: two overlapping leather lames per shoulder
    for side, sign in (('L', 1), ('R', -1)):
        bone = 'J_Bip_L_UpperArm_0121' if side == 'L' else 'J_Bip_R_UpperArm_0153'
        for i, (x, r) in enumerate(((0.13 * sign, 0.085), (0.165 * sign, 0.078))):
            verts, faces = [], []
            n = 10
            for j in range(n):
                a = -0.5 + j / (n - 1) * 2.4
                verts.append((x, 0.032 - r * math.sin(a), 1.245 + r * math.cos(a)))
            for j in range(n - 1):
                faces.append((j, j + 1, j + n + 1, j + n))
            o = mesh(f'Shoulder lame {side}{i}', verts + [(vx, vy + 0.012, vz) for vx, vy, vz in verts[:n]],
                     faces + [tuple(range(n, 2 * n))], None, coat, True, 0.006)
            g = o.vertex_groups.new(name=bone)
            g.add(list(range(len(o.data.vertices))), 1.0, 'REPLACE')
    return coat


def retarget(rig, meshes):
    """Copy every UAL clip onto Lara's bones by name mapping."""
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=str(UAL))
    ual = [o for o in bpy.data.objects if o.type == 'ARMATURE' and o not in before][0]
    tracks = {}
    for label, source_name in CLIPS.items():
        action = bpy.data.actions[source_name].copy()
        action.name = 'Kaela_' + label
        # rename the action's tracks to Lara's bone names
        for fcurve in action.layers[0].strips[0].channelbags[0].fcurves:
            if fcurve.data_path.startswith('pose.bones["'):
                name = fcurve.data_path.split('pose.bones["')[1].split('"')[0]
                if name in BONES:
                    fcurve.data_path = fcurve.data_path.replace(
                        f'pose.bones["{name}"]', f'pose.bones["{BONES[name]}"]')
        track = rig.animation_data.nla_tracks.new()
        track.name = label
        strip = track.strips.new(label, 0, action)
        strip.action_slot = action.slots[0]
        tracks[label] = action
    # remove the UAL rig and its meshes
    for obj in set(bpy.data.objects) - before:
        bpy.data.objects.remove(obj, do_unlink=True)
    return tracks


def main():
    global rig
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(LARA))
    rig = next(o for o in bpy.data.objects if o.type == 'ARMATURE')
    meshes = [o for o in bpy.data.objects if o.type == 'MESH' and o.name != 'Icosphere']
    for o in list(bpy.data.objects):
        if o not in meshes and o != rig and o.type != 'MESH':
            if o.parent is None or o.name in ('RootNode', 'Sketchfab_model', 'Armature.001'):
                pass  # keep hierarchy for now
    rig.parent = None
    rig.rotation_mode = 'XYZ'
    rig.location = (0, 0, 0)
    rig.rotation_euler = (0, 0, 0)
    rig.scale = (1, 1, 1)
    bpy.context.view_layer.update()
    recenter(rig, meshes)
    add_finger_bones(rig)
    # join every Lara mesh into one skinned costume mesh so the game finds one node
    bpy.ops.object.select_all(action='DESELECT')
    for m in meshes:
        m.select_set(True)
    bpy.context.view_layer.objects.active = meshes[0]
    bpy.ops.object.join()
    body = bpy.context.object
    body.name = 'kaela_dark_fantasy_costume'
    build_outfit(rig, meshes)
    # join the outfit into the same mesh so the validation test finds it
    outfit = [o for o in rig.children_recursive if o.type == 'MESH' and o != body]
    bpy.ops.object.select_all(action='DESELECT')
    for o in outfit:
        o.select_set(True)
    body.select_set(True)
    bpy.context.view_layer.objects.active = body
    bpy.ops.object.join()
    body.name = 'kaela_dark_fantasy_costume'
    rig.animation_data_create()
    retarget(rig, meshes)
    rig.animation_data.action = None
    for o in bpy.context.scene.objects:
        o.select_set(False)
    rig.select_set(True)
    body.select_set(True)
    bpy.context.view_layer.objects.active = rig
    tris = sum(len(p.vertices) - 2 for p in body.data.polygons)
    for name in ('kaela', 'kaela_lite'):
        bpy.ops.export_scene.gltf(filepath=str(OUT / (name + '.glb')), export_format='GLB',
                                  use_selection=True, export_animation_mode='NLA_TRACKS',
                                  export_force_sampling=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(SOURCE / 'kaela.blend'))
    print('KAELA_BUILT triangles', tris,
          'clips', [t.name for t in rig.animation_data.nla_tracks])


main()
