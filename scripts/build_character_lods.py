import bpy
from pathlib import Path

ROOT = Path('/home/juswasif/mel-projects/mel_desktop_build/ashen-spire')
for name in ('kael', 'ser_vael'):
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.object.delete(use_global=False)
    bpy.ops.import_scene.gltf(filepath=str(ROOT / 'assets/models' / f'{name}.glb'))
    before = after = 0
    for obj in list(bpy.context.scene.objects):
        if obj.type != 'MESH':
            continue
        before += sum(len(p.vertices) - 2 for p in obj.data.polygons)
        if len(obj.data.polygons) > 300:
            bpy.context.view_layer.objects.active = obj
            modifier = obj.modifiers.new('Software renderer silhouette LOD', 'DECIMATE')
            modifier.ratio = 0.72
            bpy.ops.object.modifier_apply(modifier=modifier.name)
        after += sum(len(p.vertices) - 2 for p in obj.data.polygons)
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.export_scene.gltf(
        filepath=str(ROOT / 'assets/models' / f'{name}_lite.glb'),
        export_format='GLB', use_selection=True,
        export_animation_mode='NLA_TRACKS', export_nla_strips=True,
        export_force_sampling=True,
    )
    print(f'{name}: {before} -> {after} triangles')
