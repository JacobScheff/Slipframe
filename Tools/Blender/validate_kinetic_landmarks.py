"""Validate shipped landmark geometry, motion bindings, loops and swept clearance.

Read-only; runs in Blender's Python with USD and NumPy. No source file needed.
"""
from pathlib import Path
import json, math
import numpy as np
from pxr import Usd, UsdGeom, UsdShade

ROOT=Path(__file__).resolve().parents[2]
ART=ROOT/'Endless Runner/ArtAssets'
KEYS=['emberRun','summitStep','ghostGlass','lowCrawl','stormPass','crystalCave','vectorFoundry','orbitGate']
ASSEMBLIES=['assembly_crucible','assembly_windharvester','assembly_resonancebloom','assembly_arcloom']

def matrix(part,time,duration):
    u=(time%duration)/duration
    wave=math.sin(math.tau*u*part['cycles']+part['phase'])
    angle=math.tau*part['turns']*u+part['swing']*wave
    axis=np.array(part['axis'],dtype=float); axis/=np.linalg.norm(axis)
    x,y,z=axis; skew=np.array([[0,-z,y],[z,0,-x],[-y,x,0]])
    rot=np.eye(3)+math.sin(angle)*skew+(1-math.cos(angle))*(skew@skew)
    scale=1+part['pulse']*wave; pivot=np.array(part['pivot'])
    m=np.eye(4); m[:3,:3]=rot*scale
    m[:3,3]=pivot-rot@(pivot*scale)+np.array(part['travel'])*wave
    return m

def check():
    data=json.loads((ART/'kinetic_landmarks.json').read_text())
    parts=data['parts']; duration=data['duration']
    assert data['version']==1 and duration==24
    assert {p['asset'] for p in parts}=={'landmark_'+key for key in KEYS}|set(ASSEMBLIES)
    assert len({p['role'] for p in parts})==len(parts)
    for part in parts:
        for field in ['pivot','axis','travel']:
            assert len(part[field])==3 and all(math.isfinite(x) for x in part[field]), (part,field)
        assert np.linalg.norm(part['axis'])>.001
        assert part['turns'] in range(-2,3) and part['cycles'] in range(1,5)
        assert abs(part['pulse'])<.1 and abs(part['swing'])<=.5
        for t in [0,.01,3.7,11.2,23.99]:
            assert np.max(np.abs(matrix(part,t,duration)-matrix(part,t+duration,duration)))<1e-10, part['role']
    nearest=float('inf'); total_bindings=0
    manifest={a['id']:a for a in json.loads((ART/'manifest.json').read_text())['assets']}
    for name in ['landmark_'+key for key in KEYS]+ASSEMBLIES:
        stage=Usd.Stage.Open(str(ART/(name+'.usdz')))
        specs={p['role']:p for p in parts if p['asset']==name}
        bound=set(); mesh_count=0
        for prim in stage.Traverse():
            if name=='landmark_ghostGlass' and prim.IsA(UsdShade.Shader) and prim.GetAttribute('info:id').Get()=='UsdPreviewSurface':
                opacity=prim.GetAttribute('inputs:opacity').Get()
                assert opacity is not None and 0<opacity<=.035001, (name,'opaque ghost material')
            if not prim.IsA(UsdGeom.Mesh): continue
            mesh_count+=1
            mesh=UsdGeom.Mesh(prim)
            points=np.asarray(mesh.GetPointsAttr().Get(),dtype=float)
            part=next((p for role,p in specs.items() if '__'+role+'__' in prim.GetName()),None)
            if '__km_' in prim.GetName(): assert part, ('unbound animated mesh',str(prim.GetPath()))
            if part:
                bound.add(part['role']); total_bindings+=1
                for t in np.linspace(0,duration,97):
                    m=matrix(part,t,duration)
                    posed=points@m[:3,:3].T+m[:3,3]
                    nearest=min(nearest,-posed[:,2].max())
                    assert posed[:,2].max() < -12, (name,part['role'],'enters near playfield',t)
            else:
                nearest=min(nearest,-points[:,2].max())
                assert points[:,2].max() < -12, (name,'static scenery enters near playfield')
        assert bound==set(specs), (name,'recipe does not bind',set(specs)-bound)
        assert mesh_count<=(40 if name in ASSEMBLIES else 32)
        assert manifest[name]['triangles']<=(28000 if name in ASSEMBLIES else 18000)
    print('KINETIC VALIDATION PASSED',json.dumps(dict(landmarks=8,assemblies=4,motionGroups=len(parts),
          animatedMeshes=total_bindings,samplesPerMesh=97,nearestSweptDepthMeters=round(nearest,3))),flush=True)

if __name__=='__main__': check()
