import bpy, math
from pathlib import Path
from mathutils import Vector
ROOT = Path('/home/juswasif/mel-projects/mel_desktop_build/ashen-spire')

def clear():
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.object.delete(use_global=False)
    for a in list(bpy.data.actions):
        bpy.data.actions.remove(a)

def material(name, color, glow=0):
    m = bpy.data.materials.new(name)
    m.diffuse_color = (*color, 1)
    m.use_nodes = True
    p = m.node_tree.nodes.get('Principled BSDF')
    p.inputs['Base Color'].default_value = (*color, 1)
    p.inputs['Roughness'].default_value = .78
    if glow:
        p.inputs['Emission Color'].default_value = (*color, 1)
        p.inputs['Emission Strength'].default_value = glow
    return m

def attach(o, rig, bone, mat):
    world = o.matrix_world.copy()
    o.parent = rig
    o.matrix_world = world
    o.data.materials.clear()
    o.data.materials.append(mat)
    v = o.vertex_groups.new(name=bone)
    v.add(list(range(len(o.data.vertices))), 1, 'REPLACE')
    o.modifiers.new('Demon skinning', 'ARMATURE').object = rig
    return o

def ellipsoid(name, p, scale, rig, bone, mat):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2, radius=1, location=p)
    o=bpy.context.object; o.name=name; o.scale=scale
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    return attach(o,rig,bone,mat)

def spike(name, a, b, radius, rig, bone, mat):
    a,b=Vector(a),Vector(b);d=b-a
    bpy.ops.mesh.primitive_cone_add(vertices=8, radius1=radius, radius2=.005, depth=d.length, location=(a+b)*.5)
    o=bpy.context.object;o.name=name;o.rotation_euler=d.to_track_quat('Z','Y').to_euler()
    return attach(o,rig,bone,mat)

def curve(name, points, radius, rig, bone, mat):
    for i in range(len(points)-1):
        spike(name,points[i],points[i+1],radius*(1-i/len(points)),rig,bone,mat)

def export(kind, rig):
    bpy.ops.object.select_all(action='DESELECT')
    meshes=[o for o in rig.children_recursive if o.type=='MESH']
    for o in meshes:o.select_set(True)
    bpy.context.view_layer.objects.active=meshes[0]
    bpy.ops.object.join()
    joined=bpy.context.object
    joined.name=kind+'_demon_skin'
    rig.select_set(True)
    bpy.context.view_layer.objects.active=rig
    bpy.ops.export_scene.gltf(filepath=str(ROOT/'assets/models'/f'{kind}.glb'),use_selection=True,export_format='GLB',export_animation_mode='NLA_TRACKS',export_force_sampling=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(ROOT/'assets/source'/f'demon_{kind}.blend'))
    print('DEMON_EXPORTED',kind)

def humanoid(kind):
    clear()
    base = next((ROOT/'assets/packs/universal_base_characters').rglob('Superhero_Male_FullBody.gltf'))
    bpy.ops.import_scene.gltf(filepath=str(base))
    rig=next(o for o in bpy.context.scene.objects if o.type=='ARMATURE')
    rig.name=kind+'_rig'
    bpy.ops.import_scene.gltf(filepath=str(ROOT/'assets/models/kael.glb'))
    source=next(o for o in bpy.context.scene.objects if o.type=='ARMATURE' and o!=rig)
    source_tracks=[(t.name,t.strips[0].action) for t in source.animation_data.nla_tracks if t.strips]
    rig.animation_data_create()
    for label, action in source_tracks:
        track=rig.animation_data.nla_tracks.new();track.name=label
        strip=track.strips.new(label,0,action)
        strip.action_slot=action.slots[0]
    for o in list(source.children_recursive):bpy.data.objects.remove(o,do_unlink=True)
    bpy.data.objects.remove(source,do_unlink=True)
    skin=material(kind+' scorched flesh',{'imp':(.19,.042,.028),'ghoul':(.105,.14,.12),'archer':(.115,.035,.05),'warden':(.12,.045,.025),'vharok':(.065,.022,.035)}[kind])
    horn=material('Charred horn',(.035,.025,.023))
    bone=material('Bone talons',(.42,.32,.20))
    fire=material('Molten ember',(.95,.12,.008),4)
    iron=material('Black iron carapace',(.032,.038,.046))
    for o in list(rig.children_recursive):
        if o.type!='MESH':continue
        if o.name.lower() in ['eyebrows'] or 'Icosphere' in o.name:
            bpy.data.objects.remove(o,do_unlink=True);continue
        o.data.materials.clear();o.data.materials.append(fire if 'eye' in o.name.lower() else skin)
        if len(o.data.vertices)>3000:
            bpy.context.view_layer.objects.active=o
            m=o.modifiers.new('Gameplay topology','DECIMATE');m.ratio=.32
            bpy.ops.object.modifier_apply(modifier=m.name)
    # All additions are weighted to the matching bones, not floating props.
    head=Vector((0,.02,1.68))
    ellipsoid('Angular demonic muzzle',head+Vector((0,-.10,-.005)),(.13,.15,.15),rig,'Head',skin)
    for sign in [-1,1]:
        ellipsoid('Ember eye',(sign*.065,-.212,1.74),(.042,.025,.019),rig,'Head',fire)
        spike('Brow ridge',(sign*.01,-.19,1.79),(sign*.14,-.14,1.78),.035,rig,'Head',horn)
        height=.35 if kind=='imp' else .46 if kind!='vharok' else .72
        curve('Swept crown horn',[(sign*.1,.02,1.79),(sign*.24,.07,1.91),(sign*.28,.12,1.91+height),(sign*.14,.08,2.0+height)],.075,rig,'Head',horn)
        spike('Fang',(sign*.07,-.225,1.63),(sign*.06,-.235,1.55),.025,rig,'Head',bone)
        for j in range(3):
            x=sign*(.77+j*.018)
            spike('Hooked finger talon',(x,.06,1.45),(x+sign*.09,-.10,1.36),.025,rig,'hand_l' if sign==1 else 'hand_r',bone)
        for j in range(3):
            spike('Shoulder spikes',(sign*(.26+j*.04),.04,1.5),(sign*(.34+j*.08),.04,1.7+j*.03),.045,rig,'upperarm_l' if sign==1 else 'upperarm_r',horn)
    for z in [1.14,1.26,1.38]:
        ellipsoid('Glowing sternum fissure',(0,-.152,z),(.024,.012,.05),rig,'spine_03',fire)
    if kind=='imp':
        curve('Barbed tail',[(0,.12,.96),(0,.42,.9),(.18,.65,.96),(.27,.76,1.1)],.055,rig,'pelvis',skin)
        rig.scale*=.78
    if kind=='ghoul':
        ellipsoid('Hunched back',(0,.17,1.36),(.34,.25,.29),rig,'spine_03',skin)
        for sign in [-1,1]:
            ellipsoid('Massive forearm',(sign*.59,.06,1.43),(.24,.13,.15),rig,'lowerarm_l' if sign==1 else 'lowerarm_r',skin)
        rig.scale*=1.25
    if kind=='archer':
        curve('Recurved bone bow',[(-.78,.07,1.02),(-.91,.04,1.2),(-.88,.02,1.46),(-.91,.04,1.72),(-.78,.07,1.91)],.035,rig,'hand_r',bone)
        spike('Bow string',(-.78,.07,1.02),(-.78,.07,1.91),.004,rig,'hand_r',fire)
        ellipsoid('Quiver',(0,.21,1.3),(.09,.09,.33),rig,'spine_03',horn)
    if kind in ['warden','vharok']:
        for sign in [-1,1]:
            ellipsoid('Obsidian chest plate',(sign*.12,-.11,1.36),(.17,.09,.18),rig,'spine_03',iron)
            ellipsoid('Spiked shoulder',(sign*.27,.05,1.49),(.25,.20,.16),rig,'upperarm_l' if sign==1 else 'upperarm_r',iron)
        if kind=='warden':
            spike('Halberd haft',(-.79,.06,.5),(-.79,.06,2.8),.027,rig,'hand_r',horn)
            spike('Halberd spear',(-.79,.06,2.6),(-.79,.06,3.15),.11,rig,'hand_r',bone)
            ellipsoid('Halberd crescent',(-.59,.06,2.62),(.31,.055,.24),rig,'hand_r',iron)
            spike('Molten halberd edge',(-.32,.06,2.4),(-.32,.06,2.83),.04,rig,'hand_r',fire)
        else:
            for sign in [-1,1]:
                curve('Dorsal crown',[(sign*.2,.14,1.5),(sign*.55,.27,1.8),(sign*.68,.30,2.1)],.09,rig,'spine_03',horn)
            ellipsoid('Furnace heart',(0,-.215,1.35),(.075,.025,.095),rig,'spine_03',fire)
        rig.scale*=1.8 if kind=='warden' else 2.05
    export(kind,rig)

def hound():
    clear()
    # The quadruped reuses the CC0 humanoid skeleton and four retargeted leg chains.
    bpy.ops.import_scene.gltf(filepath=str(ROOT/'assets/models/imp.glb'))
    rig=next(o for o in bpy.context.scene.objects if o.type=='ARMATURE')
    rig.scale=(1,1,1)
    for o in list(rig.children_recursive):
        if o.type=='MESH':bpy.data.objects.remove(o,do_unlink=True)
    for t in list(rig.animation_data.nla_tracks):rig.animation_data.nla_tracks.remove(t)
    rig.animation_data.action=None
    bpy.context.view_layer.objects.active=rig
    rig.select_set(True)
    bpy.ops.object.mode_set(mode='EDIT')
    positions={'pelvis':((0,0,.82),(0,-.25,.9)), 'spine_03':((0,-.25,.9),(0,-.55,1.0)), 'Head':((0,-.65,1.04),(0,-.95,1.04))}
    for sign,side in [(1,'l'),(-1,'r')]:
        for front in [True,False]:
            y=-.42 if front else .49
            upper=('upperarm_' if front else 'thigh_')+side
            lower=('lowerarm_' if front else 'calf_')+side
            positions[upper]=((sign*.3,y,.8),(sign*.3,y,.4))
            positions[lower]=((sign*.3,y,.4),(sign*.3,y-.03,.08))
    for name,(a,b) in positions.items():
        eb=rig.data.edit_bones[name];eb.use_connect=False;eb.head=a;eb.tail=b
        if name!='pelvis':eb.parent=rig.data.edit_bones['pelvis']
    bpy.ops.object.mode_set(mode='OBJECT')
    skin=material('Hellhound basalt hide',(.065,.025,.02));fire=material('Hellhound ember',(.95,.13,.005),4);horn=material('Hound talons',(.36,.24,.12))
    ellipsoid('Barrel ribcage',(0,0,.82),(.38,.67,.36),rig,'pelvis',skin)
    ellipsoid('Shoulder mane',(0,-.38,.9),(.46,.37,.4),rig,'spine_03',skin)
    ellipsoid('Demonic canine skull',(0,-.76,1.04),(.28,.31,.25),rig,'Head',skin)
    ellipsoid('Long wolf muzzle',(0,-1.04,.97),(.20,.25,.15),rig,'Head',skin)
    for sign in [-1,1]:
        ellipsoid('Hound ember eye',(sign*.22,-.91,1.12),(.045,.075,.035),rig,'Head',fire)
        curve('Hellhound ram horn',[(sign*.22,-.64,1.19),(sign*.37,-.48,1.45),(sign*.32,-.25,1.5)],.10,rig,'Head',horn)
        for front in [True,False]:
            y=-.42 if front else .49
            chain=('upperarm_' if front else 'thigh_')+('l' if sign==1 else 'r')
            lower=('lowerarm_' if front else 'calf_')+('l' if sign==1 else 'r')
            # Put quadruped joints in their actual rest positions before skinning.
            ellipsoid('Haunch' if not front else 'Foreleg',(sign*.3,y,.56),(.13,.15,.35),rig,chain,skin)
            ellipsoid('Canine shin',(sign*.3,y-.035,.25),(.09,.10,.23),rig,lower,skin)
            for j in range(3):spike('Hound claw',(sign*.3+(j-1)*.055,y-.12,.09),(sign*.3+(j-1)*.055,y-.28,.05),.035,rig,lower,horn)
        spike('Fang',(sign*.12,-1.17,.92),(sign*.12,-1.17,.76),.035,rig,'Head',horn)
    for y in [-.2,.05,.3,.55]:
        spike('Ember dorsal spine',(0,y,1.03),(0,y+.12,1.34),.09,rig,'pelvis',fire)
    curve('Whip tail',[(0,.5,.9),(0,.85,1.02),(0,1.18,1.2)],.07,rig,'pelvis',skin)
    # Rotate around the rest joint pivots with small angles to preserve grounded paws.
    for label,seconds in [('Idle',2.5),('Run',.65),('Attack',.8),('Death',1.3)]:
        rig.animation_data.action=None
        action=bpy.data.actions.new('Hound_'+label);rig.animation_data.action=action
        for i in range(25):
            t=i/24
            for p in rig.pose.bones:p.matrix_basis.identity();p.rotation_mode='XYZ'
            for front in [True,False]:
                for sign,side in [(1,'l'),(-1,'r')]:
                    p=rig.pose.bones[('upperarm_' if front else 'thigh_')+side]
                    p.rotation_euler.y=math.sin(t*math.tau)*sign*(.17 if label=='Run' else .025)
                    p.keyframe_insert('rotation_euler',frame=t*seconds*24)
            p=rig.pose.bones['Head'];p.rotation_euler.x=math.sin(t*math.pi)*(-.35 if label=='Attack' else .025)
            p.keyframe_insert('rotation_euler',frame=t*seconds*24)
            p=rig.pose.bones['pelvis'];p.location.z=-.6*min(t*2,1) if label=='Death' else math.sin(t*math.tau)*(.045 if label=='Run' else .008)
            p.keyframe_insert('location',frame=t*seconds*24)
        tr=rig.animation_data.nla_tracks.new();tr.name=label
        st=tr.strips.new(label,0,action);st.action_slot=action.slots[0]
    rig.animation_data.action=None
    export('hound',rig)

for kind in ['imp','ghoul','archer','warden','vharok']:
    humanoid(kind)
hound()
print('DEMON_ROSTER_COMPLETE')
