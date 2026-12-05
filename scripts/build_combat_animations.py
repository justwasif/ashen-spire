import bpy
from pathlib import Path

ROOT = Path('/home/juswasif/mel-projects/mel_desktop_build/ashen-spire')
bpy.ops.object.select_all(action='SELECT')
bpy.ops.object.delete(use_global=False)
for action in list(bpy.data.actions):
    bpy.data.actions.remove(action)
bpy.ops.import_scene.gltf(filepath=str(ROOT / 'assets/models/kael.glb'))
hero = next(o for o in bpy.context.scene.objects if o.type == 'ARMATURE')
before = set(bpy.data.objects)
bpy.ops.import_scene.gltf(filepath=str(next((ROOT / 'assets/packs/universal_animation_library').rglob('UAL1_Standard.glb'))))
clips = {'Dodge': 'Roll', 'Heavy': 'Punch_Cross', 'Flurry': 'Punch_Jab',
         'Throw': 'Spell_Simple_Shoot', 'Rend': 'Spell_Simple_Enter',
         'Step': 'Crouch_Fwd_Loop', 'Hit': 'Hit_Chest'}
for label, source in clips.items():
    action = bpy.data.actions[source].copy()
    action.name = 'Kael_' + label
    track = hero.animation_data.nla_tracks.new()
    track.name = label
    strip = track.strips.new(label, 0, action)
    strip.action_slot = action.slots[0]
for obj in list(set(bpy.data.objects) - before):
    bpy.data.objects.remove(obj, do_unlink=True)
hero.animation_data.action = None
bpy.ops.object.select_all(action='DESELECT')
hero.select_set(True)
for obj in hero.children_recursive:
    obj.select_set(True)
bpy.context.view_layer.objects.active = hero
bpy.ops.export_scene.gltf(filepath=str(ROOT / 'assets/models/kael.glb'), use_selection=True,
    export_format='GLB', export_animation_mode='NLA_TRACKS', export_force_sampling=True)
bpy.ops.wm.save_as_mainfile(filepath=str(ROOT / 'assets/source/kael_combat.blend'))
print('COMBAT_EXPORTED', list(clips))
