"""Rebuilds the credited Sketchfab 'Stylized dagger' as the Rusted Kris starter dagger.

Normalises its grip to the origin with the blade along +Z (the game's dagger
convention), shrinks it to dagger scale, and adds rust pitting and edge wear so it
reads as a well-used weapon. The other three daggers are unchanged.
"""
import bpy, math, os
from pathlib import Path
from mathutils import Matrix, Vector

ROOT = Path(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SRC = ROOT / "assets/props/source/stylized_dagger.glb"
OUT = ROOT / "assets/props/rusted_kris.glb"

TARGET_LEN = 0.34


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(SRC))
    o = next(ob for ob in bpy.data.objects if ob.type == 'MESH')
    mw = o.matrix_world
    verts = [mw @ v.co for v in o.data.vertices]
    tip = max(verts, key=lambda p: p.y)
    pommel = min(verts, key=lambda p: p.y)
    axis = (tip - pommel).normalized()
    grip = Vector(((tip.x + pommel.x) / 2, pommel.y + (tip.y - pommel.y) * 0.12,
                   (tip.z + pommel.z) / 2))
    length = (tip - pommel).length
    s = TARGET_LEN / length
    # rotate so the blade axis becomes +Z, with the pommel below the origin
    to_z = axis.rotation_difference(Vector((0, 0, 1)))
    M = Matrix.Translation(Vector((0, 0, 0.055))) @ to_z.to_matrix().to_4x4() @ Matrix.Scale(s, 4) @ Matrix.Translation(-grip)
    for v in o.data.vertices:
        v.co = M @ (mw @ v.co)
    o.matrix_world = Matrix.Identity(4)
    o.data.update()

    mat = o.data.materials[0]
    nodes = mat.node_tree.nodes
    bsdf = next((n for n in nodes if n.type == 'BSDF_PRINCIPLED'), None)
    if bsdf:
        bsdf.inputs['Roughness'].default_value = 0.62
        bsdf.inputs['Metallic'].default_value = 0.85
        # rust darkens the base tone and roughens the metal
        bsdf.inputs['Base Color'].default_value = (0.52, 0.36, 0.22, 1)
    # overlay a rust-pit noise texture onto the existing base colour
    base_link = None
    for link in list(mat.node_tree.links):
        if link.to_node == bsdf and link.to_socket.name == 'Base Color':
            base_link = link.from_socket
    if base_link is not None and bsdf:
        noise = nodes.new('ShaderNodeTexNoise')
        noise.inputs['Scale'].default_value = 42.0
        noise.inputs['Detail'].default_value = 6.0
        ramp = nodes.new('ShaderNodeValToRGB')
        ramp.color_ramp.elements[0].position = 0.52
        ramp.color_ramp.elements[1].position = 0.72
        mix = nodes.new('ShaderNodeMix')
        mix.data_type = 'RGBA'
        mix.inputs['Factor'].default_value = 1.0
        mat.node_tree.links.new(noise.outputs['Fac'], ramp.inputs['Fac'])
        mat.node_tree.links.new(ramp.outputs['Color'], mix.inputs['Factor'])
        mat.node_tree.links.new(base_link, mix.inputs['A'])
        mix.inputs['B'].default_value = (0.30, 0.14, 0.05, 1)
        mat.node_tree.links.new(mix.outputs['Result'], bsdf.inputs['Base Color'])
        mat.node_tree.links.new(ramp.outputs['Color'], bsdf.inputs['Roughness'])
        bsdf.inputs['Roughness'].default_value = 0.62

    bpy.ops.object.select_all(action='DESELECT')
    o.select_set(True)
    bpy.context.view_layer.objects.active = o
    bpy.ops.export_scene.gltf(filepath=str(OUT), export_format='GLB', use_selection=True,
                              export_yup=True, export_apply=True, export_materials='EXPORT')
    xs = [v.co.x for v in o.data.vertices]
    ys = [v.co.y for v in o.data.vertices]
    zs = [v.co.z for v in o.data.vertices]
    print('KRIS_BUILT length=%.3f' % (max(zs) - min(zs)),
          'grip_z=%.3f' % min(zs), 'tip_z=%.3f' % max(zs))


main()
