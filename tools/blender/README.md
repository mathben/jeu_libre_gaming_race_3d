# Blender Car Model Generator

Generate low-poly car models for Libre Racing 3D.

## Requirements

- Blender 3.6+ (with Python scripting)

## Usage

```bash
# From project root:
./tools/generate_models.sh

# Or manually:
blender --background --python tools/blender/generate_cars.py
```

## Output

Generates 8 `.glb` files in `assets/models/`:
- `urbana_110.glb` — Citadine
- `strada_rs.glb` — Berline sport
- `veloce_gt.glb` — Grand Tourisme
- `furio_500.glb` — Supercar
- `apex_proto.glb` — Prototype (with spoiler)
- `nemesis_gt3.glb` — GT Course (with spoiler)
- `vortex_rs.glb` — Hypercar V10 (with spoiler)
- `turismo_ev.glb` — Hypercar Electrique (with spoiler + diffuser)

## Model Structure

Each car includes:
- Body (lower + cabin)
- 4 wheels (FL, FR, RL, RR)
- Headlights + tail lights
- Spoiler (high-performance cars)
- PBR materials (metallic body, dark cabin, rubber tires)

## Customization

Edit `CARS` array in `generate_cars.py` to modify:
- Body dimensions (length, width, height)
- Cabin shape (length, height, offset)
- Hood/rear slope angles
- Wheel size and position
- Colors and materials

## Import in Godot

The game auto-detects `.glb` files in `assets/models/`. If a matching model exists for the selected car, it replaces the CSG placeholder automatically via `model_loader.gd`.
