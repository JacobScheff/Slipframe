"""Detailed secondary kinetic scenery; preserves the original eight landmarks.

Run against Slipframe_ArtSource.blend. --rebuild replaces only these four new
collections. All motion uses the existing portable 24-second JSON contract.
"""
from pathlib import Path
import bpy, math, json, runpy, sys
from mathutils import Vector, Matrix
from math import pi,tau,sin,cos

ROOT=Path(__file__).resolve().parents[2]
K=runpy.run_path(str(ROOT/'Tools/Blender/kinetic_landmarks.py'),run_name='assembly_helpers')
A=K['A']; sf=K['sf']
ASSETS=K['SECONDARY_ASSETS']

def motion(key,label,pivot,**kwargs):
    role=K['motion'](key,'assembly_'+label,pivot,**kwargs)
    K['RECIPES'][-1]['asset']=ASSETS[key]
    return role

def tube(a,points,r,mat,role='body',sides=6):
    points=[Vector(p) for p in points]; vertices=[]; faces=[]
    for i,p in enumerate(points):
        tangent=(points[min(i+1,len(points)-1)]-points[max(0,i-1)]).normalized()
        guide=Vector((0,0,1)) if abs(tangent.z)<.9 else Vector((0,1,0))
        u=tangent.cross(guide).normalized(); v=tangent.cross(u).normalized()
        vertices.extend([tuple(p+r*(u*cos(j*tau/sides)+v*sin(j*tau/sides))) for j in range(sides)])
        if i:
            for j in range(sides):
                k=(i-1)*sides+j; n=(i-1)*sides+(j+1)%sides
                faces.append([k,n,n+sides,k+sides])
    faces += [list(reversed(range(sides))),list(range((len(points)-1)*sides,len(points)*sides))]
    a.add(vertices,faces,mat,role)

def ring(a,c,r,mat,role='body',thick=.035,plane='horizontal',segments=48):
    points=[]
    for j in range(segments+1):
        t=j*tau/segments
        p=(r*cos(t),r*sin(t),0) if plane=='horizontal' else (r*cos(t),0,r*sin(t))
        points.append(tuple(Vector(c)+Vector(p)))
    tube(a,points,thick,mat,role,6)

def bolt(a,p,r=.045,mat='kin_gold',role='body'):
    a.prism(p,r,.055,mat,6,1,role)

def radial_bolts(a,c,r,count=16,role='body',mat='kin_gold'):
    for j in range(count):
        t=j*tau/count; bolt(a,(c[0]+r*cos(t),c[1]+r*sin(t),c[2]),.042,mat,role)

def petal(a,p,angle,length,width,mat,role,trim='kin_brass'):
    v=[(0,-width*.22,0),(length*.35,-width*.5,.06),(length*.82,-width*.33,.13),
       (length,0,.28),(length*.82,width*.33,.13),(length*.35,width*.5,.06),
       (0,width*.22,0),(length*.48,0,.31),(length*.48,0,-.08)]
    f=[(0,1,7),(1,2,7),(2,3,7),(3,4,7),(4,5,7),(5,6,7),(6,0,7),
       (0,8,1),(1,8,2),(2,8,3),(3,8,4),(4,8,5),(5,8,6),(6,8,0)]
    rot=Matrix.Rotation(angle,3,'Z'); p=Vector(p)
    a.add(v,f,mat,role,p,rot)
    def point(x): return tuple(p+rot@Vector(x))
    tube(a,[point(v[i]) for i in [0,1,2,3,4,5,6,0]],.023,trim,role)
    tube(a,[point((.10,0,.04)),point(v[7]),point(v[3])],.018,trim,role)
    for sign in [-1,1]:
        tube(a,[point((length*.3,sign*width*.36,.11)),point(v[7]),point((length*.77,sign*width*.24,.19))],.012,trim,role)
    K['orb'](a,point((length*.95,0,.25)),.055,trim,role,1)

def gear(a,c,r,count,role,mat='kin_brass'):
    K['band'](a,c,r,.15,.16,mat,role,48)
    for j in range(count):
        t=j*tau/count
        a.box((c[0]+r*cos(t),c[1],c[2]+r*sin(t)),(.12,.20,.15),mat,.008,role,rot=pi/2-t)
    for j in range(5):
        t=j*tau/5
        a.beam((c[0]+.15*cos(t),c[1],c[2]+.15*sin(t)),
               (c[0]+(r-.1)*cos(t),c[1],c[2]+(r-.1)*sin(t)),.06,.1,'kin_steel',role)
    K['orb'](a,c,.13,'kin_edge',role,1)

def crucible():
    key='emberRun'; a=A(ASSETS[key],'10_KineticAssemblies'); c=Vector((-1.7,24,1.0))
    # Nested flanged vessel, segmented skirt and etched cooling channels.
    for z,r,h,mat in [(-1.8,1.5,.25,'kin_carbon'),(-1.6,1.32,.14,'kin_brass'),
                      (-1.2,1.15,.6,'kin_steel'),(-.85,1.22,.12,'kin_gold'),
                      (-.3,.9,.95,'kin_carbon'),(.25,1.08,.15,'kin_brass'),(.46,.85,.3,'kin_carbon')]:
        p=c+Vector((0,0,z)); a.prism(p,r,h,mat,32,1)
        radial_bolts(a,p+Vector((0,0,h*.5+.03)),r*.88,12)
    for j in range(16):
        t=j*tau/16
        x,y=c.x+cos(t),c.y+sin(t)
        a.box((x,y,c.z-.4),(.12,.12,.75),'kin_brass',.018)
        a.box((c.x+1.16*cos(t),c.y+1.16*sin(t),c.z-1.16),(.13,.13,.24),'kin_carbon',.015)
    for side in [-1,1]:
        a.box(c+Vector((side*.95,0,-2.05)),(.48,1.25,.5),'kin_carbon',.06)
    # Two three-dimensional copper heating coils.
    for j in range(2):
        pts=[c+Vector((.98*cos(t),.98*sin(t),-.72+t*.065)) for t in [i*3*tau/100+j*pi for i in range(101)]]
        tube(a,pts,.032,'kin_brass')
    core=motion(key,'crucible_plasma',c+Vector((0,0,.85)),axis=(0,0,1),turns=1,travel=(0,0,.12),pulse=.04,cycles=2)
    a.gem(c+Vector((0,0,.9)),.42,1.8,'kin_lava',8,core)
    # Eight hinged protection leaves, each with ribs, jewels and a bearing block.
    for j in range(8):
        t=j*tau/8; p=c+Vector((.85*cos(t),.85*sin(t),.55))
        role=motion(key,'crucible_leaf'+str(j),p,axis=(-sin(t),cos(t),0),swing=.34,cycles=1,phase=t*.35)
        petal(a,p,t,1.32,.62,'kin_carbon',role,'kin_gold')
        a.prism(p,.15,.16,'kin_brass',12,1)
        radial_bolts(a,p+Vector((0,0,.12)),.12,4)
    for j in range(4):
        t=j*tau/4+pi/4; x,y=c.x+1.4*cos(t),c.y+1.4*sin(t)
        p=Vector((x,y,c.z-.7))
        role=motion(key,'crucible_pump'+str(j),p,travel=(0,0,.14),cycles=2,phase=j*pi/2)
        a.prism(p,.18,1.05,'kin_steel',12,1)
        for z in [-.4,-.15,.15,.4]: ring(a,p+Vector((0,0,z)),.205,'kin_brass',thick=.028)
        a.prism(p+Vector((0,0,.47)),.12,.75,'kin_edge',10,1,role)
        ring(a,p+Vector((0,0,.83)),.21,'kin_gold',role)
        tube(a,[p+Vector((0,0,.95)),p+Vector((0,0,1.25)),c+Vector((.7*cos(t),.7*sin(t),1.15))],.07,'kin_steel')
    for j in range(2):
        p=c+Vector(((j-.5)*1.15,-1.26,-.6))
        role=motion(key,'crucible_gear'+str(j),p,turns=2 if j else -2)
        gear(a,p,.38,16,role)
        tube(a,[p+Vector((0,.1,-.1)),p+Vector((0,-.1,-.6)),c+Vector((0,-1.3,-1.2))],.055,'kin_brass')
    return a

def harvester():
    key='stormPass'; a=A(ASSETS[key],'10_KineticAssemblies'); c=Vector((2.3,24,1.25))
    for z,r,h,mat in [(-2.4,1.45,.2,'kin_carbon'),(-2.1,1.2,.25,'kin_steel'),(2.7,1.12,.18,'kin_edge')]:
        a.prism(c+Vector((0,0,z)),r,h,mat,24,1)
        radial_bolts(a,c+Vector((0,0,z+h*.5+.03)),r*.85,16,mat='kin_edge')
    a.prism(c+Vector((0,0,.1)),.18,5.3,'kin_steel',16,1)
    for j in range(3):
        p=c+Vector((0,0,-1.35+j*1.55))
        role=motion(key,'harvester_drum'+str(j),p,axis=(0,0,1),turns=1 if j%2 else -1)
        for h in [-.66,.66]:
            ring(a,p+Vector((0,0,h)),1.04,'kin_edge',role,thick=.06)
            ring(a,p+Vector((0,0,h)),.95,'kin_cyan',role,thick=.018)
        # Swept, hollow helical airfoils; no simulated cloth or shader dependence.
        for k in range(3):
            verts=[]; faces=[]; rail=[]
            for i in range(15):
                u=i/14; t=k*tau/3+u*pi*.85
                for radius,offset in [(.32,-.015),(1.03,-.015),(1.03,.015),(.32,.015)]:
                    verts.append(tuple(p+Vector((radius*cos(t)-offset*sin(t),radius*sin(t)+offset*cos(t),-.63+u*1.26))))
                rail.append(p+Vector((1.04*cos(t),1.04*sin(t),-.63+u*1.26)))
                if i:
                    for n in range(4): faces.append((4*i-4+n,4*i-4+(n+1)%4,4*i+(n+1)%4,4*i+n))
            faces.extend([(3,2,1,0),(56,57,58,59)])
            a.add(verts,faces,'kin_steel',role)
            tube(a,rail,.033,'kin_edge',role)
            # Visible ladder ribs at five heights make the twist readable.
            for i in range(0,15,3):
                a.beam(verts[4*i],verts[4*i+1],.035,.035,'kin_brass',role)
        for k in range(6):
            t=k*tau/6
            K['orb'](a,p+Vector((1.04*cos(t),1.04*sin(t),.67)),.055,'kin_cyan',role,1)
    # Fixed load frame and exposed wiring stay independent of rotating airfoils.
    for side in [-1,1]:
        a.beam(c+Vector((side*1.3,.3,-2.25)),c+Vector((side*1.15,.3,2.7)),.12,.16,'kin_carbon')
        tube(a,[c+Vector((side*1.4,.3,-2.2)),c+Vector((side*1.4,.3,2.3)),c+Vector((0,.3,2.7))],.04,'kin_brass')
        for j in range(10):
            a.box(c+Vector((side*1.25,.28,-1.95+j*.46)),(.28,.3,.08),'kin_edge',.012)
    for j in range(2):
        p=c+Vector(((j-.5)*.8,-1.12,-2.05))
        role=motion(key,'harvester_transmission'+str(j),p,turns=2 if j else -2)
        gear(a,p,.29,12,role,'kin_edge')
    return a

def bloom():
    key='crystalCave'; a=A(ASSETS[key],'10_KineticAssemblies'); c=Vector((0,24,1.15))
    # Fractured mineral bed, stepped cavity and ribs beneath a floating blossom.
    for j in range(20):
        t=j*tau/20; r=1.25+.14*sin(j*2.1)
        p=c+Vector((r*cos(t),r*sin(t),-1.7+.12*cos(j*1.8)))
        a.gem(p,.28,.8+.25*sin(j),'kin_stone',5,tilt=.2*sin(t))
        a.gem(p+Vector((0,0,.24)),.095,.65,'kin_violet',5)
    for j in range(3): ring(a,c+Vector((0,0,-1.45+j*.16)),1.2-j*.13,'kin_violet',thick=.04)
    for j in range(8):
        t=j*tau/8; p=c+Vector((.72*cos(t),.72*sin(t),-.25))
        role=motion(key,'bloom_leaf'+str(j),p,axis=(-sin(t),cos(t),0),swing=.37,phase=t*.5,cycles=1)
        petal(a,p,t,1.65,.8,'kin_violet' if j%2 else 'kin_rose',role,'kin_cyan')
        # Raised smaller mineral growths are part of each moving leaf.
        for k in range(3):
            pp=p+Vector(((.38+k*.32)*cos(t),(.38+k*.32)*sin(t),.27))
            a.gem(pp,.08+k*.015,.32+k*.08,'kin_cyan' if j%2 else 'kin_rose',5,role,tilt=.15)
        tube(a,[c+Vector((.4*cos(t),.4*sin(t),-1.35)),p],.045,'kin_brass')
    for j in range(2):
        p=c+Vector(((j-.5)*.65,0,.35))
        role=motion(key,'bloom_seed'+str(j),p,axis=(0,0,1),turns=1 if j else -1,
                    travel=((-.12 if j else .12),0,.08),phase=j*pi,cycles=2,pulse=.025)
        a.gem(p,.27,1.45,'kin_cyan' if j else 'kin_rose',7,role)
        # Geodesic-style cage with staggered attachment nodes.
        for k in range(7):
            t=k*tau/7
            tube(a,[p+Vector((0,0,-.78)),p+Vector((.37*cos(t),.37*sin(t),0)),p+Vector((0,0,.78))],.013,'kin_brass',role)
    for j in range(2):
        role=motion(key,'bloom_constellation'+str(j),c,axis=(0,0,1),turns=1 if j else -1)
        points=[]
        for k in range(49):
            t=k*tau/48+j*pi
            points.append(c+Vector((1.05*cos(t),1.05*sin(t),.1+.38*sin(t*2))))
        tube(a,points,.015,'kin_rose' if j else 'kin_cyan',role)
        for k in range(8):
            t=k*tau/8+j*pi/8
            a.gem(c+Vector((1.05*cos(t),1.05*sin(t),.1+.38*sin(t*2))),.045,.18,'kin_cyan',5,role)
    return a

def loom():
    key='vectorFoundry'; a=A(ASSETS[key],'10_KineticAssemblies'); c=Vector((0,24,2.5))
    # A three-dimensional overhead gantry with recessed panels and cooling stacks.
    for side in [-1,1]:
        p=c+Vector((side*2.65,.35,.25))
        a.box(p,(.55,1.1,4.1),'kin_carbon',.1)
        a.box((p.x,p.y,-.24),(.55,1.1,2.02),'kin_carbon',.06)
        a.box((p.x,p.y,-1.13),(1.0,1.5,.24),'kin_steel',.05)
        for j in range(12):
            a.box(p+Vector((0,-.6,-1.8+j*.31)),(.63,.13,.065),'kin_edge',.012)
        for z in [-1.8,0,1.8]:
            a.box(p+Vector((0,-.7,z)),(.28,.06,.15),'kin_cyan',.015)
        for j in range(4):
            tube(a,[p+Vector((side*.3,j*.13-.3,-1.9)),p+Vector((side*.7,j*.13-.3,-.5)),
                    p+Vector((side*.7,j*.13-.3,1.4)),p+Vector((side*.3,j*.13-.3,2))],.035,'kin_brass')
    for z in [-1.7,2.3]:
        a.box(c+Vector((0,.4,z)),(5.75,.8,.35),'kin_carbon',.08)
        a.box(c+Vector((0,-.04,z)),(5.1,.08,.055),'kin_cyan',.01)
        for j in range(18):
            p=c+Vector(((j-8.5)*.29,-.08,z))
            a.box(p,(.13,.12,.16),'kin_edge',.01)
    for j in range(4):
        t=pi/4+j*pi/2
        p=c+Vector((1.95*cos(t),-.3,1.95*sin(t)))
        role=motion(key,'loom_claw'+str(j),p,swing=.32,cycles=2,phase=j*pi/2)
        direction=Vector((-cos(t),0,-sin(t)))
        elbow=p+direction*.8+Vector((0,-.3,0)); end=elbow+direction*.45
        a.beam(p,elbow,.22,.25,'kin_steel',role)
        a.beam(elbow,end,.14,.18,'kin_brass',role)
        gear(a,p,.23,10,role,'kin_edge')
        K['orb'](a,end,.14,'kin_cyan',role,2)
        tangent=Vector((-sin(t),0,cos(t)))
        for finger in [-1,0,1]:
            q=end+tangent*(finger*.19)
            tube(a,[q,q+direction*.22+Vector((0,-.12,0)),q+direction*.4],.036,'kin_edge',role)
        tube(a,[p+Vector((0,-.2,0)),elbow+Vector((0,-.2,0)),end],.025,'kin_cyan',role)
    for j in range(4):
        p=c+Vector(((j-1.5)*1.2,0,2.35))
        role=motion(key,'loom_carriage'+str(j),p,travel=(.28,0,0),cycles=2,phase=j*pi/2)
        a.box(p,(.48,.9,.42),'kin_steel',.055,role)
        a.box(p+Vector((0,-.48,0)),(.22,.04,.18),'kin_cyan',.02,role)
    role=motion(key,'loom_workpiece',c,axis=(.35,.6,1),turns=1,travel=(0,0,.08),cycles=2)
    vertices=[Vector((x,y,z)) for x,y,z in [(0,0,.65),(0,0,-.65),(.65,0,0),(-.65,0,0),(0,.65,0),(0,-.65,0)]]
    for i,p in enumerate(vertices):
        K['orb'](a,c+p,.075,'kin_cyan',role,1)
        for j,q in enumerate(vertices):
            if j>i and abs(p.dot(q))<.01: a.beam(c+p,c+q,.035,.035,'kin_brass',role)
    a.gem(c,.22,.8,'kin_cyan',6,role)
    return a

def build(rebuild=False):
    K['RECIPES'].clear(); K['materials']()
    for index,(key,builder) in enumerate(zip(ASSETS,[crucible,harvester,bloom,loom])):
        name=ASSETS[key]; a=builder()
        if name in sf['ASSETS'] and not rebuild: continue
        if name in sf['ASSETS']:
            entry=sf['ASSETS'].pop(name)
            for obj in list(entry['collection'].objects):
                data=obj.data; bpy.data.objects.remove(obj,do_unlink=True)
                if isinstance(data,bpy.types.Mesh) and data.users==0: bpy.data.meshes.remove(data)
            bpy.data.collections.remove(entry['collection'])
        root=a.finish(); root.location=(index*350,1200,0); root['kinetic_duration']=24
    K['surface_shading'](list(ASSETS.values()))
    path=ROOT/'Endless Runner/ArtAssets/kinetic_landmarks.json'
    data=json.loads(path.read_text())
    data['parts']=[p for p in data['parts'] if p['asset'] not in ASSETS.values()]+K['RECIPES']
    path.write_text(json.dumps(data,indent=2)+'\n')
    return data

def export():
    records=sf['export_assets'](list(ASSETS.values()))
    path=ROOT/'Endless Runner/ArtAssets/manifest.json'
    data=json.loads(path.read_text()); by_id={r['id']:r for r in data['assets']}
    by_id.update({r['id']:r for r in records}); data['assets']=list(by_id.values())
    path.write_text(json.dumps(data,indent=2)+'\n')
    print('ASSEMBLY EXPORT',[(r['id'],r['triangles'],r['meshCount']) for r in records],flush=True)

if __name__=='__main__':
    if '--export-only' not in sys.argv: build('--rebuild' in sys.argv)
    export(); sf['save_source']()
