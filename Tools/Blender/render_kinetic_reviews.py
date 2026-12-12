"""Review the shipped kinetic meshes through the real main portal aperture.

--stills renders eight biome frames; --clip <biome> renders a 24-second loop.
All animation is derived from the bundled JSON; library meshes stay static.
"""
from pathlib import Path
import bpy, json, runpy, sys, math
from collections import Counter
from mathutils import Vector

ROOT=Path(__file__).resolve().parents[2]
K=runpy.run_path(str(ROOT/'Tools/Blender/kinetic_landmarks.py'),run_name='kinetic_review_helpers')
P=runpy.run_path(str(ROOT/'Tools/Blender/render_portal_reviews.py'),run_name='kinetic_portal_helpers')
HELP=P['H']['helpers']
DATA=json.loads((ROOT/'Endless Runner/ArtAssets/kinetic_landmarks.json').read_text())
OUT=ROOT/'Art/Previews/Kinetic'
OUT.mkdir(parents=True,exist_ok=True)

def setup(key,animate=True):
    name='KineticReview_'+key
    old=bpy.data.scenes.get(name)
    if old:
        for o in list(old.objects):
            if o.users==1: bpy.data.objects.remove(o,do_unlink=True)
        bpy.data.scenes.remove(old)
    scene=P['setup'](key)
    scene.name=name
    root=HELP['copy_asset'](scene,'landmark_'+key)
    if animate: K['animate_review'](root,DATA['parts'])
    if key in K['SECONDARY_ASSETS']:
        assembly=HELP['copy_asset'](scene,K['SECONDARY_ASSETS'][key])
        if animate: K['animate_review'](assembly,DATA['parts'])
    scene.render.resolution_x=1200; scene.render.resolution_y=800
    scene.eevee.taa_render_samples=32
    scene.frame_start=1; scene.frame_end=576; scene.render.fps=24
    scene.camera.data.lens=50
    scene.render.use_persistent_data=True
    scene.frame_set(1)
    scene['review_note']='Authored geometry through the actual main aperture; not an on-device RealityKit capture.'
    return scene,root

def sightline(scene,root,frame=1,distance=8,x=0,z=.35):
    scene.frame_set(frame)
    old=scene.camera.location.copy()
    scene.camera.location=(x,-distance,z)
    scene.view_layers[0].update()
    deps=bpy.context.evaluated_depsgraph_get()
    visible=Counter()
    for i in range(72):
        xx=1.84*(2*(i+.5)/72-1)
        for j in range(48):
            zz=1.28*(2*(j+.5)/48-1)
            if (xx/1.84)**2+(zz/1.28)**2>=.95**2: continue
            opening=Vector((xx,0,zz)); d=(opening-scene.camera.location).normalized()
            hit,loc,n,index,obj,matrix=scene.ray_cast(deps,opening+d*.03,d,distance=180)
            if hit:
                if obj.name.startswith('assembly_'): visible['assembly']+=1
                elif obj.parent==root: visible['landmark']+=1
                elif 'landmark_' in obj.name: visible['landmark']+=1
                else: visible['existing_world']+=1
    scene.camera.location=old
    print('KINETIC SIGHTLINE',scene.name,frame,distance,x,z,dict(visible),flush=True)
    return dict(visible)

def stills(keys=None):
    results={}
    for key in keys or K['KEYS']:
        scene,root=setup(key)
        checks=[]
        for frame,dist,x,z in [(1,8,0,.35),(145,8,0,.35),(289,8,0,.35),(433,10,-.6,.15),(433,10,.6,.55)]:
            result=sightline(scene,root,frame,dist,x,z)
            assert result.get('landmark',0)>0, ('Landmark is entirely occluded',key,frame,dist,x,z)
            if key in K['SECONDARY_ASSETS']:
                assert result.get('assembly',0)>0, ('Assembly is entirely occluded',key,frame,dist,x,z)
            checks.append(dict(frame=frame,distance=dist,eyeX=x,eyeZ=z,**result))
        results[key]=checks
        scene.frame_set(145)
        scene.render.filepath=str(OUT/(key+'.png'))
        bpy.ops.render.render(write_still=True)
    (OUT/'sightlines.json').write_text(json.dumps(results,indent=2)+'\n')
    bpy.context.window.scene=bpy.data.scenes['KineticReview_orbitGate'] if not keys else scene
    K['sf']['save_source']()

if __name__=='__main__':
    args=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []
    if '--clip' in args:
        key=args[args.index('--clip')+1]
        scene,root=setup(key)
        scene.render.resolution_x=960; scene.render.resolution_y=640
        scene.render.fps=12; scene.frame_step=2
        # Keyframes remain at 24 fps; output sequence is sampled every other frame.
        scene.render.filepath=str(OUT/key/'frame_')
        Path(scene.render.filepath).parent.mkdir(parents=True,exist_ok=True)
        bpy.ops.render.render(animation=True)
    else:
        stills(args or None)
