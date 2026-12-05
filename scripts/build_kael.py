"""Builds Kael Voss (anime action-RPG hero) on his 65-bone rig with 11 animations.

Uses the CC0 VRoid sample avatar (HairSample_Male.vrm) for the high-detail anime
face and layered hair cards, customises his iris and raven-violet hair textures,
and builds his layered dark hooded coat, red scarf, bracers, belts/straps,
pauldrons, dagger sheaths, boots and inverted-hull cel outlines in Blender.
"""
import bpy, bmesh, math, os
from pathlib import Path
from mathutils import Matrix, Vector
from mathutils.kdtree import KDTree

ROOT = Path(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = ROOT / "assets/models"
SOURCE = ROOT / "assets/source"
VRM = ROOT / "assets/packs/vroid_samples/HairSample_Male.vrm"


def toon_tex(name, c_shadow, c_mid, c_light, folds=0, cel=False, weave=False):
    img = bpy.data.images.new(name, width=128, height=128, alpha=True)
    px = []
    for y in range(128):
        v = y / 127.0
        # 3-step anime cel ramp along V with subtle cloth fold modulation along U
        for x in range(128):
            u = x / 127.0
            f = 0.06 * math.sin(u * math.tau * folds) if folds else 0.0
            t = max(0.0, min(1.0, v + f))
            if cel:
                c = c_shadow if t < 0.3 else c_mid if t < 0.72 else c_light
            elif t < 0.35:
                c = c_shadow
            elif t < 0.78:
                s = (t - 0.35) / 0.43
                c = tuple(c_shadow[i] * (1 - s) + c_mid[i] * s for i in range(3))
            else:
                s = (t - 0.78) / 0.22
                c = tuple(c_mid[i] * (1 - s) + c_light[i] * s for i in range(3))
            if weave:
                k = 1.0 + (.07 if (x // 2 + y // 2) % 2 else -.05)
                if y % 32 in (0, 1) or x % 32 == 0:
                    k *= .6
                c = tuple(min(1.0, ch * k) for ch in c)
            px.extend((*c, 1.0))
    img.pixels = px
    img.pack()
    return img


def mat(name, c_shadow, c_mid, c_light, metal=0.0, rough=0.65, glow=0.0, folds=4, cull=True, cel=False, weave=False):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    m.use_backface_culling = cull
    t = m.node_tree
    b = t.nodes["Principled BSDF"]
    tex = t.nodes.new("ShaderNodeTexImage")
    tex.image = toon_tex(name + "_toon", c_shadow, c_mid, c_light, folds, cel, weave)
    t.links.new(tex.outputs["Color"], b.inputs["Base Color"])
    b.inputs["Metallic"].default_value = metal
    b.inputs["Roughness"].default_value = rough
    b.inputs["Specular IOR Level"].default_value = 0.25 if not metal else 0.6
    if glow:
        b.inputs["Emission Color"].default_value = (*c_light, 1)
        b.inputs["Emission Strength"].default_value = glow
    return m


def outline_mat():
    m = bpy.data.materials.new("Anime cel ink outline")
    m.use_nodes = True
    m.use_backface_culling = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (0.015, 0.01, 0.025, 1)
    b.inputs["Roughness"].default_value = 1.0
    b.inputs["Specular IOR Level"].default_value = 0.0
    return m


def add_uvs(me):
    if not me.uv_layers:
        me.uv_layers.new(name="UVMap")
    uv = me.uv_layers.active.data
    zs = [v.co.z for v in me.vertices] or [0, 1]
    z0, z1 = min(zs), max(zs)
    dz = max(0.01, z1 - z0)
    for p in me.polygons:
        for li in p.loop_indices:
            v = me.vertices[me.loops[li].vertex_index].co
            u = (math.atan2(v.x, -v.y) / math.tau) + 0.5
            w = 0.5 + 0.35 * (v.z - z0) / dz - 0.15 * v.y
            uv[li].uv = (u, max(0.02, min(0.98, w)))


def attach(o, bone, m, outline=None, outline_thick=0.0032):
    add_uvs(o.data)
    o.data.materials.clear()
    o.data.materials.append(m)
    if bone:
        g = o.vertex_groups.new(name=bone)
        g.add(list(range(len(o.data.vertices))), 1.0, 'REPLACE')
    else:
        for v in o.data.vertices:
            _, idx, _ = body_tree.find(v.co)
            for w in body.data.vertices[idx].groups:
                name = body.vertex_groups[w.group].name
                g = o.vertex_groups.get(name) or o.vertex_groups.new(name=name)
                g.add([v.index], w.weight, 'REPLACE')
    if outline and outline_thick > 0:
        o.data.materials.append(outline)
        bm = bmesh.new()
        bm.from_mesh(o.data)
        bm.normal_update()
        orig_verts = list(bm.verts)
        orig_faces = list(bm.faces)
        vmap = {}
        for v in orig_verts:
            nv = bm.verts.new(v.co + v.normal * outline_thick)
            vmap[v] = nv
        for f in orig_faces:
            nf = bm.faces.new([vmap[v] for v in reversed(f.verts)])
            nf.material_index = 1
            nf.smooth = True
        bm.to_mesh(o.data)
        bm.free()
        # copy vertex weights to outline vertices
        n_orig = len(orig_verts)
        for g in o.vertex_groups:
            for i in range(n_orig):
                try:
                    w = g.weight(i)
                    g.add([i + n_orig], w, 'REPLACE')
                except RuntimeError:
                    pass
    o.parent = rig
    o.modifiers.new('Articulated costume', 'ARMATURE').object = rig
    return o


def mesh(name, verts, faces, bone, m, smooth=True, thickness=0, outline=None, outline_thick=0.0032):
    data = bpy.data.meshes.new(name)
    data.from_pydata(verts, [], faces)
    data.update()
    o = bpy.data.objects.new(name, data)
    bpy.context.collection.objects.link(o)
    for p in data.polygons:
        p.use_smooth = smooth
    if thickness:
        bpy.context.view_layer.objects.active = o
        mod = o.modifiers.new('Cloth edge thickness', 'SOLIDIFY')
        mod.thickness = thickness
        bpy.ops.object.modifier_apply(modifier=mod.name)
    return attach(o, bone, m, outline, outline_thick)


def tube(name, points, radii, bone, m, sides=12, flatten=1.0, outline=None):
    points = [Vector(p) for p in points]
    verts, faces = [], []
    for i, p in enumerate(points):
        tangent = (points[min(i + 1, len(points) - 1)] - points[max(0, i - 1)]).normalized()
        u = tangent.cross(Vector((0, 1, 0)))
        if u.length < .01:
            u = tangent.cross(Vector((1, 0, 0)))
        u.normalize()
        v = tangent.cross(u).normalized()
        radius = radii[i] if isinstance(radii, list) else radii
        for j in range(sides):
            a = j * math.tau / sides
            verts.append(p + radius * (math.cos(a) * u + math.sin(a) * v * flatten))
    for i in range(len(points) - 1):
        for j in range(sides):
            a = i * sides + j
            faces.append((a, i * sides + (j + 1) % sides, (i + 1) * sides + (j + 1) % sides, a + sides))
    faces += [tuple(reversed(range(sides))), tuple((len(points) - 1) * sides + j for j in range(sides))]
    return mesh(name, verts, faces, bone, m, True, 0, outline, 0.002)


def loft(name, rings, bone, m, n=28, gap=False, cx=0, smooth=True, thickness=0, outline=None, gap_angle=0.58):
    verts, faces = [], []
    for row, (z, rx, ry, cy) in enumerate(rings):
        for j in range(n):
            a = (-gap_angle + j / (n - 1) * (math.pi + 2 * gap_angle)) if gap else j * math.tau / n
            y = cy + ry * math.sin(a)
            if not gap and y < cy:
                y -= .012 * (1 - abs(math.cos(a)))
            verts.append((cx + rx * math.cos(a), y, z))
    for row in range(len(rings) - 1):
        for j in range(n - 1 if gap else n):
            k = (j + 1) % n
            faces.append((row * n + j, row * n + k, (row + 1) * n + k, (row + 1) * n + j))
    th = thickness if thickness else (.008 if gap else 0)
    return mesh(name, verts, faces, bone, m, smooth, th, outline)


def plate(name, outline_pts, depth, bone, m, outline=None):
    verts = [(x, y, z) for x, y, z in outline_pts] + [(x, y + depth, z) for x, y, z in outline_pts]
    center = sum((Vector(p) for p in outline_pts), Vector((0, 0, 0))) / len(outline_pts)
    center.y -= .022
    verts.append(center)
    n = len(outline_pts)
    faces = [(2 * n, i, (i + 1) % n) for i in range(n)]
    faces += [(i, i + n, (i + 1) % n + n, (i + 1) % n) for i in range(n)]
    faces.append(tuple(range(n, 2 * n)))
    return mesh(name, verts, faces, bone, m, False, 0, outline, 0.002)


def cloth_panel(name, top, bottom, width, bone, m, y0=.16, y_flare=.18, x_off=0.0, split=True, outline=None):
    verts, faces = [], []
    rows, cols = 16, 21
    for r in range(rows):
        t = r / (rows - 1)
        for c in range(cols):
            u = c / (cols - 1)
            x = x_off + (u - .5) * width * (.68 + .38 * t)
            y = y0 + y_flare * (t ** 1.15) + math.sin(u * math.tau * 3.5 + t * 1.5) * (.012 + .022 * t)
            z = top + (bottom - top) * t
            if r >= rows - 2:
                notch = .14 * (r - rows + 3) if split and 8 <= c <= 12 else .03 * ((c % 3) == 1)
                z += notch
            verts.append((x, y, z))
    for r in range(rows - 1):
        for c in range(cols - 1):
            i = r * cols + c
            faces.append((i, i + 1, i + cols + 1, i + cols))
    return mesh(name, verts, faces, bone, m, True, .006, outline)


def import_vroid_head(ink):
    tmp_glb = Path("/tmp/vrm_kael_head.glb")
    tmp_glb.write_bytes(VRM.read_bytes())
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=str(tmp_glb))
    added = [o for o in bpy.data.objects if o not in before]
    face = next(o for o in added if o.name.startswith("Face"))
    hair = next(o for o in added if o.name.startswith("Hair"))
    for o in added:
        if o not in (face, hair):
            bpy.data.objects.remove(o, do_unlink=True)

    # Align VRoid head (+Y forward, z=1.496..1.74) onto Kael's Head bone (-Y forward, z=1.57..1.81)
    M_face = Matrix.Translation((0, -0.012, 0.146)) @ Matrix.Rotation(math.pi, 4, 'Z') @ Matrix.Scale(0.95, 4)
    M_hair = Matrix.Translation((0, -0.014, 0.158)) @ Matrix.Rotation(math.pi, 4, 'Z') @ Matrix.Scale(0.95, 4)
    for o, M in ((face, M_face), (hair, M_hair)):
        o.parent = None
        o.modifiers.clear()
        o.vertex_groups.clear()
        if o.data.shape_keys:
            o.shape_key_clear()
        while o.data.color_attributes:
            o.data.color_attributes.remove(o.data.color_attributes[0])
        if o.data.uv_layers:
            o.data.uv_layers[0].name = "UVMap"
            while len(o.data.uv_layers) > 1:
                o.data.uv_layers.remove(o.data.uv_layers[-1])
        o.data.transform(M)
        o.data.update()
        g = o.vertex_groups.new(name='Head')
        g.add(list(range(len(o.data.vertices))), 1.0, 'REPLACE')
        o.parent = rig
        o.modifiers.new('Articulated costume', 'ARMATURE').object = rig

    # Customise VRoid materials into Principled BSDF for glTF/Godot export
    for o in (face, hair):
        for m in o.data.materials:
            t = m.node_tree
            img = next((n.image for n in t.nodes if n.type == 'TEX_IMAGE' and n.image), None)
            if img and "EyeIris" in m.name:
                # Re-tint iris from blue to deep anime crimson-violet hunter eyes
                px = list(img.pixels)
                for i in range(0, len(px), 4):
                    r, g, b, a = px[i], px[i + 1], px[i + 2], px[i + 3]
                    lum = 0.25 * r + 0.35 * g + 0.4 * b
                    px[i] = min(1.0, lum * 0.95 + 0.08)
                    px[i + 1] = min(1.0, lum * 0.18)
                    px[i + 2] = min(1.0, (b * 0.75 + lum * 0.35) + 0.10)
                img.pixels = px
                img.pack()
            elif img and ("Face_00" in m.name or "FaceMouth" in m.name):
                # Warm anime skin tone so studio lights don't blow out nose/mouth shading
                px = list(img.pixels)
                for i in range(0, len(px), 4):
                    px[i] = px[i] * 0.74
                    px[i + 1] = px[i + 1] * 0.64
                    px[i + 2] = px[i + 2] * 0.58
                img.pixels = px
                img.pack()
                if "Face_00" in m.name:
                    m.name = "Kael face anime skin"
            elif img and "Hair" in m.name:
                # Raven-black hair with midnight-violet anime sheen highlight band
                px = list(img.pixels)
                w, h = img.size
                for i in range(0, len(px), 4):
                    p_idx = i // 4
                    y = (p_idx // w) / max(1, h)
                    sheen = math.exp(-((y - 0.58) / 0.11) ** 2) * 0.22
                    r, g, b, a = px[i], px[i + 1], px[i + 2], px[i + 3]
                    lum = 0.3 * r + 0.4 * g + 0.3 * b
                    px[i] = min(1.0, lum * 0.22 + sheen * 0.22 + 0.012)
                    px[i + 1] = min(1.0, lum * 0.2 + sheen * 0.14 + 0.012)
                    px[i + 2] = min(1.0, lum * 0.34 + sheen * 0.4 + 0.03)
                img.pixels = px
                img.pack()
                m.name = "Kael raven hair cards"
            elif "Face_00_SKIN" in m.name:
                m.name = "Kael face anime skin"

            is_alpha = any(k in m.name for k in ['Brow', 'Lash', 'Eyelash', 'Eyeline', 'Highlight', 'Extra', 'Iris'])
            is_cutout = 'Hair' in m.name or 'Mouth' in m.name
            t.nodes.clear()
            out = t.nodes.new('ShaderNodeOutputMaterial')
            bsdf = t.nodes.new('ShaderNodeBsdfPrincipled')
            bsdf.inputs['Roughness'].default_value = 0.45 if 'Hair' in m.name or 'Eye' in m.name else 0.78
            bsdf.inputs['Specular IOR Level'].default_value = 0.45 if 'Hair' in m.name else 0.15
            if 'EyeHighlight' in m.name or 'EyeIris' in m.name:
                bsdf.inputs['Emission Strength'].default_value = 0.35
                bsdf.inputs['Emission Color'].default_value = (0.75, 0.35, 1.0, 1.0)
            t.links.new(bsdf.outputs['BSDF'], out.inputs['Surface'])
            if img:
                tex = t.nodes.new('ShaderNodeTexImage')
                tex.image = img
                t.links.new(tex.outputs['Color'], bsdf.inputs['Base Color'])
                if is_alpha or is_cutout:
                    t.links.new(tex.outputs['Alpha'], bsdf.inputs['Alpha'])
            if hasattr(m, 'surface_render_method'):
                m.surface_render_method = 'BLENDED' if is_alpha else 'DITHERED'
            if hasattr(m, 'blend_method'):
                m.blend_method = 'BLEND' if is_alpha else ('CLIP' if is_cutout else 'OPAQUE')

    # Add subtle inverted-hull cel outline around the hair cards
    hair.data.materials.append(ink)
    bm = bmesh.new()
    bm.from_mesh(hair.data)
    bm.normal_update()
    ov = list(bm.verts)
    of = list(bm.faces)
    vm = {v: bm.verts.new(v.co + v.normal * 0.0022) for v in ov}
    for f in of:
        nf = bm.faces.new([vm[v] for v in reversed(f.verts)])
        nf.material_index = len(hair.data.materials) - 1
        nf.smooth = True
    bm.to_mesh(hair.data)
    bm.free()
    hair.vertex_groups['Head'].add(list(range(len(hair.data.vertices))), 1.0, 'REPLACE')
    return face, hair



def crescent(name, bone, m, cx, z0, z1, rx, ry, y_off, sweep, drop, outline=None):
    """Slim shoulder lame: a partial arc hugging the shoulder, no closed blob."""
    verts, faces = [], []
    n, rows = 16, 5
    for r in range(rows):
        t = r / (rows - 1)
        for j in range(n):
            a = -sweep + j / (n - 1) * 2 * sweep
            x = cx + rx * math.cos(a)
            z = z0 + (z1 - z0) * t + drop * (1 - math.cos(a))
            y = y_off - .014 * t + ry * math.sin(a) * .35
            verts.append((x, y, z))
    for r in range(rows - 1):
        for j in range(n - 1):
            i = r * n + j
            faces.append((i, i + 1, i + n + 1, i + n))
    return mesh(name, verts, faces, bone, m, True, .007, outline, 0.002)


def lame(name, bone, m, s, x0, x1, r, a0, a1, outline=None):
    """Curved shoulder plate: a partial cylinder around the arm axis, open underneath."""
    verts, faces = [], []
    n, rows = 14, 3
    for k in range(rows):
        t = k / (rows - 1)
        rr = r * (1 + .05 * t)
        for j in range(n):
            a = a0 + (a1 - a0) * j / (n - 1)
            # angle 0 = straight up; positive sweeps toward the front (-y), then down
            verts.append((s * (x0 + (x1 - x0) * t), .065 - rr * math.sin(a) * .98, 1.456 + rr * math.cos(a)))
    for k in range(rows - 1):
        for j in range(n - 1):
            i = k * n + j
            faces.append((i, i + 1, i + n + 1, i + n) if s > 0 else (i + n, i + n + 1, i + 1, i))
    return mesh(name, verts, faces, bone, m, True, .008, outline, 0.002)


def build_outfit(M, ink):
    coat, coat_h = M['coat'], M['coat_h']
    trim, red, strap, steel, glove, gem = M['trim'], M['red'], M['strap'], M['steel'], M['glove'], M['gem']
    # slim fitted inner waistcoat + open coat, pinched waist, raised chest
    loft('Fitted inner waistcoat', [(1.0, .155, .135, .02), (1.15, .148, .14, .012), (1.3, .168, .142, .006), (1.46, .158, .126, .016), (1.52, .108, .1, .016)],
         None, M['inner'], 28, outline=ink)
    loft('Layered hunter coat body', [(1.0, .172, .15, .02), (1.14, .162, .15, .012), (1.3, .188, .158, .006), (1.44, .2, .154, .016), (1.51, .132, .125, .02)],
         None, coat, 30, True, outline=ink, gap_angle=.62)
    for s in (-1, 1):
        # sleeves, cuffs, bracers
        bone = 'upperarm_l' if s > 0 else 'upperarm_r'
        side = 'l' if s > 0 else 'r'
        tube('Coat sleeve', [(s * .22, .06, 1.455), (s * .34, .064, 1.456), (s * .47, .066, 1.456)], [.086, .076, .062], bone, coat, 18, outline=ink)
        tube('Crimson cuff lining', [(s * .465, .066, 1.456), (s * .5, .066, 1.456)], [.066, .072], 'lowerarm_' + side, red, 18, outline=ink)
        tube('Articulated steel bracer', [(s * .52, .064, 1.456), (s * .6, .064, 1.456), (s * .69, .06, 1.456)], [.064, .061, .046], 'lowerarm_' + side, steel, 18, outline=ink)
        for x in (.545, .6, .655):
            tube('Bracer leather strap', [(s * x, .064, 1.456), (s * (x + .018), .064, 1.456)], .067, 'lowerarm_' + side, strap, 18)
            tube('Bracer silver buckle', [(s * (x + .006), -.006, 1.456), (s * (x + .014), -.006, 1.456)], .008, 'lowerarm_' + side, trim, 6, .5)
        tube('Fitted hunter glove', [(s * .70, .06, 1.456), (s * .76, .06, 1.456), (s * .795, .06, 1.456)], [.044, .041, .03], 'hand_' + side, glove, 14, outline=ink)
        # slim layered shoulder plates: steel cap over two leather lames, no ball, no hole
        lame('Pauldron lower leather lame', 'upperarm_' + side, strap, s, .2, .3, .1, -.3, 2.2, ink)
        lame('Pauldron middle leather lame', 'upperarm_' + side, coat_h, s, .185, .27, .108, -.2, 2.45, ink)
        lame('Pauldron steel cap', 'upperarm_' + side, steel, s, .16, .235, .117, -.1, 2.7, ink)
        tube('Pauldron cap rivet', [(s * .205, .02, 1.572), (s * .205, .02, 1.58)], [.012, .006], 'upperarm_' + side, trim, 8)
        for ang in (.5, 1.0, 1.5, 2.0):
            ra = .117
            tube('Pauldron stud', [(s * .2, .065 - ra * math.sin(ang), 1.456 + ra * math.cos(ang) + .001), (s * .2, .065 - (ra + .008) * math.sin(ang), 1.456 + (ra + .008) * math.cos(ang))], [.008, .005], 'upperarm_' + side, trim, 6)
        # fitted lapels that follow the chest surface, darker fabric, crimson facing and silver piping
        def chest(x, z, off=.012):
            rings = [(1.3, .188, .158, .006), (1.44, .2, .154, .016), (1.51, .132, .125, .02)] if z >= 1.3 else [(1.14, .162, .15, .012), (1.3, .188, .158, .006)]
            (za, rxa, rya, cya), (zb, rxb, ryb, cyb) = rings[0], rings[1]
            t = max(0, min(1, (z - za) / (zb - za)))
            rx, ry, cy = rxa + (rxb - rxa) * t, rya + (ryb - rya) * t, cya + (cyb - cya) * t
            return cy - ry * math.sqrt(max(0, 1 - min(1, abs(x) / rx) ** 2)) - off
        lap = [(.035, 1.52), (.11, 1.47), (.1, 1.33), (.045, 1.17)]
        plate('Crimson lapel facing', [(s * x, chest(x, z, .014), z) for x, z in lap], .006, 'spine_03', red, ink)
        lap2 = [(.04, 1.51), (.095, 1.465), (.088, 1.335), (.045, 1.18)]
        plate('Coat lapel outer panel', [(s * x, chest(x, z, .021), z) for x, z in lap2], .006, 'spine_03', coat_h, ink)
        tube('Lapel silver piping', [(s * x, chest(x, z, .026), z) for x, z in lap2], .003, 'spine_03', trim, 6)
        for z in (1.4, 1.3, 1.2):
            tube('Coat silver button', [(s * .025, chest(.025, z, .02), z), (s * .025, chest(.025, z, .03), z)], [.011, .008], 'spine_03', trim, 8)
        # trousers-side straps, thigh straps, knee guards, boots
        tube('Thigh strap', [(s * .1, -.06, .84), (s * .1, .0, .84)], .072, 'thigh_' + side, strap, 14)
        loft('Contoured knee guard', [(.48, .05, .062, .035), (.54, .055, .07, .03), (.6, .05, .062, .035)], 'calf_' + side, steel, 18, cx=s * .09, outline=ink)
        tube('Knee silver boss', [(s * .09, -.04, .545), (s * .09, -.055, .545)], [.024, .01], 'calf_' + side, trim, 8)
        loft('Fitted hunter boot', [(.02, .042, .11, -.02), (.07, .048, .12, -.02), (.13, .046, .08, .02), (.2, .05, .056, .05)], 'foot_' + side, M['boot'], 20, cx=s * .09, outline=ink)
        loft('Tall boot shaft', [(.14, .05, .06, .055), (.26, .054, .066, .055), (.42, .062, .068, .04)], 'calf_' + side, M['boot'], 20, cx=s * .09, outline=ink)
        loft('Silver boot toe cap', [(.012, .044, .115, -.025), (.045, .047, .118, -.022)], 'foot_' + side, trim, 16, cx=s * .09)
        for z in (.2, .3, .39):
            tube('Boot buckle strap', [(s * .09, .05, z), (s * .09, .05, z + .02)], .066, 'calf_' + side, strap, 16)
            tube('Boot silver buckle', [(s * .09 - .016, -.022, z + .01), (s * .09 + .016, -.022, z + .01)], .005, 'calf_' + side, trim, 6)
        # dagger sheath on each hip, angled
        tube('Dagger leather sheath', [(s * .2, -.04, .98), (s * .22, -.05, .9), (s * .25, -.06, .8)], [.026, .024, .012], 'thigh_' + side, strap, 10, outline=ink)
        tube('Sheath silver throat', [(s * .2, -.04, 1.0), (s * .205, -.042, .975)], .031, 'thigh_' + side, trim, 10)
    # cross chest harness and crest belt
    for s in (-1, 1):
        tube('Cross chest strap', [(s * .11, -.13, 1.45), (s * .06, -.17, 1.29), (-s * .04, -.15, 1.09)], .013, 'spine_03', strap, 10, .3, outline=ink)
    tube('Strap silver buckle', [(0, -.195, 1.31), (0, -.205, 1.31)], [.02, .013], 'spine_03', trim, 8)
    loft('Wide layered sword belt', [(1.0, .178, .155, .018), (1.075, .178, .155, .018)], 'pelvis', strap, 28, outline=ink)
    plate('Crest belt buckle', [(-.04, -.185, 1.085), (.04, -.185, 1.085), (.048, -.195, 1.04), (0, -.215, .995), (-.048, -.195, 1.04)], .016, 'pelvis', trim, ink)
    plate('Violet buckle gem', [(-.015, -.215, 1.05), (.015, -.215, 1.05), (0, -.225, 1.02)], .008, 'pelvis', gem)
    # layered coat tails: outer + crimson under-layer + silver weights
    for sd, bn in ((1, 'thigh_l'), (-1, 'thigh_r')):
        cloth_panel('Split coat back tail', 1.03, .42, .3, bn, coat, y0=.17, y_flare=.2, x_off=sd * .1, split=False, outline=ink)
        cloth_panel('Crimson coat under-tail', 1.0, .5, .25, bn, red, y0=.15, y_flare=.14, x_off=sd * .1, split=False)
        tube('Coat tail seam piping', [(sd * .1, .2, 1.0), (sd * .1, .24, .7), (sd * .1, .3, .45)], .003, bn, trim, 6)
    cloth_panel('Short front coat flap l', 1.01, .6, .11, 'thigh_l', coat_h, y0=-.12, y_flare=-.015, x_off=.135, split=False, outline=ink)
    cloth_panel('Short front coat flap r', 1.01, .6, .11, 'thigh_r', coat_h, y0=-.12, y_flare=-.015, x_off=-.135, split=False, outline=ink)
    tube('Front flap seam piping l', [(.135, -.12, 1.0), (.15, -.13, .8), (.16, -.135, .62)], .003, 'thigh_l', trim, 6)
    tube('Front flap seam piping r', [(-.135, -.12, 1.0), (-.15, -.13, .8), (-.16, -.135, .62)], .003, 'thigh_r', trim, 6)
    for x in (-.2, -.1, .1, .2):
        tube('Silver tail weight', [(x, .3, .43), (x, .32, .4)], .012, 'pelvis', trim, 6)
    # open hunter hood, crimson lining, stitched silver seam hugging head
    loft('Open sewn hood outer', [(1.55, .135, .155, .02), (1.66, .152, .168, .018), (1.77, .15, .165, .022), (1.845, .11, .13, .028), (1.885, .04, .065, .035)],
         'Head', coat, 32, True, outline=ink, gap_angle=.16)
    loft('Hood crimson lining', [(1.56, .128, .148, .018), (1.67, .144, .16, .016), (1.77, .142, .158, .02), (1.838, .102, .122, .026)],
         'Head', red, 32, True, gap_angle=.16)

    # high crimson scarf: layered wraps with folds, two long hanging tails
    loft('Wrapped crimson scarf', [(1.44, .105, .13, .008), (1.485, .118, .14, .004), (1.53, .105, .13, .004), (1.568, .085, .118, .01)], 'neck_01', red, 32, outline=ink)
    loft('Scarf wrap layer', [(1.455, .112, .136, .006), (1.5, .125, .146, .003), (1.545, .11, .136, .006)], 'neck_01', red, 32)
    for z, rr in ((1.455, .017), (1.487, .014), (1.519, .017), (1.55, .012)):
        tube('Scarf fold', [(-.11, -.06, z), (-.05, -.135, z - .012), (.03, -.148, z + .006), (.11, -.07, z - .004)], rr, 'neck_01', red, 12, .38, outline=ink)
    cloth_panel('Scarf long tail', 1.5, .5, .17, 'spine_03', red, y0=.14, y_flare=.1, x_off=.075, split=False, outline=ink)
    cloth_panel('Scarf short tail', 1.5, .72, .15, 'spine_03', red, y0=.13, y_flare=.08, x_off=-.08, split=False, outline=ink)
    tube('Scarf silver tassel', [(.075, .24, .51), (.075, .26, .46)], .009, 'spine_03', trim, 8)


def main():
    global rig, body, body_tree
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.object.delete(use_global=False)
    for a in list(bpy.data.actions):
        bpy.data.actions.remove(a)
    bpy.ops.import_scene.gltf(filepath=str(SOURCE / 'upgrade_inputs' / 'kael.glb'))
    rig = next(o for o in bpy.context.scene.objects if o.type == 'ARMATURE')
    rig.animation_data.action = None
    for t in rig.animation_data.nla_tracks:
        t.mute = True
    for p in rig.pose.bones:
        p.matrix_basis.identity()
    scale = rig.scale.copy()
    rig.scale = (1, 1, 1)
    bpy.context.view_layer.update()
    old = list(rig.children_recursive)
    body = next(o for o in old if o.name.startswith('SuperHero_Male'))
    for o in old:
        if o != body and o.type == 'MESH':
            bpy.data.objects.remove(o, do_unlink=True)

    ink = outline_mat()
    M = {
        'coat': mat('Layered blackened midnight coat', (.012, .014, .03), (.035, .04, .075), (.1, .11, .18), .0, .72, 0, 8, weave=True),
        'coat_h': mat('Hunter midnight leather', (.02, .02, .035), (.06, .06, .09), (.16, .15, .21), .0, .62, 0, 5, weave=True),
        'inner': mat('Hunter charcoal waistcoat', (.018, .018, .022), (.05, .05, .065), (.12, .12, .15), .0, .78, 0, 9, weave=True),
        'red': mat('Kael crimson scarf silk', (.03, .002, .005), (.085, .004, .01), (.2, .02, .026), .0, .55, 0, 3, cel=True, weave=True),
        'strap': mat('Worn oxblood straps', (.07, .03, .02), (.2, .08, .05), (.42, .2, .12), .0, .6, 0, 2),
        'steel': mat('Brushed gunmetal bracer', (.1, .11, .14), (.32, .35, .42), (.8, .84, .92), .75, .38, 0, 2),
        'trim': mat('Burnished silver trim', (.35, .36, .4), (.7, .72, .78), (1, 1, 1), .9, .25, 0, 2),
        'glove': mat('Black hunter glove', (.015, .015, .02), (.04, .04, .055), (.12, .12, .16), .0, .55, 0, 2),
        'boot': mat('Dark hunter boot leather', (.025, .02, .02), (.07, .05, .045), (.2, .15, .13), .0, .5, 0, 3),
        'gem': mat('Violet soul crystal', (.3, .08, .6), (.6, .2, 1.0), (.9, .6, 1.0), .1, .1, 2.0, 1),
        'skin': mat('Kael hands skin', (.45, .27, .2), (.82, .58, .46), (.96, .8, .68), .0, .8, 0, 1),
    }
    # body mesh: leggings in dark cloth, head removed (VRoid head replaces it)
    body.data.materials.clear()
    body.data.materials.append(M['coat_h'])
    head_g = body.vertex_groups.get('Head')
    neck_g = body.vertex_groups.get('neck_01')
    bm = bmesh.new()
    bm.from_mesh(body.data)
    dl = bm.verts.layers.deform.verify()
    kill = []
    for v in bm.verts:
        w = v[dl]
        if (head_g.index in w and w[head_g.index] > .3) or (neck_g.index in w and w[neck_g.index] > .5):
            kill.append(v)
    bmesh.ops.delete(bm, geom=kill, context='VERTS')
    bm.to_mesh(body.data)
    bm.free()
    for p in body.data.polygons:
        p.use_smooth = True
    while body.data.color_attributes:
        body.data.color_attributes.remove(body.data.color_attributes[0])
    while body.data.uv_layers:
        body.data.uv_layers.remove(body.data.uv_layers[0])
    add_uvs(body.data)
    body_tree = KDTree(len(body.data.vertices))
    for v in body.data.vertices:
        body_tree.insert(v.co, v.index)
    body_tree.balance()

    build_outfit(M, ink)
    face, hair = import_vroid_head(ink)

    # neck skin closing the gap between the scarf and the VRoid chin
    tube('Kael neck', [(0, .02, 1.5), (0, .0, 1.6)], [.05, .045], 'neck_01', M['skin'], 12)

    for o in bpy.context.scene.objects:
        o.select_set(False)
    meshes = [o for o in rig.children_recursive if o.type == 'MESH']
    for o in meshes:
        o.select_set(True)
    bpy.context.view_layer.objects.active = meshes[0]
    bpy.ops.object.join()
    joined = bpy.context.object
    joined.name = 'kael_dark_fantasy_costume'
    for t in rig.animation_data.nla_tracks:
        t.mute = False
    rig.scale = scale
    rig.select_set(True)
    bpy.context.view_layer.objects.active = rig
    tris = sum(len(p.vertices) - 2 for p in joined.data.polygons)
    for name in ('kael', 'kael_lite'):
        bpy.ops.export_scene.gltf(filepath=str(OUT / (name + '.glb')), export_format='GLB', use_selection=True,
                                  export_animation_mode='NLA_TRACKS', export_force_sampling=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(SOURCE / 'kael_anime.blend'))
    print('KAEL_BUILT triangles', tris, 'clips', [t.name for t in rig.animation_data.nla_tracks])


main()
