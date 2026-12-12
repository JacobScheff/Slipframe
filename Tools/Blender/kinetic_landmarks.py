"""Eight editable kinetic landmarks; static USDZ parts + shared motion recipes.

Run against Slipframe_ArtSource.blend. Only landmark_* collections are built.
Without --rebuild existing artist edits are retained. --export-only exports them.
The same JSON drives Swift and Blender review animations (24-second loops).
"""
from pathlib import Path
import bpy, bmesh, math, json, runpy, sys
from mathutils import Vector, Matrix, Quaternion
from math import sin, cos, tau, pi

ROOT = Path(__file__).resolve().parents[2]
ART = ROOT / 'Endless Runner' / 'ArtAssets'
sf = runpy.run_path(str(ROOT/'Tools/Blender/build_slipframe.py'), run_name='kinetic_helpers')
sf['load_saved_assets']()
A, M = sf['Asset'], sf['MATS']
KEYS = ['emberRun','summitStep','ghostGlass','lowCrawl','stormPass','crystalCave','vectorFoundry','orbitGate']
SECONDARY_ASSETS={'emberRun':'assembly_crucible','stormPass':'assembly_windharvester',
                  'crystalCave':'assembly_resonancebloom','vectorFoundry':'assembly_arcloom'}
RECIPES = []
DURATION = 24

def y_up(p): return [p[0], p[2], -p[1]]
def z_up(p): return Vector((p[0], -p[2], p[1]))

def motion(key, name, pivot, axis=(0,1,0), turns=0, swing=0, cycles=1,
           phase=0, travel=(0,0,0), pulse=0):
    role='km_'+key+'_'+name
    RECIPES.append(dict(asset='landmark_'+key, role=role, pivot=y_up(pivot), axis=y_up(axis),
                        turns=turns, swing=swing, cycles=cycles, phase=phase,
                        travel=y_up(travel), pulse=pulse))
    return role

def materials():
    definitions = {
        'kin_carbon': ((.026,.044,.061),.7,.36,.65),
        'kin_steel': ((.15,.24,.31),.8,.32,.65),
        'kin_edge': ((.37,.53,.59),.75,.24,.7),
        'kin_brass': ((.48,.25,.075),.8,.31,.8),
        'kin_gold': ((.78,.49,.17),.75,.25,.85),
        'kin_lava': ((1,.19,.018),.35,.35,2.2),
        'kin_cyan': ((.035,.68,.82),.3,.3,1.7),
        'kin_blue': ((.13,.37,.7),.4,.34,1.2),
        'kin_violet': ((.4,.14,.72),.3,.35,1.4),
        'kin_rose': ((.76,.13,.39),.25,.38,1.1),
        'kin_snow': ((.66,.78,.79),.1,.7,.8),
        'kin_stone': ((.23,.29,.31),.12,.8,.8),
        'kin_glass': ((.31,.59,.68),.3,.25,.3),
        'kin_glass_edge': ((.56,.85,.91),.25,.3,.8),
    }
    for name,(color,metal,rough,emission) in definitions.items():
        M[name]=bpy.data.materials.get('SF_'+name) or sf['material']('SF_'+name,color,metal,rough,emission)
    # Ghost architecture keeps the established near-invisible material direction.
    for name,alpha in [('kin_glass',.012),('kin_glass_edge',.035)]:
        m=M[name]; p=next(n for n in m.node_tree.nodes if n.type=='BSDF_PRINCIPLED')
        p.inputs['Alpha'].default_value=alpha
        m.diffuse_color=(*m.diffuse_color[:3],alpha)
        m.surface_render_method='BLENDED'

def band(a,c,r,width=.12,depth=.18,mat='kin_brass',role='body',segments=64,tilt=0):
    # Box-section ring with portable mesh geometry, not a shader/curve trick.
    tmp=A('scratch','scratch'); tmp.ring(r,r,width,depth,mat,segments,role)
    rot=Matrix.Rotation(tilt,3,'X')
    for (ro,ma),(v,f) in tmp.parts.items(): a.add(v,f,ma,ro,c,rot)

def ticks(a,c,r,count,mat='kin_gold',role='body',width=.08):
    for i in range(count):
        t=i*tau/count
        a.box((c[0]+r*cos(t),c[1]-.13,c[2]+r*sin(t)),(width,.12,.23 if i%4==0 else .12),mat,.008,role,rot=-t+pi/2)

def blade(a,c,r1,r2,angle,width,mat,role='body',depth=.16):
    outline=[(r1,-width*.4),(r2*.82,-width*.5),(r2,width*.1),(r2*.84,width*.5),(r1,width*.22)]
    outline=[(x*cos(angle)-z*sin(angle),x*sin(angle)+z*cos(angle)) for x,z in outline]
    a.plate(outline,depth,mat,role,c)

def orb(a,c,r,mat,role='body',detail=2):
    bm=bmesh.new(); bmesh.ops.create_icosphere(bm,subdivisions=detail,radius=r)
    bm.verts.ensure_lookup_table(); bm.verts.index_update()
    a.add([tuple(v.co) for v in bm.verts],[[v.index for v in f.verts] for f in bm.faces],mat,role,c)
    bm.free()

def pillars(a,c,span,height,mat='kin_carbon',edge='kin_brass'):
    for s in [-1,1]:
        x=c[0]+span*s
        a.box((x,c[1],(height-1.25)/2),(.85,1.7,height+1.25),mat,.12)
        for z in [-.7,.1,height*.38,height*.7,height]:
            a.box((x,c[1]-.2,z),(1.12,1.9,.18),edge,.025)
        a.beam((x,c[1]-.9,-.7),(x,c[1]-.9,height),.08,.06,edge)
        for z in [height*.25,height*.5,height*.75]:
            a.box((x,c[1]-.91,z),(.26,.07,.13),'kin_cyan',.01)

def ember():
    key='emberRun'; a=A('landmark_'+key,'09_KineticLandmarks'); c=(0,32,3.0)
    pillars(a,c,4.25,6,'kin_carbon','kin_brass')
    for r,ma,w in [(3.65,'kin_carbon',.4),(3.43,'kin_brass',.13),(3.16,'kin_lava',.035)]: band(a,c,r,w,.38,ma)
    ticks(a,c,3.5,48)
    for i in range(8):
        t=i*tau/8
        x,z=c[0]+3.45*cos(t),c[2]+3.45*sin(t)
        a.box((x,c[1]-.3,z),(.35,.55,.55),'kin_carbon',.04,rot=-t)
        orb(a,(x,c[1]-.62,z),.095,'kin_lava')
    ro=motion(key,'heatwheel',c,turns=1)
    band(a,c,2.85,.16,.28,'kin_brass',ro); band(a,c,2.62,.035,.3,'kin_lava',ro)
    for i in range(10):
        blade(a,c,1.7,2.72,i*tau/10,.5,'kin_brass',ro)
        blade(a,(0,31.84,3),2.15,2.6,i*tau/10,.13,'kin_lava',ro,.025)
    core=motion(key,'heart',c,(0,0,1),turns=-1,travel=(0,0,.13),cycles=2,pulse=.035)
    a.gem(c,.74,2.1,'kin_lava',8,core)
    band(a,c,1.22,.10,.16,'kin_gold',core)
    for i in range(6):
        t=i*tau/6; p=(1.45*cos(t),32,3+1.45*sin(t))
        role=motion(key,'piston'+str(i),p,travel=(-.18*cos(t),0,-.18*sin(t)),phase=t,cycles=2)
        a.beam((p[0]*1.8,32,p[2]+1.2*sin(t)),p,.19,.32,'kin_steel',role)
        a.box(p,(.3,.45,.3),'kin_gold',.03,role)
    return a

def summit():
    key='summitStep'; a=A('landmark_'+key,'09_KineticLandmarks'); c=(0,37,3.0)
    pillars(a,c,4.3,5.5,'kin_stone','kin_snow')
    # An exposed circular stone wind shrine, with snow on upper ledges.
    band(a,c,3.6,.42,.7,'kin_stone'); band(a,(0,36.62,3),3.3,.10,.12,'kin_brass')
    for i in range(13):
        t=i*pi/12
        a.box((3.52*cos(t),36.9,3+3.52*sin(t)),(.58,.85,.16),'kin_snow',.035,rot=-t)
    ro=motion(key,'windrose',c,turns=-1)
    band(a,c,2.78,.08,.13,'kin_gold',ro)
    for i in range(8):
        t=i*tau/8
        blade(a,c,.75,2.6,t,.5,'kin_gold',ro,.1)
        blade(a,(0,36.91,3),1.1,2.35,t,.16,'kin_snow',ro,.035)
    orb(a,c,.45,'kin_gold')
    for i in range(7):
        x=(i-3)*.64; p=(x,36.2,5.1-abs(x)*.2)
        role=motion(key,'chime'+str(i),p,(0,1,0),swing=.12,phase=i*.65,cycles=2)
        end=(x,36.2,3.6-abs(x)*.25)
        a.beam(p,end,.035,.035,'kin_brass',role)
        a.prism((end[0],end[1],end[2]-.25),.13,.5,'kin_gold',6,1,role)
    return a

def ghost():
    key='ghostGlass'; a=A('landmark_'+key,'09_KineticLandmarks'); c=(0,29,2.3)
    for j in range(3):
        role=motion(key,'brokenhalo'+str(j),c,(.3+j*.2,1,.2),turns=1 if j%2==0 else -1,
                    travel=(0,0,.12),phase=j*2*pi/3)
        r=2.6+j*.65
        for k in range(7):
            tmp=A('scratch','scratch'); start=k*tau/7+.06
            tmp.ring(r,r,.11,.22,'kin_glass',16,role,start=start,end=start+tau/7-.17)
            tmp.ring(r+.025,r+.025,.025,.24,'kin_glass_edge',16,role,start=start,end=start+tau/7-.17)
            rot=Matrix.Rotation(j*.28,3,'Z')
            for (ro,ma),(v,f) in tmp.parts.items(): a.add(v,f,ma,ro,c,rot)
    for i in range(9):
        t=i*tau/9; p=(3*cos(t),29,2.3+2*sin(t))
        ro=motion(key,'shard'+str(i),p,(0,0,1),swing=.24,travel=(.08*cos(t),0,.15),phase=t,cycles=2)
        a.gem(p,.17,.75,'kin_glass',5,ro,tilt=t)
        a.beam((p[0],p[1]-.1,p[2]-.34),(p[0],p[1]-.1,p[2]+.34),.018,.018,'kin_glass_edge',ro)
    return a

def crawl():
    key='lowCrawl'; a=A('landmark_'+key,'09_KineticLandmarks')
    # A broad understructure, read through the low tunnel with its center open.
    for j,(x,y,z,r) in enumerate([(-1.05,29,.36,.83),(1.05,29,.36,.83),(-2.45,17,.45,.72),(2.45,17,.45,.72)]):
        c=(x,y,z)
        band(a,c,r+.18,.18,.44,'kin_carbon',segments=48)
        band(a,(x,y-.24,z),r+.05,.05,.07,'kin_edge',segments=48)
        band(a,(x,y-.29,z),r-.02,.018,.05,'kin_blue',segments=48)
        role=motion(key,'impeller'+str(j),c,turns=2 if j%2 else -2)
        orb(a,c,.14,'kin_edge',role)
        for i in range(7): blade(a,c,.15,r-.09,i*tau/7,.24,'kin_steel',role,.08)
        for i in range(4):
            angle=i*tau/4
            a.beam((x+.16*cos(angle),y-.3,z+.16*sin(angle)),(x+r*cos(angle),y-.3,z+r*sin(angle)),.028,.025,'kin_edge')
    for side in [-1,1]:
        a.box((side*2.5,22,.3),(.62,9,2.75),'kin_carbon',.09)
        for i in range(8):
            a.box((side*2.16,18+i,.55),(.04,.65,.55),'kin_steel',.02)
            a.box((side*2.13,18+i,.7),(.025,.44,.055),'kin_blue',.006)
    for i in range(8):
        p=((i-3.5)*.45,26,1.6)
        role=motion(key,'louver'+str(i),p,(1,0,0),swing=.18,phase=i*.24,cycles=2)
        a.box(p,(.3,.5,.06),'kin_edge',.01,role)
    return a

def storm():
    key='stormPass'; a=A('landmark_'+key,'09_KineticLandmarks')
    for j,side in enumerate([-1,1]):
        c=(side*4.1,33,3.2)
        pillars(a,c,1.95,5.8,'kin_carbon','kin_edge')
        band(a,c,2.45,.25,.4,'kin_carbon'); band(a,(c[0],32.7,3.2),2.26,.09,.12,'kin_edge')
        band(a,(c[0],32.6,3.2),2.08,.035,.08,'kin_cyan')
        ticks(a,c,2.35,36,'kin_edge')
        ro=motion(key,'dynamo'+str(j),c,turns=2*side)
        for k in range(5):
            blade(a,c,.38,1.96,k*tau/5,.65,'kin_steel',ro,.24)
            blade(a,(c[0],32.84,3.2),.75,1.8,k*tau/5,.10,'kin_cyan',ro,.035)
        orb(a,c,.35,'kin_edge',ro)
        halo=motion(key,'collector'+str(j),c,turns=-side)
        for k in range(3):
            t=k*tau/3
            orb(a,(c[0]+2.12*cos(t),32.45,c[2]+2.12*sin(t)),.09,'kin_cyan',halo)
    # Slow sweeping vanes signal wind, with no brightness flashes.
    for j in range(3):
        c=(0,35+j*3,4.9+j*.6)
        ro=motion(key,'windvane'+str(j),c,(0,0,1),swing=.25,phase=j*.7)
        a.beam((-1.3,c[1],c[2]),(1.3,c[1],c[2]),.07,.07,'kin_edge',ro)
        a.plate([(-1.3,-.1),(-.9,-.4),(-.9,.4)],.07,'kin_blue',ro,c)
    return a

def crystal():
    key='crystalCave'; a=A('landmark_'+key,'09_KineticLandmarks'); c=(0,32,2.7)
    for side in [-1,1]:
        a.gem((side*3.3,33,.6),1.0,4.3,'kin_stone',7,tilt=side*.16)
        a.gem((side*2.8,32.7,.9),.42,3.4,'kin_violet',6,tilt=side*.22)
    ro=motion(key,'resonanceheart',c,(0,0,1),turns=1,travel=(0,0,.18),cycles=2,pulse=.025)
    a.gem(c,.82,4.6,'kin_violet',7,ro)
    a.gem((0,31.65,2.7),.29,3.4,'kin_cyan',5,ro)
    for j in range(2):
        role=motion(key,'crystalorbit'+str(j),c,(.3,1,.18),turns=1 if j==0 else -1)
        r=2.5+j*.8
        for k in range(9):
            t=k*tau/9+j*.18
            p=(r*cos(t),32,2.7+r*.65*sin(t))
            a.gem(p,.13,.7,'kin_cyan' if (k+j)%2 else 'kin_rose',5,role,tilt=-t)
        band(a,c,r,.025,.045,'kin_violet',role,64,tilt=j*.3)
    return a

def foundry():
    key='vectorFoundry'; a=A('landmark_'+key,'09_KineticLandmarks'); c=(0,31,2.9)
    pillars(a,c,3.9,5.9,'kin_carbon','kin_edge')
    band(a,c,3.45,.32,.55,'kin_carbon'); band(a,(0,30.65,2.9),3.17,.07,.09,'kin_cyan')
    ticks(a,c,3.33,40,'kin_edge')
    rotor=motion(key,'fabricator',c,turns=-1)
    band(a,c,2.7,.15,.24,'kin_steel',rotor)
    for i in range(8):
        t=i*tau/8
        blade(a,c,2.25,2.76,t,.28,'kin_edge',rotor)
    role=motion(key,'latticecore',c,(.45,.25,1),turns=1,travel=(0,0,.1),cycles=2)
    points=[Vector((x,y,z))+Vector(c) for x in [-.7,.7] for y in [-.7,.7] for z in [-.7,.7]]
    for i,p in enumerate(points):
        orb(a,p,.12,'kin_cyan',role)
        for j,q in enumerate(points):
            if j>i and sum(abs(x-y)>.01 for x,y in zip(p,q))==1: a.beam(p,q,.055,.055,'kin_edge',role)
    orb(a,c,.33,'kin_cyan',role)
    for i in range(6):
        t=i*tau/6
        p=(2.3*cos(t),30.9,2.9+2.3*sin(t))
        role=motion(key,'magnetarm'+str(i),p,travel=(-.23*cos(t),0,-.23*sin(t)),cycles=2,phase=t)
        blade(a,c,1.45,2.65,t,.42,'kin_carbon',role)
        blade(a,(0,30.68,2.9),1.7,2.5,t,.08,'kin_cyan',role,.04)
        orb(a,p,.105,'kin_gold',role)
    return a

def orbit():
    key='orbitGate'; a=A('landmark_'+key,'09_KineticLandmarks'); c=(0,43,3.8)
    pillars(a,c,5.1,7.5,'kin_carbon','kin_brass')
    band(a,c,4.8,.3,.5,'kin_carbon'); band(a,(0,42.7,3.8),4.53,.10,.12,'kin_brass')
    ticks(a,c,4.7,64,'kin_gold')
    for j in range(3):
        r=2.2+j*.72
        axis=[(.4,1,.2),(1,.45,.25),(.2,.6,1)][j]
        ro=motion(key,'orrery'+str(j),c,axis,turns=1 if j%2==0 else -1)
        band(a,c,r,.10,.14,'kin_brass',ro)
        band(a,c,r-.14,.022,.16,'kin_violet',ro)
        ticks(a,c,r,32,'kin_gold',ro,.04)
        for k in range(3):
            t=k*tau/3
            orb(a,(r*cos(t),42.77,3.8+r*sin(t)),.13,'kin_cyan' if j%2 else 'kin_rose',ro)
    core=motion(key,'eclipsedstar',c,(0,0,1),turns=1,pulse=.025,cycles=2)
    orb(a,c,.8,'kin_carbon',core,3)
    band(a,c,.94,.075,.16,'kin_violet',core,64,tilt=.35)
    # Radially hinged sectors around the distant star, never a moving gameplay gate.
    for i in range(8):
        t=i*tau/8
        p=(4.1*cos(t),43,3.8+4.1*sin(t))
        ro=motion(key,'iris'+str(i),p,(cos(t),0,sin(t)),swing=.2,phase=t,cycles=1)
        blade(a,c,3.9,4.42,t,.6,'kin_steel',ro)
    return a

def build(rebuild=False):
    RECIPES.clear()
    materials()
    builders=[ember,summit,ghost,crawl,storm,crystal,foundry,orbit]
    for index,(key,builder) in enumerate(zip(KEYS,builders)):
        name='landmark_'+key
        exists=name in sf['ASSETS']
        # Compute recipes even when preserving artist-edited mesh collections.
        a=builder()
        if exists and not rebuild: continue
        if exists:
            entry=sf['ASSETS'].pop(name)
            for obj in list(entry['collection'].objects):
                data=obj.data; bpy.data.objects.remove(obj,do_unlink=True)
                if isinstance(data,bpy.types.Mesh) and data.users==0: bpy.data.meshes.remove(data)
            bpy.data.collections.remove(entry['collection'])
        root=a.finish(); root.location=(index*350,800,0)
        root['kinetic_duration']=DURATION
    surface_shading()
    path=ART/'kinetic_landmarks.json'
    extra=[p for p in json.loads(path.read_text())['parts'] if p['asset'] not in ['landmark_'+key for key in KEYS]] if path.exists() else []
    data=dict(version=1,duration=DURATION,parts=RECIPES+extra)
    path.write_text(json.dumps(data,indent=2)+'\n')
    return data

def surface_shading(names=None):
    """Bake broad facet lighting into emission for the isolated portal worlds."""
    light=Vector((-.4,-.75,.55)).normalized()
    for name in names or ['landmark_'+key for key in KEYS]:
        for obj in bpy.data.collections[name].objects:
            if obj.type!='MESH' or obj.get('kinetic_shading'): continue
            name=obj.name.split('__')[-1]
            if name in ['kin_lava','kin_cyan','kin_blue','kin_violet','kin_rose','kin_glass','kin_glass_edge']: continue
            base=obj.data.materials[0]
            shades=[]
            for index,factor in enumerate([.35,.5,.7,.9,1.05]):
                label=base.name+'_facet_'+str(index)
                material=bpy.data.materials.get(label)
                if not material:
                    material=base.copy(); material.name=label
                    p=next(n for n in material.node_tree.nodes if n.type=='BSDF_PRINCIPLED')
                    for socket in ['Base Color','Emission Color']:
                        color=p.inputs[socket].default_value
                        p.inputs[socket].default_value=(*(v*factor for v in color[:3]),color[3])
                shades.append(material)
            obj.data.materials.clear()
            for material in shades: obj.data.materials.append(material)
            for poly in obj.data.polygons:
                value=max(0,poly.normal.dot(light))
                poly.material_index=min(4,int(value*5))
            obj['kinetic_shading']=1

def export():
    names=['landmark_'+key for key in KEYS]
    records=sf['export_assets'](names)
    # The shared exporter preserves Ghost Glass opacity in Preview Surface.
    manifest=json.loads((ART/'manifest.json').read_text())
    old={a['id']:a for a in manifest['assets']}; old.update({a['id']:a for a in records})
    manifest['assets']=list(old.values())
    (ART/'manifest.json').write_text(json.dumps(manifest,indent=2)+'\n')
    print('KINETIC EXPORT',[(r['id'],r['triangles'],r['meshCount']) for r in records],flush=True)

def sample(part,time):
    u=(time%DURATION)/DURATION
    wave=sin(tau*u*part['cycles']+part['phase'])
    angle=tau*part['turns']*u+part['swing']*wave
    q=Quaternion(z_up(part['axis']).normalized(),angle)
    scale=1+part['pulse']*wave
    pivot=z_up(part['pivot'])
    return pivot-q@(pivot*scale)+z_up(part['travel'])*wave,q,scale

def animate_review(root,parts):
    for obj in root.children:
        part=next((p for p in parts if '__'+p['role']+'__' in obj.name),None)
        if not part: continue
        obj.rotation_mode='QUATERNION'
        for f in range(1,578,4):
            loc,rot,scale=sample(part,(f-1)/24)
            obj.location=loc; obj.rotation_quaternion=rot; obj.scale=(scale,)*3
            obj.keyframe_insert(data_path='location',frame=f)
            obj.keyframe_insert(data_path='rotation_quaternion',frame=f)
            obj.keyframe_insert(data_path='scale',frame=f)
        # The full-turn quaternion is antipodal at the endpoint. Direct quaternion
        # interpolation within 4-frame samples follows the same rigid path.
        if obj.animation_data:
            for layer in obj.animation_data.action.layers:
                for strip in layer.strips:
                    for bag in strip.channelbags:
                        for fc in bag.fcurves:
                            for k in fc.keyframe_points: k.interpolation='LINEAR'

if __name__=='__main__':
    assert bpy.data.scenes.get('Slipframe_ArtLibrary'), 'Open the authored Slipframe source.'
    if '--export-only' not in sys.argv: build('--rebuild' in sys.argv)
    export()
    sf['save_source']()
