import bpy
import math
from pathlib import Path
from mathutils import Vector
from mathutils.kdtree import KDTree

ROOT = Path('/home/juswasif/mel-projects/mel_desktop_build/ashen-spire')
OUT = ROOT / 'assets/models'
SOURCE = ROOT / 'assets/source'


def material(name, color, metal=0.0, glow=0.0):
    m = bpy.data.materials.new(name)
    m.diffuse_color = (*color, 1)
    m.use_nodes = True
    p = m.node_tree.nodes.get('Principled BSDF')
    p.inputs['Base Color'].default_value = (*color, 1)
    p.inputs['Metallic'].default_value = metal
    p.inputs['Roughness'].default_value = .48 if metal else .86
    if glow:
        p.inputs['Emission Color'].default_value = (*color, 1)
        p.inputs['Emission Strength'].default_value = glow
    return m


def attach(o, bone, mat):
    o.data.materials.clear()
    o.data.materials.append(mat)
    if bone:
        g = o.vertex_groups.new(name=bone)
        g.add(list(range(len(o.data.vertices))), 1, 'REPLACE')
    else:
        for v in o.data.vertices:
            _, idx, _ = body_tree.find(v.co)
            for w in body.data.vertices[idx].groups:
                name = body.vertex_groups[w.group].name
                g = o.vertex_groups.get(name) or o.vertex_groups.new(name=name)
                g.add([v.index], w.weight, 'REPLACE')
    o.parent = rig
    o.modifiers.new('Articulated costume', 'ARMATURE').object = rig
    return o


def mesh(name, verts, faces, bone, mat, smooth=True, thickness=0):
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
    return attach(o, bone, mat)


def tube(name, points, radii, bone, mat, sides=10, flatten=1.0):
    points = [Vector(p) for p in points]
    verts, faces = [], []
    for i, p in enumerate(points):
        tangent = (points[min(i + 1, len(points)-1)] - points[max(0, i-1)]).normalized()
        u = tangent.cross(Vector((0, 1, 0)))
        if u.length < .01:
            u = tangent.cross(Vector((1, 0, 0)))
        u.normalize()
        v = tangent.cross(u).normalized()
        radius = radii[i] if isinstance(radii, list) else radii
        for j in range(sides):
            a = j * math.tau / sides
            verts.append(p + radius * (math.cos(a)*u + math.sin(a)*v*flatten))
    for i in range(len(points)-1):
        for j in range(sides):
            a = i*sides+j
            faces.append((a, i*sides+(j+1)%sides, (i+1)*sides+(j+1)%sides, a+sides))
    faces += [tuple(reversed(range(sides))), tuple((len(points)-1)*sides+j for j in range(sides))]
    return mesh(name, verts, faces, bone, mat)


def loft(name, rings, bone, mat, n=24, gap=False, cx=0, smooth=True):
    verts, faces = [], []
    for row, (z, rx, ry, cy) in enumerate(rings):
        for j in range(n):
            a = (-.58 + j/(n-1)*(math.pi+1.16)) if gap else j*math.tau/n
            y = cy + ry*math.sin(a)
            if not gap and y < cy:
                y -= .014 * (1-abs(math.cos(a)))
            verts.append((cx+rx*math.cos(a), y, z))
    for row in range(len(rings)-1):
        for j in range(n-1 if gap else n):
            k = (j+1)%n
            faces.append((row*n+j, row*n+k, (row+1)*n+k, (row+1)*n+j))
    return mesh(name, verts, faces, bone, mat, smooth, .008 if gap else 0)


def plate(name, outline, depth, bone, mat):
    verts = [(x,y,z) for x,y,z in outline] + [(x,y+depth,z) for x,y,z in outline]
    center = Vector((0,0,0))
    for p in outline:
        center += Vector(p)/len(outline)
    center.y -= .035
    verts.append(center)
    n = len(outline)
    faces = [(2*n,i,(i+1)%n) for i in range(n)]
    faces += [(i, i+n, (i+1)%n+n, (i+1)%n) for i in range(n)]
    faces.append(tuple(range(n,2*n)))
    return mesh(name, verts, faces, bone, mat, False)


def blade(name, x, y, base, length, width, bone, mat):
    rings = [(base,width*.65),(base+length*.12,width),(base+length*.78,width*.62),(base+length,0)]
    verts = []
    for z,w in rings:
        verts += [(x-w,y,z),(x,y-.018,z),(x+w,y,z),(x,y+.018,z)]
    faces = []
    for row in range(3):
        for i in range(4):
            faces.append((row*4+i,row*4+(i+1)%4,(row+1)*4+(i+1)%4,(row+1)*4+i))
    return mesh(name, verts, faces, bone, mat, False)


def cloth(name, top, bottom, width, bone, mat, split=True):
    verts, faces = [], []
    rows, cols = 13, 17
    for r in range(rows):
        t = r/(rows-1)
        for c in range(cols):
            u = c/(cols-1)
            x = (u-.5)*width*(.7+.3*t)
            y = .175 + .18*t + math.sin(u*math.tau*3.5+t*1.7)*(.014+.024*t)
            z = top + (bottom-top)*t
            if r == rows-1:
                z += .07*(c%3) + (.17 if split and 6 <= c <= 10 else 0)
            verts.append((x,y,z))
    for r in range(rows-1):
        for c in range(cols-1):
            i = r*cols+c
            faces.append((i,i+1,i+cols+1,i+cols))
    return mesh(name, verts, faces, bone, mat, True, .006)


def horn(name, side, base, height, bone='Head', radius=.065):
    x,y,z = base
    if current_kind in ['imp','ghoul','archer']:
        height *= {'imp':.70,'ghoul':.53,'archer':.65}[current_kind]
    pts = [Vector(p) for p in [(side*x,y,z),(side*(x+.09),y+.025,z+height*.15),
           (side*(x+.16),y+.11,z+height*.45),(side*(x+.13),y+.14,z+height*.76),
           (side*(x+.04),y+.06,z+height*.95),(side*(x-.035),y-.04,z+height)]]
    samples, radii = [], []
    for i in range(len(pts)-1):
        p0,p1,p2,p3=pts[max(0,i-1)],pts[i],pts[i+1],pts[min(len(pts)-1,i+2)]
        for step in range(4):
            t=step/4
            samples.append(.5*((2*p1)+(-p0+p2)*t+(2*p0-5*p1+4*p2-p3)*t*t+(-p0+3*p1-3*p2+p3)*t*t*t))
            radii.append(radius*(1-(i+t)/(len(pts)-1))**.8+.001)
    samples.append(pts[-1]);radii.append(.001)
    tube(name, samples, radii, bone, horn_mat, 12)
    for t in [0,1,2]:
        p = pts[t].lerp(pts[t+1], .4)
        q = pts[t].lerp(pts[t+1], .49)
        tube(name+' growth ridge', [p,q], [radius*(1-t*.2)*1.03]*2, bone, horn_mat, 10)


def fissure(name, points, bone='spine_03'):
    tube(name, points, [.007]*(len(points)-1)+[.002], bone, fire, 5)


def boots(knight=False):
    for s, side in [(1,'l'),(-1,'r')]:
        x=s*.12
        loft('Tapered sabaton' if knight else 'Fitted leather boot',
             [(.025,.052,.13,-.025),(.065,.061,.145,-.025),(.12,.06,.1,.025),(.21,.062,.065,.07)],
             'foot_'+side, iron if knight else leather, 20,cx=x)
        loft('Articulated greave' if knight else 'Fitted boot shaft',
             [(.15,.064,.075,.07),(.27,.068,.082,.07),(.41,.078,.083,.052)],
             'calf_'+side, iron if knight else leather, 20,cx=x)
        for z in ([.23,.31,.4] if knight else [.24,.37]):
            loft('Greave rim' if knight else 'Boot strap',[(z,.073,.087,.06),(z+.015,.073,.087,.06)],'calf_'+side,edge if knight else strap,16,cx=x)
        if knight:
            plate('Pointed knee couter',[(x-.08,-.055,.58),(x+.08,-.055,.58),(x+.065,-.085,.5),(x,-.11,.455),(x-.065,-.085,.5)],.045,'calf_'+side,iron)


def armour(knight=False, demon=False):
    loft('Anatomical breastplate' if knight or demon else 'Tailored hunter coat',
         [(1.02,.18,.155,.025),(1.13,.17,.17,.015),(1.29,.22,.18,.01),(1.43,.235,.18,.025),(1.51,.15,.14,.025)],
         'spine_03' if knight or demon else None, iron if knight or demon else leather)
    for s,side in [(1,'l'),(-1,'r')]:
        bone='upperarm_'+side
        tube('Gambeson sleeve',[(s*.22,.065,1.455),(s*.34,.07,1.456),(s*.46,.073,1.456)], [.105,.09,.07],bone,cloth_mat,16)
        tube('Tapered vambrace',[(s*.51,.07,1.456),(s*.58,.07,1.456),(s*.68,.065,1.456)], [.084,.08,.055],'lowerarm_'+side,iron,16)
        tube('Gloved hand',[(s*.70,.065,1.456),(s*.76,.065,1.456),(s*.795,.065,1.456)], [.052,.048,.035],'hand_'+side,leather,12)
        if knight or demon:
            for layer in range(3):
                x=s*(.25+layer*.045)
                loft('Overlapping pointed pauldron',[(1.42-layer*.025,.115,.14,.055),(1.49-layer*.025,.13,.15,.055),(1.56-layer*.025,.045,.065,.055)],bone,iron,16,cx=x,smooth=False)
            plate('Swept gothic pectoral flange',[(s*.015,-.193,1.44),(s*.18,-.163,1.46),(s*.21,-.155,1.37),(s*.12,-.195,1.33),(s*.025,-.208,1.355)],.015,'spine_03',iron)
            tube('Engraved breastplate border',[(s*.02,-.198,1.45),(s*.175,-.169,1.46),(s*.20,-.163,1.37),(s*.12,-.205,1.33),(s*.025,-.216,1.355)],.004,'spine_03',edge,6)
            for j in range(3):
                tube('Breastplate fluted engraving',[(s*(.05+j*.035),-.205+j*.007,1.40),(s*(.07+j*.035),-.205+j*.007,1.365)],.0025,'spine_03',edge,5)
            tube('Pauldron rolled silver rim',[(s*.20,-.08,1.55),(s*.29,-.103,1.54),(s*.36,-.075,1.49)],.006,'clavicle_'+side,edge,8)
        else:
            loft('Leather shoulder mantle',[(1.42,.12,.13,.06),(1.5,.12,.14,.055),(1.53,.05,.08,.055)],bone,leather,20,cx=s*.26)
            for z in [1.04,1.09]:
                tube('Coat silver fastener',[(s*.04,-.16,z),(s*.07,-.16,z)],.008,'pelvis',edge,8)
    loft('Wide layered sword belt',[(1.015,.205,.178,.02),(1.07,.205,.178,.02)],'pelvis',strap)
    plate('Silver belt seal',[(-.028,-.17,1.065),(.028,-.17,1.065),(.034,-.18,1.025),(0,-.195,1.0),(-.034,-.18,1.025)],.016,'pelvis',edge)
    if knight or demon:
        for z,rx in [(1.10,.185),(1.18,.19),(1.25,.20)]:
            loft('Laminated fauld',[(z-.045,rx,.178,.02),(z,rx+.01,.182,.02)],'spine_01',iron,20)
        for s,side in [(1,'l'),(-1,'r')]:
            for j in range(3):
                z=.98-j*.09
                plate('Laminated thigh tasset',[(s*.025,-.17,z),(s*.19,-.14,z),(s*.21,-.15,z-.09),(s*.05,-.18,z-.11)],.025,'thigh_'+side,iron)
    else:
        loft('Split long hunter coat tails',[(.50,.34,.235,.05),(.7,.30,.21,.035),(.95,.235,.18,.025),(1.09,.19,.175,.02)],None,leather,32,True)
        for s in [-1,1]:
            tube('Coat piped seam',[(s*.29,-.09,.51),(s*.245,-.083,.72),(s*.195,-.071,.97)],.008,None,edge,6)
            tube('Cross chest leather harness',[(s*.17,-.145,1.45),(s*.1,-.195,1.28),(s*.06,-.163,1.10)],.019,'spine_03',strap,8,.3)


def hood():
    hair_mat=material('Kael raven hair',(.012,.01,.016))
    loft('Kael hairline cap',[(1.74,.098,.118,.0),(1.80,.105,.126,.005),(1.865,.088,.108,.015),(1.9,.03,.05,.025)],'Head',hair_mat,28)
    loft('Kael swept fringe',[(1.77,.1,.05,-.1),(1.82,.1,.055,-.108)],'Head',hair_mat,20,True)
    for s in [-1,1]:
        tube('Kael side lock',[(s*.098,-.05,1.78),(s*.108,-.04,1.70),(s*.1,-.015,1.63)],[.026,.022,.004],'Head',hair_mat,8)
    tube('Kael nape hair',[(-.07,.09,1.72),(0,.12,1.66),(.07,.09,1.72)],.03,'Head',hair_mat,8)
    loft('Deep sewn hunter hood',[(1.54,.125,.15,.01),(1.65,.15,.165,.015),(1.78,.15,.16,.022),(1.86,.11,.12,.03),(1.89,.035,.06,.035)],'Head',leather,32,True)
    for s in [-1,1]:
        tube('Hood rolled front seam',[(s*.11,-.075,1.55),(s*.13,-.085,1.67),(s*.13,-.083,1.78),(s*.09,-.061,1.86),(0,-.012,1.9)],.009,'Head',strap,8)
    loft('Wrapped high scarf',[(1.51,.13,.155,.005),(1.58,.14,.17,.0),(1.635,.115,.16,.0)],'Head',lining,32)
    for z in [1.535,1.57,1.605]:
        tube('Scarf fold',[(-.1,-.10,z),(0,-.174,z-.01),(.1,-.1,z+.006)],.006,'Head',cloth_mat,10)
    cloth('Folded hunter shoulder cape',1.51,.68,.56,'spine_03',cloth_mat,True)


def sword(name, x, y, bone, flaming=False):
    tube(name+' leather grip',[(x,y,1.36),(x,y,1.58)],.028,bone,strap,12)
    tube(name+' swept crossguard',[(x-.21,y,1.68),(x-.12,y,1.61),(x,y,1.60),(x+.12,y,1.61),(x+.21,y,1.68)], [.014,.024,.028,.024,.014],bone,edge,12)
    blade(name+' diamond edged blade',x,y,1.63,1.1 if flaming else .95,.1 if flaming else .06,bone,edge)
    blade(name+' luminous fuller',x,y-.02,1.68,.9 if flaming else .78,.012,bone,fire if flaming else violet)
    tube(name+' pommel',[(x,y,1.31),(x,y,1.37)],[.035,.025],bone,edge,12)
    if flaming:
        for s in [-1,1]:
            for i in range(5):
                z=1.72+i*.17
                tube('Tongue of greatsword flame',[(x+s*.06,y,z),(x+s*.15,y-.01,z+.11),(x+s*.1,y,z+.26)], [.029,.022,.001],bone,fire,7)


def helmet(demon=False):
    loft('Visored gothic helm',[(1.58,.09,.11,.015),(1.63,.122,.125,.018),(1.75,.125,.135,.02),(1.83,.087,.11,.025),(1.89,.025,.045,.035)],'Head',iron,24)
    plate('Pointed knight visor',[(-.116,-.079,1.748),(-.06,-.144,1.755),(0,-.165,1.747),(.06,-.144,1.755),(.116,-.079,1.748),(.09,-.1,1.65),(0,-.164,1.59),(-.09,-.1,1.65)],.015,'Head',edge)
    for s in [-1,1]:
        tube('Glowing violet eye slit',[(s*.018,-.169,1.742),(s*.087,-.132,1.75)],.009,'Head',violet,8)
        for j in range(3):
            tube('Visor breathing slit',[(s*(.025+j*.02),-.165+j*.009,1.69),(s*(.025+j*.02),-.16+j*.009,1.662)],.003,'Head',void,5)
    plate('Swept helm crest',[(0,-.04,1.85),(0,.05,1.96),(0,.16,1.82),(0,.12,1.65)],.012,'Head',edge)


def demon_face(kind):
    loft('Carved demonic skull',[(1.57,.07,.09,-.015),(1.65,.115,.13,-.035),(1.75,.12,.12,.0),(1.82,.08,.1,.025)],'Head',hide,20)
    plate('Predatory bone face mask',[(-.1,-.11,1.77),(0,-.165,1.8),(.1,-.11,1.77),(.105,-.16,1.66),(0,-.215,1.595),(-.105,-.16,1.66)],.025,'Head',horn_mat)
    for s in [-1,1]:
        tube('Furnace eye slit',[(s*.025,-.181,1.739),(s*.085,-.148,1.758)],.014,'Head',fire,8)
        horn('Curved ridged crown horn',s,(.087,.02,1.78),.32 if kind=='imp' else .46 if kind!='vharok' else .6)
        tube('Swept cheek tusk',[(s*.085,-.15,1.65),(s*.105,-.21,1.60),(s*.07,-.23,1.69)], [.025,.016,.001],'Head',bone_mat,10)
    for j in range(5):
        x=(j-2)*.026
        tube('Jagged exposed tooth',[(x,-.195,1.65),(x,-.215,1.61)], [.009,.001],'Head',bone_mat,6)


def demon_details(kind):
    armour(True,True)
    boots(True)
    demon_face(kind)
    for s,side in [(1,'l'),(-1,'r')]:
        horn('Swept shoulder antler',s,(.29,.08,1.52),.26,'upperarm_'+side,.045)
        for j in range(3):
            x=s*(.76+j*.02)
            tube('Curved hooked talon',[(x,.01,1.43),(x+s*.045,-.055,1.39),(x+s*.025,-.085,1.34)],[.016,.012,.001],'hand_'+side,bone_mat,8)
        fissure('Shoulder molten fissure',[(s*.26,-.085,1.53),(s*.31,-.102,1.49),(s*.29,-.11,1.45)],'upperarm_'+side)
    for s in [-1,1]:
        fissure('Branching ember breastplate seam',[(s*.025,-.213,1.44),(s*.06,-.225,1.38),(s*.05,-.234,1.34),(s*.12,-.225,1.29)])
    if kind=='imp':
        cloth('Imp torn loincloth',1.0,.65,.35,'pelvis',cloth_mat)
        tube('Devil hooked tail',[(0,.13,.96),(0,.42,.87),(.20,.65,.94),(.32,.69,1.10),(.26,.63,1.2)], [.045,.035,.025,.018,.001],'pelvis',hide,12)
        for s in [-1,1]:
            for j in range(3):
                horn('Imp back barb',s,(.1+j*.065,.16,1.4-j*.06),.20,'spine_03',.035)
    elif kind=='ghoul':
        loft('Ghoul hunched carapace',[(1.15,.25,.18,.08),(1.4,.30,.25,.11),(1.58,.20,.16,.08)],'spine_03',hide,24)
        cloth('Ghoul shredded burial shroud',1.25,.38,.7,'pelvis',cloth_mat)
        for s,side in [(1,'l'),(-1,'r')]:
            tube('Overgrown ghoul forearm',[(s*.48,.07,1.456),(s*.58,.07,1.456),(s*.7,.065,1.456)], [.11,.14,.085],'lowerarm_'+side,hide,16)
            for j in range(5):
                x=s*(.51+j*.033)
                tube('Ghoul ritual wrapping',[(x,-.04,1.40),(x,-.08,1.46),(x,-.04,1.53)],.012,'lowerarm_'+side,strap,8)
            for j in range(3):
                horn('Ghoul dorsal bone',s,(.08+j*.07,.21,1.47),.25-j*.035,'spine_03',.045)
    elif kind=='archer':
        cloth('Cinder archer scorched robes',1.47,.37,.69,'spine_03',cloth_mat)
        loft('Ashen ritual hood',[(1.55,.15,.16,.04),(1.76,.18,.18,.05),(1.9,.12,.13,.05)],'Head',cloth_mat,28,True)
        loft('Archer split robe',[(.35,.29,.22,.05),(.65,.26,.21,.04),(1.04,.2,.18,.03)],None,cloth_mat,24,True)
        pts=[(-.76,.065,.90),(-.91,.065,1.01),(-.98,.065,1.26),(-.84,.065,1.46),(-.98,.065,1.66),(-.91,.065,1.91),(-.76,.065,2.02)]
        tube('Carved recurved war bow',pts,[.014,.027,.034,.04,.034,.027,.014],'hand_r',horn_mat,12)
        tube('Taut ember bowstring',[pts[0],(-.77,.065,1.46),pts[-1]],.003,'hand_r',edge,6)
        for z in [1.04,1.84]:
            fissure('Bow ember inlay',[(-.91,.03,z),(-.96,.03,z+.09),(-.92,.03,z+.17)],'hand_r')
        tube('Leather arrow quiver',[(.12,.23,1.1),(.12,.24,1.52)],.075,'spine_03',strap,16)
        for j in range(4):
            x=.07+j*.027
            tube('Quiver arrow shaft',[(x,.24,1.43),(x,.25,1.74)],.004,'spine_03',edge,6)
            blade('Arrow fletching',x,.25,1.65,.10,.018,'spine_03',cloth_mat)
    elif kind=='warden':
        cloth('Warden executioner tabard',1.43,.40,.75,'spine_03',cloth_mat)
        x,y=-.76,.065
        tube('Iron bound halberd haft',[(x,y,.35),(x,y,2.55)],.025,'hand_r',strap,12)
        for z in [.5,.9,1.25,1.7,2.05,2.39]:
            tube('Halberd iron collar',[(x,y,z),(x,y,z+.04)],.034,'hand_r',edge,12)
        blade('Halberd spear point',x,y,2.52,.48,.085,'hand_r',edge)
        plate('Halberd sharpened crescent',[(x+.015,y-.025,2.68),(x+.23,y-.025,2.82),(x+.39,y-.025,2.76),(x+.35,y-.025,2.46),(x+.18,y-.025,2.26),(x+.22,y-.025,2.52),(x+.02,y-.025,2.51)],.045,'hand_r',iron)
        tube('Halberd honed cutting edge',[(x+.23,y-.027,2.82),(x+.39,y-.027,2.76),(x+.35,y-.027,2.46),(x+.18,y-.027,2.26)],[.012]*4,'hand_r',edge,6)
        blade('Halberd back hook',x-.14,y,2.43,.23,.045,'hand_r',edge)
    elif kind=='vharok':
        cloth('Vharok royal tattered mantle',1.55,.25,.96,'spine_03',lining)
        loft('Ember king crown circlet',[(1.79,.14,.145,.02),(1.85,.14,.145,.02)],'Head',edge,24)
        for j in range(7):
            a=j*math.tau/7
            x,y=.14*math.cos(a),.02+.145*math.sin(a)
            tube('Flame crown tine',[(x,y,1.83),(x*1.12,y*1.1,1.94),(x*.9,y,2.05+(.07 if j%2==0 else 0))],[.022,.015,.001],'Head',edge,8)
        plate('Furnace heart setting',[(-.045,-.226,1.4),(0,-.255,1.46),(.045,-.226,1.4),(0,-.255,1.29)],.02,'spine_03',fire)
        sword('Vharok flaming greatsword',-.76,.065,'hand_r',True)


def hound_body():
    tube('Armoured hellhound ribcage',[(0,.6,.8),(0,.35,.85),(0,0,.9),(0,-.36,.92)], [.20,.31,.34,.3],'pelvis',hide,24,1.1)
    tube('Wolf neck mane',[(0,-.3,.9),(0,-.51,1.0),(0,-.70,1.06)],[.34,.29,.20],'spine_03',horn_mat,20)
    tube('Predatory wolf skull',[(0,-.59,1.09),(0,-.79,1.12),(0,-.98,1.04),(0,-1.25,.98)],[.20,.25,.19,.11],'Head',hide,20,.85)
    tube('Armoured lower jaw',[(0,-.83,.91),(0,-1.08,.86),(0,-1.27,.9)],[.15,.12,.08],'Head',horn_mat,14,.55)
    for s in [-1,1]:
        tube('Hellhound burning eye',[(s*.19,-.79,1.19),(s*.19,-.94,1.13)],.026,'Head',fire,10)
        horn('Curled ram horn',s,(.18,-.57,1.19),.38,'Head',.085)
        for front in [True,False]:
            y=-.42 if front else .49
            side='l' if s==1 else 'r'
            upper=('upperarm_' if front else 'thigh_')+side
            lower=('lowerarm_' if front else 'calf_')+side
            tube('Muscular digitigrade leg',[(s*.3,y,.84),(s*.33,y+.05,.55),(s*.3,y,.4)], [.14,.11,.075],upper,hide,16)
            tube('Tapered hound shin',[(s*.3,y,.4),(s*.3,y+.035,.2),(s*.3,y-.08,.08)],[.08,.06,.08],lower,horn_mat,14)
            for j in range(3):
                x=s*.3+(j-1)*.06
                tube('Curved wolf claw',[(x,y-.08,.1),(x,y-.21,.07),(x,y-.27,.04)],[.035,.026,.001],lower,bone_mat,8)
        for j in range(4):
            y=-.12+j*.18
            horn('Raked hellhound mane barb',s,(.12,y,1.12),.23,'pelvis',.06)
        for j in range(4):
            y=-.93-j*.07
            tube('Hellhound saber tooth',[(s*(.14-j*.01),y,.97),(s*(.14-j*.01),y,.85)],[.018,.001],'Head',bone_mat,7)
        for j in range(3):
            y=.02+j*.17
            fissure('Hound ember rib',[(s*.22,y,1.08),(s*.32,y+.02,.94),(s*.30,y+.03,.82)],'pelvis')
    tube('Barbed hunting tail',[(0,.55,.89),(0,.85,.91),(.1,1.12,1.02),(.22,1.3,1.22)], [.065,.05,.03,.001],'pelvis',hide,12)


def signature_details(kind):
    if kind=='kael':
        for s,side in [(1,'l'),(-1,'r')]:
            plate('High hunter coat lapel',[(s*.055,-.13,1.51),(s*.155,-.13,1.48),(s*.15,-.185,1.35),(s*.075,-.198,1.25)],.01,'spine_03',cloth_mat)
            tube('Lapel saddle stitch',[(s*.06,-.14,1.50),(s*.115,-.17,1.40),(s*.08,-.21,1.28)],.003,'spine_03',edge,6)
            for j in range(5):
                x=s*(.53+j*.026)
                tube('Bracer strapped articulation',[(x,-.007,1.42),(x,-.023,1.46),(x,-.007,1.50)],.008,'lowerarm_'+side,strap,8)
            for z in [.30,.35,.4]:
                tube('Boot front lacing',[(s*.12-.025,-.027,z),(s*.12+.025,-.027,z+.025)],.003,'calf_'+side,edge,5)
            tube('Hood forward brow',[(-.13,-.077,1.77),(-.095,-.127,1.82),(0,-.15,1.84),(.095,-.127,1.82),(.13,-.077,1.77)],.012,'Head',leather,12)
        for j in range(5):
            z=1.12+j*.055
            tube('Antique coat button',[(.015,-.19,z),(.015,-.198,z)],[.007,.006],'spine_03',edge,8)
    elif kind=='ser_vael':
        loft('Layered gorget',[(1.49,.13,.12,.025),(1.54,.125,.13,.02),(1.58,.11,.12,.02)],'neck_01',iron,24)
        plate('Gothic sternum ridge',[(-.025,-.20,1.45),(0,-.232,1.49),(.025,-.20,1.45),(.017,-.228,1.32),(0,-.24,1.25),(-.017,-.228,1.32)],.012,'spine_03',iron)
        for s,side in [(1,'l'),(-1,'r')]:
            tube('Cloak silver chain',[(s*.13,-.15,1.51),(s*.06,-.184,1.48),(0,-.19,1.475)],.006,'spine_03',edge,8)
            for j in range(2):
                x=s*(.24+j*.065)
                plate('Knight high shoulder lame',[(x-s*.08,-.09,1.55),(x,-.13,1.59),(x+s*.07,-.09,1.55),(x+s*.07,.1,1.54),(x-s*.08,.1,1.54)],.012,'clavicle_'+side,iron)
    elif kind=='imp':
        for s in [-1,1]:
            plate('Imp serrated bat ear',[(s*.095,-.015,1.77),(s*.29,.03,1.91),(s*.235,-.02,1.72),(s*.12,-.06,1.68)],.013,'Head',hide)
        plate('Imp cruel jaw',[(-.09,-.16,1.65),(0,-.25,1.63),(.09,-.16,1.65),(.04,-.19,1.53),(-.04,-.19,1.53)],.02,'Head',horn_mat)
    elif kind=='ghoul':
        for s in [-1,1]:
            tube('Ghoul lower mandible',[(s*.1,-.12,1.64),(s*.14,-.21,1.52),(s*.08,-.25,1.48)],[.045,.04,.02],'Head',horn_mat,12)
            for j in range(4):
                z=1.2+j*.07
                tube('Exposed ghoul rib',[(s*.06,-.19,z),(s*.18,-.16,z+.01),(s*.25,-.06,z+.04)],.015,'spine_03',bone_mat,9)
    elif kind in ['warden','vharok']:
        for s,side in [(1,'l'),(-1,'r')]:
            for j in range(3):
                x=s*(.24+j*.06)
                plate('Warlord serrated shoulder wing',[(x-s*.07,-.11,1.55),(x,-.13,1.68-j*.02),(x+s*.1,-.1,1.64-j*.04),(x+s*.09,.16,1.59-j*.04),(x-s*.07,.14,1.53)],.025,'clavicle_'+side,iron)
                horn('Warlord swept mantle horn',s,(.26+j*.07,.04,1.59),.32-j*.055,'clavicle_'+side,.05-j*.008)
            for j in range(4):
                x=s*(.05+j*.035)
                tube('Chestplate rivet',[(x,-.182+j*.004,1.46),(x,-.192+j*.004,1.46)],.006,'spine_03',edge,8)
            for z in [.60,.65,.7]:
                loft('Warlord leg binding',[(z,.095,.11,.035),(z+.018,.095,.11,.035)],'thigh_'+side,strap,16,cx=s*.12)
        if kind=='vharok':
            for s in [-1,1]:
                tube('Royal jaw spike',[(s*.085,-.17,1.62),(s*.16,-.21,1.48),(s*.13,-.24,1.42)],[.035,.02,.001],'Head',horn_mat,10)
    elif kind=='hound':
        for s in [-1,1]:
            plate('Fierce swept canine ear',[(s*.13,-.62,1.24),(s*.23,-.48,1.52),(s*.31,-.56,1.24)],.025,'Head',horn_mat)
            for j in range(5):
                y=-.4+j*.16
                plate('Interlocking dorsal hound armour',[(s*.04,y-.11,1.2),(s*.26,y-.06,1.11),(s*.31,y+.09,.98),(s*.14,y+.11,1.17)],.018,'pelvis',iron)


def build(kind):
    global rig, body, body_tree, leather, cloth_mat, lining, strap, iron, edge, void, violet, fire, horn_mat, hide, bone_mat, current_kind
    current_kind=kind
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.object.delete(use_global=False)
    for a in list(bpy.data.actions):
        bpy.data.actions.remove(a)
    bpy.ops.import_scene.gltf(filepath=str(SOURCE/'upgrade_inputs'/(kind+'.glb')))
    rig=next(o for o in bpy.context.scene.objects if o.type=='ARMATURE')
    rig.animation_data.action=None
    for t in rig.animation_data.nla_tracks:
        t.mute=True
    for p in rig.pose.bones:
        p.matrix_basis.identity()
    scale=rig.scale.copy()
    rig.scale=(1,1,1)
    bpy.context.view_layer.update()
    old=list(rig.children_recursive)
    body=next((o for o in old if o.name.startswith('SuperHero_Male')),None)
    if kind not in ['kael','ser_vael','hound']:
        bpy.ops.import_scene.gltf(filepath=str(next((ROOT/'assets/packs/universal_base_characters').rglob('Superhero_Male_FullBody.gltf'))))
        base=next(o for o in bpy.context.scene.objects if o.type=='ARMATURE' and o!=rig)
        body=next(o for o in base.children_recursive if o.name.startswith('SuperHero_Male'))
        body.parent=rig
        for mod in body.modifiers:
            if mod.type=='ARMATURE':mod.object=rig
        for o in list(base.children_recursive):
            if o!=body:bpy.data.objects.remove(o,do_unlink=True)
        bpy.data.objects.remove(base,do_unlink=True)
    for o in old:
        keep_face = kind=='kael' and o.name in ['Eyes','Eyebrows']
        if o!=body and o.type=='MESH' and not keep_face:
            bpy.data.objects.remove(o,do_unlink=True)
    leather=material('Hunter midnight leather',(.012,.018,.026))
    cloth_mat=material('Ash woven black cloth',(.018,.022,.027))
    lining=material('Desaturated wine violet lining',(.055,.019,.038))
    strap=material('Worn oxblood straps',(.048,.03,.022))
    iron=material('Layered blackened gothic iron',(.032,.045,.055),.6)
    edge=material('Worn engraved silver edges',(.13,.16,.18),.65)
    void=material('Visor darkness',(.006,.008,.013))
    violet=material('Violet soul light',(.23,.035,.55),.15,1.6)
    fire=material('Living ember cracks',(.8,.065,.006),.15,1.7)
    horn_mat=material('Ridged scorched horn',(.055,.037,.027),.05)
    hide=material('Scarred basalt hide', {'imp':(.16,.045,.027),'ghoul':(.08,.095,.07),'archer':(.08,.04,.032)}.get(kind,(.07,.034,.025)))
    bone_mat=material('Aged ivory claws',(.34,.26,.15),.1)
    if body:
        body_tree=KDTree(len(body.data.vertices))
        for v in body.data.vertices:body_tree.insert(v.co,v.index)
        body_tree.balance()
        body.data.materials.clear()
        body.data.materials.append(leather if kind in ['kael','ser_vael'] else hide)
        skin=material('Kael face and fingertips',(.32,.19,.125))
        body.data.materials.append(skin)
        if kind=='kael':
            head=body.vertex_groups.get('Head')
            for poly in body.data.polygons:
                if all(any(w.group==head.index and w.weight>.55 for w in body.data.vertices[i].groups) for i in poly.vertices):
                    poly.material_index=1
        bpy.context.view_layer.objects.active=body
        dec=body.modifiers.new('Deformable game topology','DECIMATE')
        dec.ratio=.4
        bpy.ops.object.modifier_apply(modifier=dec.name)
        for poly in body.data.polygons:poly.use_smooth=True
        body_tree=KDTree(len(body.data.vertices))
        for v in body.data.vertices:body_tree.insert(v.co,v.index)
        body_tree.balance()
    if kind=='kael':
        armour()
        boots()
        hood()
    elif kind=='ser_vael':
        armour(True)
        boots(True)
        helmet()
        cloth('Flowing tattered knight cape',1.52,.24,.85,'spine_03',lining)
        sword('Vael silver longsword',-.76,.065,'hand_r')
        for s in [-1,1]:
            tube('Violet pauldron engraving',[(s*.23,-.092,1.55),(s*.29,-.11,1.5),(s*.33,-.09,1.46)],.006,'upperarm_'+('l' if s==1 else 'r'),violet,7)
    elif kind=='hound':
        hound_body()
    else:
        demon_details(kind)
    signature_details(kind)
    # A single skinned surface per character keeps costume detail from multiplying draw calls.
    for o in bpy.context.scene.objects:o.select_set(False)
    meshes=[o for o in rig.children_recursive if o.type=='MESH']
    for o in meshes:o.select_set(True)
    bpy.context.view_layer.objects.active=meshes[0]
    bpy.ops.object.join()
    joined=bpy.context.object
    joined.name=kind+'_dark_fantasy_costume'
    for t in rig.animation_data.nla_tracks:t.mute=False
    rig.scale=scale
    rig.select_set(True)
    bpy.context.view_layer.objects.active=rig
    triangles=sum(len(p.vertices)-2 for p in joined.data.polygons)
    bpy.ops.export_scene.gltf(filepath=str(OUT/(kind+'.glb')),export_format='GLB',use_selection=True,export_animation_mode='NLA_TRACKS',export_force_sampling=True)
    bpy.context.scene.render.engine='BLENDER_EEVEE'
    bpy.ops.wm.save_as_mainfile(filepath=str(SOURCE/('upgraded_'+kind+'.blend')))
    print('UPGRADED',kind,'triangles',triangles,'clips',[t.name for t in rig.animation_data.nla_tracks])


import os
for kind in os.environ.get('UPGRADE_ONLY', 'kael,ser_vael,imp,ghoul,archer,hound,warden,vharok').split(','):
    build(kind)
print('DARK_FANTASY_ROSTER_COMPLETE')
