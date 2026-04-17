#!/usr/bin/env python3
"""
Blender Python script to generate low-poly car models for Libre Racing 3D.

Usage:
    blender --background --python tools/blender/generate_cars.py

Generates .glb files in assets/models/
"""

import bpy
import bmesh
import math
import os
import sys

OUTPUT_DIR = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "models")

# Car definitions: name, body shape params, color
CARS = [
    {
        "name": "urbana_110",
        "body_length": 3.8, "body_width": 1.7, "body_height": 1.4,
        "cabin_length": 1.6, "cabin_height": 0.7, "cabin_offset_z": -0.2,
        "hood_slope": 0.15, "rear_slope": 0.3,
        "wheel_radius": 0.30, "wheel_width": 0.18,
        "wheelbase": 2.4, "track_width": 1.45,
        "color": (0.2, 0.5, 0.8, 1.0),
    },
    {
        "name": "strada_rs",
        "body_length": 4.4, "body_width": 1.8, "body_height": 1.3,
        "cabin_length": 1.5, "cabin_height": 0.6, "cabin_offset_z": -0.1,
        "hood_slope": 0.12, "rear_slope": 0.25,
        "wheel_radius": 0.32, "wheel_width": 0.20,
        "wheelbase": 2.7, "track_width": 1.52,
        "color": (0.7, 0.1, 0.1, 1.0),
    },
    {
        "name": "veloce_gt",
        "body_length": 4.5, "body_width": 1.85, "body_height": 1.25,
        "cabin_length": 1.4, "cabin_height": 0.55, "cabin_offset_z": -0.15,
        "hood_slope": 0.10, "rear_slope": 0.20,
        "wheel_radius": 0.33, "wheel_width": 0.22,
        "wheelbase": 2.6, "track_width": 1.55,
        "color": (0.1, 0.2, 0.6, 1.0),
    },
    {
        "name": "furio_500",
        "body_length": 4.4, "body_width": 1.9, "body_height": 1.15,
        "cabin_length": 1.3, "cabin_height": 0.5, "cabin_offset_z": -0.2,
        "hood_slope": 0.08, "rear_slope": 0.15,
        "wheel_radius": 0.34, "wheel_width": 0.24,
        "wheelbase": 2.6, "track_width": 1.60,
        "color": (0.9, 0.7, 0.0, 1.0),
    },
    {
        "name": "apex_proto",
        "body_length": 4.6, "body_width": 1.95, "body_height": 1.05,
        "cabin_length": 1.2, "cabin_height": 0.45, "cabin_offset_z": -0.1,
        "hood_slope": 0.05, "rear_slope": 0.10,
        "wheel_radius": 0.34, "wheel_width": 0.26,
        "wheelbase": 2.8, "track_width": 1.65,
        "color": (0.1, 0.1, 0.1, 1.0),
        "has_spoiler": True,
    },
    {
        "name": "nemesis_gt3",
        "body_length": 4.5, "body_width": 1.9, "body_height": 1.15,
        "cabin_length": 1.3, "cabin_height": 0.5, "cabin_offset_z": -0.15,
        "hood_slope": 0.07, "rear_slope": 0.18,
        "wheel_radius": 0.34, "wheel_width": 0.24,
        "wheelbase": 2.72, "track_width": 1.62,
        "color": (0.0, 0.6, 0.3, 1.0),
        "has_spoiler": True,
    },
    {
        "name": "vortex_rs",
        "body_length": 4.5, "body_width": 1.95, "body_height": 1.08,
        "cabin_length": 1.2, "cabin_height": 0.48, "cabin_offset_z": -0.1,
        "hood_slope": 0.05, "rear_slope": 0.12,
        "wheel_radius": 0.34, "wheel_width": 0.26,
        "wheelbase": 2.70, "track_width": 1.65,
        "color": (0.6, 0.0, 0.6, 1.0),
        "has_spoiler": True,
    },
    {
        "name": "turismo_ev",
        "body_length": 4.7, "body_width": 2.0, "body_height": 1.10,
        "cabin_length": 1.3, "cabin_height": 0.5, "cabin_offset_z": -0.1,
        "hood_slope": 0.04, "rear_slope": 0.08,
        "wheel_radius": 0.35, "wheel_width": 0.28,
        "wheelbase": 2.65, "track_width": 1.68,
        "color": (0.85, 0.0, 0.0, 1.0),
        "has_spoiler": True,
        "has_diffuser": True,
    },
]


def clear_scene():
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.object.delete()


def create_material(name, color, metallic=0.6, roughness=0.3):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes["Principled BSDF"]
    bsdf.inputs["Base Color"].default_value = color
    bsdf.inputs["Metallic"].default_value = metallic
    bsdf.inputs["Roughness"].default_value = roughness
    return mat


def create_car_body(car):
    """Create low-poly car body mesh."""
    L = car["body_length"]
    W = car["body_width"]
    H = car["body_height"]
    hs = car["hood_slope"]
    rs = car["rear_slope"]

    bm = bmesh.new()

    # Lower body (box with beveled edges)
    lower_h = H * 0.45
    verts_lower = [
        bm.verts.new((-W/2, 0,       -L/2)),       # 0 rear-left-bottom
        bm.verts.new(( W/2, 0,       -L/2)),       # 1 rear-right-bottom
        bm.verts.new(( W/2, 0,        L/2)),       # 2 front-right-bottom
        bm.verts.new((-W/2, 0,        L/2)),       # 3 front-left-bottom
        bm.verts.new((-W/2, lower_h, -L/2)),       # 4 rear-left-top
        bm.verts.new(( W/2, lower_h, -L/2)),       # 5 rear-right-top
        bm.verts.new(( W/2, lower_h,  L/2 - hs)),  # 6 front-right-top (sloped)
        bm.verts.new((-W/2, lower_h,  L/2 - hs)),  # 7 front-left-top (sloped)
    ]

    # Bottom
    bm.faces.new([verts_lower[0], verts_lower[1], verts_lower[2], verts_lower[3]])
    # Top
    bm.faces.new([verts_lower[7], verts_lower[6], verts_lower[5], verts_lower[4]])
    # Front
    bm.faces.new([verts_lower[3], verts_lower[2], verts_lower[6], verts_lower[7]])
    # Rear
    bm.faces.new([verts_lower[1], verts_lower[0], verts_lower[4], verts_lower[5]])
    # Left
    bm.faces.new([verts_lower[0], verts_lower[3], verts_lower[7], verts_lower[4]])
    # Right
    bm.faces.new([verts_lower[2], verts_lower[1], verts_lower[5], verts_lower[6]])

    # Cabin
    cl = car["cabin_length"]
    ch = car["cabin_height"]
    co = car["cabin_offset_z"]
    cw = W * 0.88

    cabin_base = lower_h
    cabin_top = cabin_base + ch

    verts_cabin = [
        bm.verts.new((-cw/2, cabin_base, co - cl/2)),
        bm.verts.new(( cw/2, cabin_base, co - cl/2)),
        bm.verts.new(( cw/2, cabin_base, co + cl/2)),
        bm.verts.new((-cw/2, cabin_base, co + cl/2)),
        bm.verts.new((-cw/2 + 0.1, cabin_top, co - cl/2 + rs)),
        bm.verts.new(( cw/2 - 0.1, cabin_top, co - cl/2 + rs)),
        bm.verts.new(( cw/2 - 0.1, cabin_top, co + cl/2 - 0.15)),
        bm.verts.new((-cw/2 + 0.1, cabin_top, co + cl/2 - 0.15)),
    ]

    # Cabin faces
    bm.faces.new([verts_cabin[7], verts_cabin[6], verts_cabin[5], verts_cabin[4]])  # top
    bm.faces.new([verts_cabin[3], verts_cabin[2], verts_cabin[6], verts_cabin[7]])  # front
    bm.faces.new([verts_cabin[1], verts_cabin[0], verts_cabin[4], verts_cabin[5]])  # rear
    bm.faces.new([verts_cabin[0], verts_cabin[3], verts_cabin[7], verts_cabin[4]])  # left
    bm.faces.new([verts_cabin[2], verts_cabin[1], verts_cabin[5], verts_cabin[6]])  # right

    mesh = bpy.data.meshes.new(car["name"] + "_body")
    bm.to_mesh(mesh)
    bm.free()

    obj = bpy.data.objects.new(car["name"] + "_body", mesh)
    bpy.context.collection.objects.link(obj)
    return obj


def create_wheel(name, radius, width):
    """Create a wheel (cylinder + torus-like shape)."""
    bpy.ops.mesh.primitive_cylinder_add(
        radius=radius, depth=width,
        vertices=16, location=(0, 0, 0)
    )
    wheel = bpy.context.active_object
    wheel.name = name
    wheel.rotation_euler = (0, math.pi/2, 0)  # rotate to align with X axis
    return wheel


def create_spoiler(car):
    """Create a rear spoiler."""
    L = car["body_length"]
    W = car["body_width"]
    H = car["body_height"]

    bpy.ops.mesh.primitive_cube_add(size=1, location=(0, H * 0.45 + 0.3, -L/2 + 0.3))
    spoiler = bpy.context.active_object
    spoiler.scale = (W * 0.7, 0.02, 0.15)
    spoiler.name = car["name"] + "_spoiler"

    # Spoiler stands
    for x in [-W * 0.25, W * 0.25]:
        bpy.ops.mesh.primitive_cube_add(size=1, location=(x, H * 0.45 + 0.15, -L/2 + 0.3))
        stand = bpy.context.active_object
        stand.scale = (0.03, 0.15, 0.03)
        stand.name = car["name"] + "_stand"

    return spoiler


def generate_car(car_def):
    """Generate a complete car model and export as .glb"""
    clear_scene()

    # Materials
    body_mat = create_material(car_def["name"] + "_body_mat", car_def["color"])
    cabin_mat = create_material(car_def["name"] + "_cabin_mat", (0.1, 0.1, 0.15, 1.0), 0.3, 0.1)
    wheel_mat = create_material(car_def["name"] + "_wheel_mat", (0.15, 0.15, 0.15, 1.0), 0.1, 0.8)
    tire_mat = create_material(car_def["name"] + "_tire_mat", (0.05, 0.05, 0.05, 1.0), 0.0, 0.9)

    # Body
    body = create_car_body(car_def)
    body.data.materials.append(body_mat)

    # Wheels
    wb = car_def["wheelbase"]
    tw = car_def["track_width"]
    wr = car_def["wheel_radius"]
    ww = car_def["wheel_width"]

    wheel_positions = [
        (-tw/2, wr, wb/2),    # FL
        (tw/2,  wr, wb/2),    # FR
        (-tw/2, wr, -wb/2),   # RL
        (tw/2,  wr, -wb/2),   # RR
    ]
    wheel_names = ["WheelFL", "WheelFR", "WheelRL", "WheelRR"]

    for i, (wx, wy, wz) in enumerate(wheel_positions):
        wheel = create_wheel(wheel_names[i], wr, ww)
        wheel.location = (wx, wy, wz)
        wheel.data.materials.append(tire_mat)

    # Spoiler
    if car_def.get("has_spoiler"):
        spoiler = create_spoiler(car_def)
        for obj in bpy.context.selected_objects:
            obj.data.materials.append(body_mat)

    # Headlights (small emissive cubes)
    for side in [-0.5, 0.5]:
        bpy.ops.mesh.primitive_cube_add(
            size=0.12,
            location=(side * car_def["body_width"] * 0.85, car_def["body_height"] * 0.35, car_def["body_length"] / 2 - 0.05)
        )
        light = bpy.context.active_object
        light.scale = (1.5, 0.5, 0.3)
        light.name = car_def["name"] + "_headlight"
        light_mat = create_material(car_def["name"] + "_light_mat", (1, 1, 0.9, 1), 0, 0)
        light.data.materials.append(light_mat)

    # Tail lights (red)
    for side in [-0.4, 0.4]:
        bpy.ops.mesh.primitive_cube_add(
            size=0.10,
            location=(side * car_def["body_width"] * 0.85, car_def["body_height"] * 0.35, -car_def["body_length"] / 2 + 0.05)
        )
        tl = bpy.context.active_object
        tl.scale = (1.5, 0.4, 0.2)
        tl.name = car_def["name"] + "_taillight"
        tl_mat = create_material(car_def["name"] + "_tail_mat", (0.8, 0, 0, 1), 0, 0.2)
        tl.data.materials.append(tl_mat)

    # Select all and export
    bpy.ops.object.select_all(action='SELECT')

    os.makedirs(OUTPUT_DIR, exist_ok=True)
    filepath = os.path.join(OUTPUT_DIR, car_def["name"] + ".glb")

    bpy.ops.export_scene.gltf(
        filepath=filepath,
        export_format='GLB',
        use_selection=True,
        export_apply=True,
    )
    print(f"Exported: {filepath}")


def main():
    print(f"Generating {len(CARS)} car models...")
    print(f"Output directory: {OUTPUT_DIR}")

    for car in CARS:
        print(f"\nGenerating: {car['name']}")
        generate_car(car)

    print(f"\nDone! {len(CARS)} models exported to {OUTPUT_DIR}")
    print("\nTo import in Godot, the .glb files will be auto-detected.")


if __name__ == "__main__":
    main()
