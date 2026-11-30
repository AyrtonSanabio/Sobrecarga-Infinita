import math
import sys
from pathlib import Path

import bpy
from mathutils import Vector


def look_at(obj, target):
    direction = Vector(target) - obj.location
    obj.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()


def clear_scene():
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)
    for datablocks in (bpy.data.meshes, bpy.data.curves, bpy.data.materials, bpy.data.cameras, bpy.data.lights):
        for datablock in list(datablocks):
            if datablock.users == 0:
                datablocks.remove(datablock)


def bounds(objects):
    points = []
    for obj in objects:
        if obj.type != "MESH":
            continue
        points.extend(obj.matrix_world @ Vector(corner) for corner in obj.bound_box)
    if not points:
        raise RuntimeError("O modelo nao possui malha renderizavel")
    minimum = Vector((min(point.x for point in points), min(point.y for point in points), min(point.z for point in points)))
    maximum = Vector((max(point.x for point in points), max(point.y for point in points), max(point.z for point in points)))
    return minimum, maximum


def add_area(name, location, energy, color, size):
    data = bpy.data.lights.new(name, "AREA")
    data.energy = energy
    data.color = color
    data.shape = "DISK"
    data.size = size
    light = bpy.data.objects.new(name, data)
    bpy.context.collection.objects.link(light)
    light.location = location
    look_at(light, (0, 0, 0))


def render(source, output):
    clear_scene()
    if source.suffix.lower() == ".fbx":
        bpy.ops.import_scene.fbx(filepath=str(source))
    elif source.suffix.lower() == ".obj":
        bpy.ops.wm.obj_import(filepath=str(source))
    else:
        bpy.ops.import_scene.gltf(filepath=str(source))
    imported = [obj for obj in bpy.context.scene.objects if obj.type in {"MESH", "ARMATURE", "EMPTY"}]
    mesh_objects = [obj for obj in imported if obj.type == "MESH"]
    minimum, maximum = bounds(mesh_objects)
    center = (minimum + maximum) * 0.5
    extent = maximum - minimum
    largest = max(extent.x, extent.y, extent.z)

    root = bpy.data.objects.new("SpriteRoot", None)
    bpy.context.collection.objects.link(root)
    top_level = [obj for obj in imported if obj.parent is None]
    for obj in top_level:
        world_matrix = obj.matrix_world.copy()
        obj.parent = root
        obj.matrix_world = world_matrix
    scale = 3.1 / max(largest, 0.001)
    root.scale = (scale, scale, scale)
    root.location = -center * scale
    root.rotation_euler[2] = math.radians(-10)

    camera_data = bpy.data.cameras.new("SpriteCamera")
    camera = bpy.data.objects.new("SpriteCamera", camera_data)
    bpy.context.collection.objects.link(camera)
    camera.location = (4.7, -6.8, 3.5)
    camera_data.type = "ORTHO"
    camera_data.lens = 55
    look_at(camera, (0, 0, 0.05))
    bpy.context.scene.camera = camera
    bpy.context.view_layer.update()
    camera_points = []
    inverse_camera = camera.matrix_world.inverted()
    for obj in mesh_objects:
        camera_points.extend(inverse_camera @ (obj.matrix_world @ Vector(corner)) for corner in obj.bound_box)
    projected_width = max(point.x for point in camera_points) - min(point.x for point in camera_points)
    projected_height = max(point.y for point in camera_points) - min(point.y for point in camera_points)
    projected_center_x = (max(point.x for point in camera_points) + min(point.x for point in camera_points)) * 0.5
    projected_center_y = (max(point.y for point in camera_points) + min(point.y for point in camera_points)) * 0.5
    camera.location -= camera.matrix_world.to_quaternion() @ Vector((projected_center_x, projected_center_y, 0.0))
    camera_data.ortho_scale = max(projected_width, projected_height) * 1.22
    if source.stem in {"fp_43b6bfb87df0ad5913c2", "fp_c25516c9deb04c5e5ca3"}:
        camera_data.ortho_scale *= 0.58

    add_area("KeyMagenta", (-4.0, -4.5, 6.0), 1150.0, (1.0, 0.16, 0.72), 5.0)
    add_area("FillCyan", (4.0, -1.5, 2.5), 900.0, (0.12, 0.72, 1.0), 4.0)
    add_area("RimViolet", (1.0, 4.5, 4.5), 1300.0, (0.42, 0.18, 1.0), 3.5)

    scene = bpy.context.scene
    scene.render.engine = "BLENDER_EEVEE"
    scene.render.resolution_x = 512
    scene.render.resolution_y = 512
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA"
    scene.render.film_transparent = True
    scene.render.filepath = str(output)
    scene.render.image_settings.color_depth = "8"
    scene.view_settings.look = "AgX - Medium High Contrast"
    scene.world.color = (0.008, 0.012, 0.03)
    bpy.ops.render.render(write_still=True)


if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1 :]
    if len(args) != 2:
        raise SystemExit("Uso: blender --background --python render_enemy_sprites.py -- origem.glb destino.png")
    source_path = Path(args[0])
    output_path = Path(args[1])
    output_path.parent.mkdir(parents=True, exist_ok=True)
    render(source_path, output_path)
