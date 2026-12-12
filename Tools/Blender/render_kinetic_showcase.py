"""Render all eight authored landmark loops together, without gameplay scenery.

An asset-review film, not a screenshot of RealityKit. Actual portal composition
is checked separately by render_kinetic_reviews.py. --still skips the sequence.
"""
from pathlib import Path
import bpy, runpy, json, sys
from mathutils import Vector

ROOT=Path(__file__).resolve().parents[2]
K=runpy.run_path(str(ROOT/'Tools/Blender/kinetic_landmarks.py'),run_name='showcase_kinetic_helpers')
H=runpy.run_path(str(ROOT/'Tools/Blender/render_previews.py'),run_name='showcase_preview_helpers')
DATA=json.loads((ROOT/'Endless Runner/ArtAssets/kinetic_landmarks.json').read_text())
OUT=ROOT/'Art/Previews/Kinetic'
LABELS=['EMBER RUN','SUMMIT STEP','GHOST GLASS','LOW CRAWL','STORM PASS','CRYSTAL CAVE','LATTICE FORGE','GYRE GATE']
SUBTITLES=['FURNACE ENGINE','ALPINE WIND SHRINE','FRACTURED MOBILE','VENTILATION ARRAY','STORM DYNAMOS','MINERAL RESONATOR','MAGNETIC FABRICATOR','ECLIPSED OBSERVATORY']

def material(name,color,emission=1):
    m=bpy.data.materials.get(name) or bpy.data.materials.new(name)
    m.use_nodes=True
    p=next(n for n in m.node_tree.nodes if n.type=='BSDF_PRINCIPLED')
    p.inputs['Base Color'].default_value=(*color,1)
    p.inputs['Emission Color'].default_value=(*color,1); p.inputs['Emission Strength'].default_value=emission
    return m

def label(scene,name,body,x,z,size,mat):
    d=bpy.data.curves.new(name,'FONT'); d.body=body; d.align_x='CENTER'; d.size=size; d.space_character=1.2
    o=bpy.data.objects.new(name,d); scene.collection.objects.link(o)
    o.location=(x,-12,z); o.rotation_euler.x=1.57079632679; d.materials.append(mat)

def setup():
    old=bpy.data.scenes.get('KineticShowcase')
    if old:
        for o in list(old.objects):
            if o.users==1: bpy.data.objects.remove(o,do_unlink=True)
        bpy.data.scenes.remove(old)
    s=H['studio']('KineticShowcase',(1920,1080))
    # Match the emission-only game-lighting reviews rather than the old lit studio.
    s.render.engine=bpy.data.scenes['KineticReview_orbitGate'].render.engine
    s.eevee.taa_render_samples=32
    for o in list(s.objects):
        if o.type=='LIGHT': bpy.data.objects.remove(o,do_unlink=True)
    bg=next(n for n in s.world.node_tree.nodes if n.type=='BACKGROUND')
    bg.inputs['Color'].default_value=(.006,.012,.022,1); bg.inputs['Strength'].default_value=.4
    white=material('KineticReviewTitle',(.57,.72,.78))
    muted=material('KineticReviewSubtitle',(.17,.32,.4))
    for index,key in enumerate(K['KEYS']):
        root=H['copy_asset'](s,'landmark_'+key)
        vertices=[o.matrix_local@v.co for o in root.children if o.type=='MESH' for v in o.data.vertices]
        lo=Vector(tuple(min(v[i] for v in vertices) for i in range(3)))
        hi=Vector(tuple(max(v[i] for v in vertices) for i in range(3)))
        center=(lo+hi)*.5
        scale=min(13/(hi.x-lo.x),9.8/(hi.z-lo.z))
        scale=min(scale,1.7)
        x=(index%4)*16; z=14 if index<4 else 0
        root.scale=(scale,)*3
        root.location=Vector((x,0,z))-center*scale
        K['animate_review'](root,DATA['parts'])
        label(s,'Biome '+key,LABELS[index],x,z-6.2,.47,white)
        label(s,'Object '+key,SUBTITLES[index],x,z-6.86,.22,muted)
    label(s,'Film title','S L I P F R A M E   /   K I N E T I C   W O R L D S',24,22,.65,white)
    label(s,'Film subtitle','EIGHT AUTHORED LANDMARKS   /   24 SECOND LOOPS   /   ASSET REVIEW',24,20.95,.24,muted)
    H['camera_at'](s,(24,-90,7.4),(24,0,7.4),40,ortho=64)
    s.frame_start=1; s.frame_end=576; s.render.fps=24
    s.render.use_persistent_data=True
    s['review_note']='Standalone art review at authored motion speed. Not an in-game capture.'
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
    s.render.filepath=str(OUT/'showcase.png')
    bpy.ops.render.render(write_still=True)
    K['sf']['save_source']()
    if '--still' not in sys.argv:
        frames=ROOT/'work/kinetic_showcase'; frames.mkdir(parents=True,exist_ok=True)
        # Sequential output names permit standard ffmpeg input despite half-rate sampling.
        for index in range(288):
            s.frame_set(index*2+1)
            s.render.filepath=str(frames/f'frame_{index:04}.png')
            bpy.ops.render.render(write_still=True)
            if index%24==0: print('SHOWCASE',index,'/288',flush=True)
