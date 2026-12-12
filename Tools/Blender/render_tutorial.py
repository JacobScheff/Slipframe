"""Run in Slipframe_ArtSource.blend to refresh the tutorial's transparent illustrations."""
import json
from pathlib import Path
import bpy
from mathutils import Matrix, Vector

CATALOG = Path(bpy.data.filepath).parents[2] / "Endless Runner" / "Assets.xcassets"
SIGNALS = ["surge", "shield", "magnet", "slip", "boost", "bank"]


def render():
    scene = bpy.data.scenes.new("Tutorial lightbox")
    objects = []
    lights = []
    paints = []
    camera = bpy.data.cameras.new("Illustration")
    world = bpy.data.worlds.new("Softbox")

    def link(data, position):
        obj = bpy.data.objects.new("Tutorial", data)
        objects.append(obj)
        scene.collection.objects.link(obj)
        obj.location = position
        obj.rotation_euler = (-Vector(position)).to_track_quat('-Z', 'Y').to_euler()
        return obj

    def paint(rgb, strength):
        mat = bpy.data.materials["SF_Phase_lit"].copy()
        paints.append(mat)
        shader = next(n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
        shader.inputs["Base Color"].default_value = (*rgb, 1)
        shader.inputs["Emission Color"].default_value = (*rgb, 1)
        shader.inputs["Emission Strength"].default_value = strength
        return mat

    def place(key, x=0, y=0, z=0, scale=1, tilt=0, turn=0, overrides=None):
        transform = (Matrix.Translation((x, y, z)) @ Matrix.Rotation(tilt, 4, 'Y')
                     @ Matrix.Rotation(turn, 4, 'Z') @ Matrix.Scale(scale, 4))
        for child in bpy.data.objects["asset_" + key].children:
            obj = link(child.data, (0, -1, 0))
            obj.matrix_world = transform @ child.matrix_basis
            role = child.name.split("__")[1]
            if overrides and role in overrides:
                slot = obj.material_slots[0]
                slot.link = 'OBJECT'
                slot.material = overrides[role]

    def badge(key, x=0, y=0, z=0, scale=1):
        place("junction_badge", x, y, z, scale)
        place("junction_" + key, x, y - 0.048 * scale, z, scale)

    def capture(name):
        folder = CATALOG / f"Tutorial_{name}.imageset"
        folder.mkdir(exist_ok=True)
        scene.render.filepath = str(folder / f"{name}.png")
        bpy.ops.render.render(scene=scene.name, write_still=True)
        info = {"images": [{"filename": f"{name}.png", "idiom": "universal"}],
                "info": {"author": "xcode", "version": 1}}
        (folder / "Contents.json").write_text(json.dumps(info, indent=2) + "\n")
        while len(objects) > rig_count:
            bpy.data.objects.remove(objects.pop(), do_unlink=True)

    try:
        try:
            scene.render.engine = "CYCLES"
        except TypeError as error:
            raise RuntimeError("Enable Cycles for the illustrated guide") from error
        scene.cycles.samples = 12
        scene.cycles.max_bounces = 4
        scene.cycles.use_denoising = True
        scene.render.film_transparent = True
        scene.render.resolution_x = scene.render.resolution_y = 384
        scene.render.resolution_percentage = 100
        scene.world = world
        world.color = (0.35, 0.4, 0.55)
        camera.type = "ORTHO"
        camera.ortho_scale = 0.62
        scene.camera = link(camera, (0, -3, 0))
        for pos, rgb, watts in [
            ((-1.1, -1.8, 1.6), (1, 0.85, 0.65), 95),
            ((1.4, -1, -0.3), (0.45, 0.78, 1), 48),
            ((0, 1, 1), (0.25, 0.85, 1), 65)
        ]:
            light = bpy.data.lights.new("Soft strip", "AREA")
            lights.append(light)
            light.energy, light.color, light.size = watts, rgb, 1.5
            link(light, pos)
        rig_count = len(objects)
        for key in SIGNALS:
            badge(key)
            capture("junction_" + key)
        place("token", turn=-0.38, tilt=0.15, scale=2.75)
        capture("token")
        place("crystal_azure", x=-0.139, z=-0.03, tilt=0.32, scale=1.85)
        place("crystal_coral", x=0.139, z=-0.03, tilt=-0.32, scale=1.85)
        capture("merge")
        for i, tiers, rgb in [(-1, 2, (1, 0.32, 0.03)), (0, 1, (0.02, 1, 0.72)), (1, 3, (1, 0.04, 0.09))]:
            scale = 0.244 if i == 0 else 0.173
            x = i * 0.21
            signal = paint(rgb, 3)
            place("junction_frame", x=x, scale=scale, overrides={"tint_rim": signal})
            place("junction_aperture", x=x, scale=scale,
                  overrides={"body": paint(tuple(channel * 0.12 for channel in rgb), 0.4)})
            place("junction_difficulty", x, -0.287 * scale, scale, scale,
                  overrides={f"tier{n+1}": signal for n in range(tiers)})
            badge(SIGNALS[i+1], x, -0.277 * scale, -0.58 * scale, scale)
        capture("crossing")
    finally:
        for obj in objects:
            bpy.data.objects.remove(obj, do_unlink=True)
        bpy.data.scenes.remove(scene)
        bpy.data.cameras.remove(camera)
        bpy.data.worlds.remove(world)
        for light in lights:
            bpy.data.lights.remove(light)
        for mat in paints:
            bpy.data.materials.remove(mat)


render()
