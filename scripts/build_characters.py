import bpy, math, pathlib
from mathutils import Vector
from mathutils.kdtree import KDTree
ROOT = pathlib.Path('/home/juswasif/mel-projects/mel_desktop_build/ashen-spire')
OUT = ROOT / 'assets/models'
OUT.mkdir(parents=True, exist_ok=True)
bpy.ops.object.select_all(action='SELECT')
bpy.ops.object.delete(use_global=False)
bpy.ops.import_scene.gltf(filepath=str(next((ROOT/'assets/packs/universal_base_characters').rglob('Superhero_Male_FullBody.gltf'))))
bpy.ops.import_scene.gltf(filepath=str(next((ROOT/'assets/packs/universal_animation_library').rglob('UAL1_Standard.glb'))))
base = bpy.data.objects['Armature']
source = bpy.data.objects['Armature.001']
body = bpy.data.objects['SuperHero_Male']
clips = {'Idle':'Idle_Loop', 'Run':'Sprint_Loop', 'Attack':'Sword_Attack', 'Death':'Death01'}
for obj in list(bpy.data.objects):
    if obj.name in ['Icosphere','Icosphere.001','Mannequin'] or obj == source:
        bpy.data.objects.remove(obj, do_unlink=True)
base.animation_data_clear()
for p in base.pose.bones:
    p.matrix_basis.identity()

def material(name, color, metal=0, emission=0):
    m=bpy.data.materials.new(name);m.diffuse_color=(*color,1);m.use_nodes=True
    s=m.node_tree.nodes.get('Principled BSDF');s.inputs['Base Color'].default_value=(*color,1)
    s.inputs['Metallic'].default_value=metal;s.inputs['Roughness'].default_value=.55
    if emission:
        s.inputs['Emission Color'].default_value=(*color,1);s.inputs['Emission Strength'].default_value=emission
    return m
cloth=material('Obsidian woven leather',(.025,.032,.05))
lining=material('Ash violet lining',(.12,.045,.21))
steel=material('Blackened silver',(.12,.15,.22),.75)
trim=material('Antique silver seams',(.37,.4,.5),.8)
void=material('Shadow armour',(.018,.012,.04),.6)
glow=material('Amethyst soul light',(.47,.06,1),.4,3)
skin=material('Kael skin',(.43,.28,.21))

def bind(obj, rig, bone, mat):
    obj.data.materials.clear();obj.data.materials.append(mat)
    vg=obj.vertex_groups.new(name=bone);vg.add(list(range(len(obj.data.vertices))),1,'REPLACE')
    mod=obj.modifiers.new('Deform with humanoid skeleton','ARMATURE');mod.object=rig
    obj.parent=rig
    return obj

def cube(name,loc,size,rig,bone,mat, bevel=.025):
    bpy.ops.mesh.primitive_cube_add(size=1,location=loc);o=bpy.context.object;o.name=name
    o.scale=size;bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
    if bevel:
        m=o.modifiers.new('Forged edges','BEVEL');m.width=bevel;m.segments=2
        bpy.ops.object.modifier_apply(modifier=m.name)
    return bind(o,rig,bone,mat)

def shell(name,rings,rig,mat, opening=False):
    verts=[];faces=[];n=16
    for z,rx,ry,cy in rings:
        for i in range(n):
            a=2*math.pi*i/n;verts.append((rx*math.cos(a),cy+ry*math.sin(a),z))
    for j in range(len(rings)-1):
        for i in range(n):
            if opening and i in [10,11,12,13]:continue
            faces.append((j*n+i,j*n+(i+1)%n,(j+1)*n+(i+1)%n,(j+1)*n+i))
    mesh=bpy.data.meshes.new(name);mesh.from_pydata(verts,[],faces);mesh.update()
    o=bpy.data.objects.new(name,mesh);bpy.context.collection.objects.link(o);o.data.materials.append(mat)
    kd=KDTree(len(body.data.vertices))
    for v in body.data.vertices:kd.insert(body.matrix_world@v.co,v.index)
    kd.balance()
    for v in mesh.vertices:
        _,idx,_=kd.find(v.co)
        for g in body.data.vertices[idx].groups:
            nameg=body.vertex_groups[g.group].name
            group=o.vertex_groups.get(nameg) or o.vertex_groups.new(name=nameg)
            group.add([v.index],g.weight,'REPLACE')
    mod=o.modifiers.new('Woven thickness','SOLIDIFY');mod.thickness=.012
    mod=o.modifiers.new('Skinning','ARMATURE');mod.object=rig;o.parent=rig
    return o

def cape(rig,mat,name):
    verts=[];faces=[]
    for row in range(7):
        t=row/6
        for col in range(9):
            x=(col/8-.5)*(.43+t*.34);y=.17+t*.12+.035*math.cos(col*math.pi/2);z=1.47-t*1.05
            verts.append((x,y,z))
    for r in range(6):
        for c in range(8):i=r*9+c;faces.append((i,i+1,i+10,i+9))
    mesh=bpy.data.meshes.new(name);mesh.from_pydata(verts,[],faces);mesh.update()
    o=bpy.data.objects.new(name,mesh);bpy.context.collection.objects.link(o)
    bind(o,rig,'spine_03',mat)
    sol=o.modifiers.new('Heavy cloth thickness','SOLIDIFY');sol.thickness=.009
    return o

def equip(rig, knight):
    dark=void if knight else cloth
    cube('Cuirass' if knight else 'Fitted coat chest',(0,.015,1.32),(.43,.29,.34),rig,'spine_03',dark)
    cube('Belt',(0,.02,1.035),(.38,.28,.07),rig,'pelvis',steel)
    cube('Violet belt clasp',(0,-.135,1.04),(.055,.025,.055),rig,'pelvis',glow)
    for side,sign in [('l',1),('r',-1)]:
        cube('Layered pauldron '+side,(sign*.255,.06,1.475),(.19,.27,.14),rig,'upperarm_'+side,steel if knight else cloth)
        cube('Bracer '+side,(sign*.61,.065,1.455),(.18,.115,.12),rig,'lowerarm_'+side,steel)
        cube('Knee guard '+side,(sign*.105,.015,.53),(.14,.17,.18),rig,'calf_'+side,steel)
        cube('Leather boot '+side,(sign*.11,-.025,.13),(.17,.3,.24),rig,'foot_'+side,dark)
        cube('Shoulder inlay '+side,(sign*.255,-.082,1.47),(.12,.014,.022),rig,'upperarm_'+side,glow if knight else trim,.005)
    if knight:
        cube('Great helm',(0,.01,1.695),(.235,.225,.27),rig,'Head',steel)
        cube('Visor darkness',(0,-.11,1.7),(.20,.018,.055),rig,'Head',void,.005)
        for sign in [-1,1]:cube('Soul eye',(sign*.05,-.123,1.708),(.065,.012,.012),rig,'Head',glow,.003)
        cube('Crown crest',(0,.015,1.855),(.035,.20,.09),rig,'Head',trim,.01)
        cape(rig,lining,'Vael split war cape')
        cube('Longsword blade',(-.79,.055,1.08),(.055,.025,.8),rig,'hand_r',trim,.008)
        cube('Longsword crossguard',(-.79,.055,1.49),(.24,.06,.035),rig,'hand_r',steel,.008)
        cube('Longsword grip',(-.79,.055,1.57),(.04,.04,.15),rig,'hand_r',void,.006)
    else:
        shell('Split hooded coat',[(.63,.30,.20,.03),(.9,.24,.17,.02),(1.1,.20,.16,.01)],rig,cloth,True)
        shell('Deep cowl',[(1.52,.15,.15,.02),(1.7,.16,.16,.035),(1.88,.08,.1,.04)],rig,cloth,True)
        cube('Scarf collar',(0,.01,1.53),(.32,.26,.09),rig,'neck_01',lining)
        cape(rig,lining,'Asymmetric scarf fall')
        for sign in [-1,1]:cube('Dagger sheath',(sign*.205,.025,.88),(.065,.08,.27),rig,'pelvis',steel,.01)

original=[base]+list(base.children)
for knight,name in [(False,'kael'),(True,'ser_vael')]:
    if knight:
        rig=base.copy();rig.data=base.data.copy();bpy.context.collection.objects.link(rig)
        rig.animation_data_clear()
        for obj in original[1:]:
            copy=obj.copy();copy.data=obj.data.copy();bpy.context.collection.objects.link(copy);copy.parent=rig
            for mod in copy.modifiers:
                if mod.type=='ARMATURE':mod.object=rig
            if obj==body:copy.data.materials.clear();copy.data.materials.append(void)
    else:
        rig=base;body.data.materials.clear();body.data.materials.append(skin)
    rig.name=name+'_rig';equip(rig,knight)
    rig.animation_data_create()
    for label,source_name in clips.items():
        action=bpy.data.actions[source_name].copy();action.name=name+'_'+label
        rig.animation_data.action=action
        rig.animation_data.action_slot=action.slots[0]
        track=rig.animation_data.nla_tracks.new();track.name=label
        strip=track.strips.new(label,0,action);strip.action_slot=action.slots[0]
    rig.animation_data.action=None
    bpy.ops.object.select_all(action='DESELECT');rig.select_set(True)
    for obj in rig.children:obj.select_set(True)
    bpy.context.view_layer.objects.active=rig
    bpy.ops.export_scene.gltf(filepath=str(OUT/(name+'.glb')),use_selection=True,export_format='GLB',export_animation_mode='NLA_TRACKS',export_nla_strips=True,export_force_sampling=True)
    print('EXPORTED',name,len(rig.children),'pieces')
    rig.hide_set(True)
    for child in rig.children:child.hide_set(True)
SOURCE = ROOT/'assets/source'
SOURCE.mkdir(parents=True, exist_ok=True)
(SOURCE/'.gdignore').touch()
bpy.ops.wm.save_as_mainfile(filepath=str(SOURCE/'characters.blend'))
print('COMPLETE')
