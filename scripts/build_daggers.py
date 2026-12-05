"""Builds the four Ashen Spire daggers in Blender and exports GLBs.

Run: blender -b -P scripts/build_daggers.py
Blade points along +Z in Blender (glTF +Y); grip centre sits at the origin.
"""
import bpy, bmesh, math, os
from mathutils import Matrix, Vector

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "props")
SRC = os.path.join(ROOT, "assets", "source")

DESIGNS = {
    "rusted_kris": dict(
        length=.32, width=.023, thick=.006, curve=0.0, wave=.011, waves=3.5, taper=.5,
        steel=(.46, .42, .38), metal=.85, rough=.55, wear="rust",
        edge=(.78, .74, .68), edge_rough=.32, edge_glow=None,
        fuller_col=(.42, .24, .14), fuller_glow=None,
        guard=(.30, .28, .26), guard_len=.082, guard_style="kris",
        leather=(.34, .20, .11), pommel=(.32, .29, .26), pommel_style="ring",
        gem=(.55, .32, .16), glow=None, fuller=.55, wrap=9),
    "fang_of_the_hollow": dict(
        length=.31, width=.026, thick=.0065, curve=.048, wave=0, waves=0, taper=.35,
        steel=(.62, .64, .66), metal=.95, rough=.28, wear="scratch",
        edge=(.9, .92, .94), edge_rough=.12, edge_glow=None,
        fuller_col=(.34, .36, .34), fuller_glow=None,
        guard=(.55, .42, .22), guard_len=.085, guard_style="fang",
        leather=(.42, .26, .13), pommel=(.86, .78, .55), pommel_style="fang",
        gem=(.62, .72, .55), glow=None, fuller=.65, wrap=11),
    "nightglass_edge": dict(
        length=.34, width=.021, thick=.006, curve=-.012, wave=0, waves=0, taper=.25,
        steel=(.42, .44, .5), metal=.95, rough=.18, wear="scratch",
        edge=(.86, .88, .95), edge_rough=.08, edge_glow=(.5, .4, .9),
        fuller_col=(.5, .3, .85), fuller_glow=(.5, .28, .9),
        guard=(.16, .15, .18), guard_len=.092, guard_style="wing",
        leather=(.28, .18, .1), pommel=(.2, .19, .22), pommel_style="gem",
        gem=(.6, .35, 1.0), glow=(.5, .28, .95), fuller=.65, wrap=11),
    "vowbreaker": dict(
        length=.36, width=.029, thick=.0075, curve=0.0, wave=0, waves=0, taper=.48,
        steel=(.55, .56, .6), metal=.95, rough=.2, wear="scratch",
        edge=(.95, .94, .9), edge_rough=.1, edge_glow=(.9, .5, .2),
        fuller_col=(.85, .3, .08), fuller_glow=(.9, .28, .06),
        guard=(.72, .55, .2), guard_len=.102, guard_style="cross",
        leather=(.3, .16, .08), pommel=(.74, .56, .22), pommel_style="claw",
        gem=(1.0, .3, .08), glow=(.9, .3, .06), fuller=.75, wrap=12),
}


def tex_img(name, c0, c1, wear=None):
    img = bpy.data.images.new(name, width=128, height=128, alpha=True)
    px = []
    for y in range(128):
        for x in range(128):
            h = ((x * 73 + y * 131) % 997) / 997.0
            t = 0.5 + 0.3 * math.sin(x * 0.18) * math.cos(y * 0.14) + 0.2 * (h - 0.5)
            if wear == "rust":
                pit = 1.0 if h > 0.72 else 0.0
                streak = 0.5 + 0.5 * math.sin(y * 0.9 + x * 0.05)
                rust = (0.62, 0.3, 0.12)
                base = tuple(c0[i] * (1 - t) + c1[i] * t for i in range(3))
                col = tuple(base[i] * (1 - 0.55 * pit) + rust[i] * 0.55 * pit for i in range(3))
                col = tuple(col[i] * (0.85 + 0.3 * streak) for i in range(3))
            elif wear == "scratch":
                scratch = 1.0 if (x * 7 + y) % 23 == 0 or (x + y * 5) % 31 == 0 else 0.0
                base = tuple(c0[i] * (1 - t) + c1[i] * t for i in range(3))
                col = tuple(min(1.0, base[i] + 0.35 * scratch) for i in range(3))
            elif wear == "wrap":
                band = 0.5 + 0.5 * math.sin(y * 1.1)
                grain = 0.5 + 0.5 * math.sin(x * 0.6 + y * 0.15)
                s = 0.35 * band + 0.65 * grain
                col = tuple(c0[i] * (1 - s) + c1[i] * s for i in range(3))
            else:
                col = tuple(c0[i] * (1 - t) + c1[i] * t for i in range(3))
            px.extend((*(max(0.04, min(1.0, c)) for c in col), 1.0))
    img.pixels = px
    img.pack()
    return img


def mat(name, color, metal=0., rough=.5, glow=None, glow_strength=.6, wear=None):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    t = m.node_tree
    b = t.nodes["Principled BSDF"]
    c0 = tuple(max(.04, c * .62) for c in color)
    c1 = tuple(min(1., max(.08, c * 1.35)) for c in color)
    tex = t.nodes.new("ShaderNodeTexImage")
    tex.image = tex_img(name + "_tex", c0, c1, wear)
    t.links.new(tex.outputs["Color"], b.inputs["Base Color"])
    b.inputs["Metallic"].default_value = metal
    b.inputs["Roughness"].default_value = rough
    b.inputs["Specular IOR Level"].default_value = 0.6 if metal > 0.5 else 0.3
    if glow:
        b.inputs["Emission Color"].default_value = (*glow, 1)
        b.inputs["Emission Strength"].default_value = glow_strength
    return m


def new_obj(name, bm, materials, smooth=True):
    uv = bm.loops.layers.uv.verify()
    for f in bm.faces:
        for l in f.loops:
            v = l.vert.co
            l[uv].uv = (v.x * 12 + .5, v.z * 3.5 + .5)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    for mm in materials:
        me.materials.append(mm)
    ob = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(ob)
    for p in me.polygons:
        p.use_smooth = smooth
    return ob


def blade(d, mats):
    bm = bmesh.new()
    n_st = 32
    L, W, T = d["length"], d["width"], d["thick"]
    rings = []
    for i in range(n_st + 1):
        s = i / n_st
        w = W * (1 - (1 - d["taper"]) * s * .5)
        if s > .68:
            w *= max(0.03, (1 - (s - .68) / .32) ** .78)
        th = T * (1 - .32 * s)
        if s > .82:
            th *= max(0.15, 1 - (s - .82) / .18)
        x_off = d["curve"] * (s ** 1.7) + d["wave"] * math.sin(s * math.pi * 2 * d["waves"]) * math.sin(s * math.pi)
        fz = d["fuller"] if s < .65 else d["fuller"] * max(0.0, 1 - (s - .65) / .12)
        gd = th * (1 - .62 * fz)
        # 14-point cross-section: razor edge -> bevel shoulder -> flat -> fuller rim -> fuller trough
        pts = [
            (w, 0), (w * .82, th * .65), (w * .30, th), (w * .17, gd),
            (-w * .17, gd), (-w * .30, th), (-w * .82, th * .65),
            (-w, 0), (-w * .82, -th * .65), (-w * .30, -th), (-w * .17, -gd),
            (w * .17, -gd), (w * .30, -th), (w * .82, -th * .65),
        ]
        z = .022 + L * s
        rings.append([bm.verts.new((px + x_off, py, z)) for px, py in pts])
    tip_x = d["curve"]
    tip = bm.verts.new((tip_x, 0, .022 + L + .016))
    n = len(rings[0])
    for r in range(len(rings) - 1):
        s = r / n_st
        for k in range(n):
            a, b = rings[r][k], rings[r][(k + 1) % n]
            c, e = rings[r + 1][(k + 1) % n], rings[r + 1][k]
            f = bm.faces.new((a, b, c, e))
            if k in (0, 6, 7, 13):
                f.material_index = 1  # honed cutting edge bevel
            elif k in (3, 10) and s < .68:
                f.material_index = 2  # fuller groove
            else:
                f.material_index = 0  # blade flat
    for k in range(n):
        f = bm.faces.new((rings[-1][k], rings[-1][(k + 1) % n], tip))
        f.material_index = 1 if k in (0, 6, 7, 13) else 0
    bm.faces.new(rings[0][::-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return new_obj("Blade", bm, mats, smooth=False)


def grip(d, mat_leather, mat_metal):
    bm = bmesh.new()
    z0, z1 = -.115, .016
    n_r = 20
    rings = []
    for i in range(n_r + 1):
        s = i / n_r
        z = z0 + (z1 - z0) * s
        belly = 1.0 + .18 * math.sin(s * math.pi)
        rx, ry = .0105 * belly, .0082 * belly
        rings.append([bm.verts.new((rx * math.cos(a), ry * math.sin(a), z))
                      for a in (k * math.tau / 16 for k in range(16))])
    for r in range(n_r):
        for k in range(16):
            bm.faces.new((rings[r][k], rings[r][(k + 1) % 16], rings[r + 1][(k + 1) % 16], rings[r + 1][k]))
    bm.faces.new(rings[0][::-1])
    bm.faces.new(rings[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    core = new_obj("GripCore", bm, [mat_leather])

    # Cross-wrapped leather cord ribs
    bm = bmesh.new()
    n = d["wrap"]
    for i in range(n):
        s = (i + .5) / n
        z = z0 + .007 + (z1 - z0 - .014) * s
        belly = 1.0 + .18 * math.sin(s * math.pi)
        for tilt in (.22, -.22):
            sub = bmesh.new()
            bmesh.ops.create_cone(
                sub, cap_ends=True, segments=16,
                radius1=.0116 * belly, radius2=.0116 * belly, depth=.0055,
                matrix=Matrix.Translation((0, 0, z)) @ Matrix.Rotation(tilt, 4, 'Y') @ Matrix.Diagonal((1, .8, 1, 1)))
            me = bpy.data.meshes.new("t")
            sub.to_mesh(me)
            sub.free()
            bm.from_mesh(me)
            bpy.data.meshes.remove(me)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    wrap = new_obj("GripWrap", bm, [mat_leather])
    return [core, wrap]


def guard(d, mat_m, mat_gem):
    bm = bmesh.new()
    gl = d["guard_len"]
    style = d["guard_style"]
    seg = 20
    rings = []
    for i in range(seg + 1):
        u = i / seg * 2 - 1
        a = abs(u)
        x = u * gl / 2
        if style == "fang":
            z = .02 + .028 * (a ** 1.5)
            h = .011 * (1 - .45 * a)
            w = .013 * (1 - .4 * a)
        elif style == "wing":
            z = .02 + .034 * (a ** 1.8) - .005 * math.sin(a * math.pi)
            h = .009 * (1 - .5 * a)
            w = .012 * (1 - .35 * a)
        elif style == "cross":
            z = .02 + .012 * (a ** 2.2)
            h = .013 * (1 - .2 * a + .25 * (a > .75))
            w = .015 * (1 - .2 * a)
        else:  # kris
            z = .019 - .010 * (a ** 1.6)
            h = .0095 * (1 - .3 * a)
            w = .012 * (1 - .25 * a)
        pts = [(x, -w * .4, z - h), (x, -w, z), (x, -w * .4, z + h),
               (x, w * .4, z + h), (x, w, z), (x, w * .4, z - h)]
        rings.append([bm.verts.new(p) for p in pts])
    for r in range(seg):
        for k in range(6):
            bm.faces.new((rings[r][k], rings[r][(k + 1) % 6], rings[r + 1][(k + 1) % 6], rings[r + 1][k]))
    bm.faces.new(rings[0][::-1])
    bm.faces.new(rings[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    ob = new_obj("Crossguard", bm, [mat_m], smooth=False)

    # Central ricasso bolster + jewel setting
    bm2 = bmesh.new()
    bmesh.ops.create_icosphere(bm2, subdivisions=1, radius=.012,
                               matrix=Matrix.Translation((0, 0, .021)) @ Matrix.Diagonal((1.1, .9, 1.3, 1)))
    gem = new_obj("GuardJewel", bm2, [mat_gem], smooth=False)
    return [ob, gem]


def pommel(d, mat_m, mat_g):
    bm = bmesh.new()
    style = d["pommel_style"]
    z = -.132
    out = []
    if style == "fang":
        bmesh.ops.create_cone(bm, cap_ends=True, segments=14, radius1=.014, radius2=.001, depth=.042,
                              matrix=Matrix.Translation((.004, 0, z - .012)) @ Matrix.Rotation(math.pi + .25, 4, 'Y'))
        out.append(new_obj("Pommel", bm, [mat_m]))
    elif style == "ring":
        for a in range(16):
            t0, t1 = a * math.tau / 16, (a + 1) * math.tau / 16
            sub = bmesh.new()
            bmesh.ops.create_cone(sub, cap_ends=True, segments=8, radius1=.0045, radius2=.0045, depth=.008,
                                  matrix=Matrix.Translation((.013 * math.cos(t0), 0, z - .006 + .013 * math.sin(t0))) @
                                  Matrix.Rotation(t0 + math.pi / 2, 4, 'Y'))
            me = bpy.data.meshes.new("t"); sub.to_mesh(me); sub.free(); bm.from_mesh(me); bpy.data.meshes.remove(me)
        out.append(new_obj("Pommel", bm, [mat_m]))
    else:
        bmesh.ops.create_icosphere(bm, subdivisions=2, radius=.016,
                                   matrix=Matrix.Translation((0, 0, z)) @ Matrix.Diagonal((1.15, .9, 1.2, 1)))
        out.append(new_obj("Pommel", bm, [mat_m], smooth=False))
        bm2 = bmesh.new()
        bmesh.ops.create_icosphere(bm2, subdivisions=1, radius=.010,
                                   matrix=Matrix.Translation((0, 0, z - .014)) @ Matrix.Diagonal((1, 1, 1.35, 1)))
        out.append(new_obj("PommelGem", bm2, [mat_g], smooth=False))

    bm_c = bmesh.new()
    bmesh.ops.create_cone(bm_c, cap_ends=True, segments=16, radius1=.0135, radius2=.0115, depth=.012,
                          matrix=Matrix.Translation((0, 0, -.117)))
    out.append(new_obj("Collar", bm_c, [mat_m]))
    return out


def build(name, d):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    steel = mat(name + "_steel", d["steel"], d["metal"], d["rough"], wear=d["wear"])
    edge = mat(name + "_edge", d["edge"], .9, d["edge_rough"], d["edge_glow"], .35 if d["edge_glow"] else 0., wear="scratch")
    fuller_m = mat(name + "_fuller", d["fuller_col"], .6, .35, d["fuller_glow"], .9 if d["fuller_glow"] else 0.)
    guard_m = mat(name + "_guard", d["guard"], .85, .3, wear="scratch")
    leather = mat(name + "_leather", d["leather"], 0.0, .72, wear="wrap")
    pom = mat(name + "_pommel", d["pommel"], .85, .26, wear="scratch")
    gem = mat(name + "_gem", d["gem"], .3, .1, d["glow"], 1.1 if d["glow"] else 0.)
    parts = [blade(d, [steel, edge, fuller_m])] + guard(d, guard_m, gem) + grip(d, leather, guard_m) + pommel(d, pom, gem)
    root = bpy.data.objects.new(name, None)
    bpy.context.collection.objects.link(root)
    for p in parts:
        p.parent = root
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(SRC, name + ".blend"))
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, name + ".glb"), export_format='GLB',
                              export_yup=True, export_apply=True, export_materials='EXPORT')


for k, v in DESIGNS.items():
    build(k, v)
print("daggers built")
