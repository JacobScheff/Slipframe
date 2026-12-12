"""Close-up 24-second review film of the four detailed kinetic assemblies.

The angled asset presentation is separate from the portal-composition reviews.
--still saves one frame; otherwise render 288 frames for 12fps playback.
"""
from pathlib import Path
import bpy,runpy,json,sys,math
from mathutils import Vector,Euler

ROOT=Path(__file__).resolve().parents[2]
K=runpy.run_path(str(ROOT/'Tools/Blender/kinetic_landmarks.py'),run_name='assembly_showcase_helpers')
H=runpy.run_path(str(ROOT/'Tools/Blender/render_previews.py'),run_name='assembly_studio_helpers')
S=runpy.run_path(str(ROOT/'Tools/Blender/render_kinetic_showcase.py'),run_name='assembly_title_helpers')
DATA=json.loads((ROOT/'Endless Runner/ArtAssets/kinetic_landmarks.json').read_text())
OUT=ROOT/'Art/Previews/Kinetic'
TITLES=['MAGMA CRUCIBLE','HELICAL HARVESTER','RESONANCE BLOOM','ARC LOOM']
SUB=['EMBER RUN / HINGED LEAVES + PUMPS','STORM PASS / THREE COUNTER-ROTATING DRUMS',
     'CRYSTAL CAVE / ARTICULATED MINERAL PETALS','LATTICE FORGE / CLAWS + CARRIAGES']

def setup():
    old=bpy.data.scenes.get('DetailedAssemblyShowcase')
    if old:
        for o in list(old.objects):
            if o.users==1: bpy.data.objects.remove(o,do_unlink=True)
        bpy.data.scenes.remove(old)
    s=H['studio']('DetailedAssemblyShowcase',(1920,1080))
    s.render.engine=bpy.data.scenes['KineticReview_orbitGate'].render.engine
    s.eevee.taa_render_samples=48
    for o in list(s.objects):
        if o.type=='LIGHT': bpy.data.objects.remove(o,do_unlink=True)
    bg=next(n for n in s.world.node_tree.nodes if n.type=='BACKGROUND')
    bg.inputs['Color'].default_value=(.008,.017,.03,1); bg.inputs['Strength'].default_value=.45
    white=S['material']('AssemblyReviewTitle',(.65,.8,.86))
    muted=S['material']('AssemblyReviewSubtitle',(.23,.43,.5))
    for index,name in enumerate(K['SECONDARY_ASSETS'].values()):
        root=H['copy_asset'](s,name)
        points=[v.co for o in root.children if o.type=='MESH' for v in o.data.vertices]
        lo=Vector(tuple(min(v[i] for v in points) for i in range(3)))
        hi=Vector(tuple(max(v[i] for v in points) for i in range(3)))
        center=(lo+hi)*.5
        rotation=Euler((math.radians(22),0,math.radians(-24 if index%2==0 else 24)),'XYZ')
        r=rotation.to_matrix()
        # Fit the posed mesh, not its unrotated bounding box.
        posed=[r@(v-center) for v in points]
        width=max(v.x for v in posed)-min(v.x for v in posed)
        height=max(v.z for v in posed)-min(v.z for v in posed)
        scale=min(11.0/width,6.4/height)
        x=16*(index%2); z=8 if index<2 else 0
        root.rotation_euler=rotation; root.scale=(scale,)*3
        root.location=Vector((x,0,z))-r@(center*scale)
        K['animate_review'](root,DATA['parts'])
        S['label'](s,'Assembly title '+name,TITLES[index],x,z-3.7,.36,white)
        S['label'](s,'Assembly note '+name,SUB[index],x,z-4.18,.16,muted)
    S['label'](s,'Detailed film title','S L I P F R A M E   /   L I V I N G   M A C H I N E S',8,13,.46,white)
    S['label'](s,'Detailed film note','FOUR NEW ANIMATED ASSEMBLIES   /   ANGLED ASSET REVIEW',8,12.35,.19,muted)
    H['camera_at'](s,(8,-75,4.5),(8,0,4.5),40,ortho=34)
    s.frame_start=1; s.frame_end=576; s.render.fps=24
    s.render.use_persistent_data=True
    s['review_note']='Angled close-up of imported assemblies. The actual game keeps the world still; all part motion samples the bundled recipes.'
    s.frame_set(1)
    for screen in bpy.data.screens:
        for area in screen.areas:
            if area.type=='VIEW_3D':
                area.spaces.active.region_3d.view_perspective='CAMERA'
                area.spaces.active.shading.type='RENDERED'
                area.spaces.active.overlay.show_overlays=False
    return s

if __name__=='__main__':
    s=setup()
    s.render.filepath=str(OUT/'detailed-assemblies.png')
    bpy.ops.render.render(write_still=True)
    K['sf']['save_source']()
    if '--still' not in sys.argv:
        frames=ROOT/'work/detailed_assemblies'; frames.mkdir(parents=True,exist_ok=True)
        for index in range(288):
            s.frame_set(index*2+1)
            s.render.filepath=str(frames/f'frame_{index:04}.png')
            bpy.ops.render.render(write_still=True)
            if index%24==0: print('ASSEMBLY FILM',index,'/288',flush=True)
