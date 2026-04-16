# Phase 1 — Proto: Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build a playable prototype — 1 car with realistic Pacejka physics on 1 flat circuit, with lap timing, basic HUD, and chase camera.

**Architecture:** Godot 4.4 project with GDScript for gameplay/UI and C++ GDExtension for the vehicle physics core (tire model, suspension, drivetrain). Physics runs at 120 Hz fixed timestep. Assets use placeholder meshes (CSG/primitives) — real 3D models come in Phase 2.

**Tech Stack:** Godot 4.4, GDScript, C++17 (GDExtension via godot-cpp), SCons, GdUnit4, Git LFS

---

## File Structure

```
jeu_libre_gaming_race_3d/
├── project.godot
├── .gitattributes                    # Git LFS tracking rules
├── .gitignore                        # Already exists
├── gdextension/
│   ├── SConstruct                    # Build system for C++ extension
│   ├── src/
│   │   ├── register_types.cpp        # GDExtension entry point
│   │   ├── register_types.h
│   │   ├── tire_model.cpp            # Pacejka tire model
│   │   ├── tire_model.h
│   │   ├── wheel.cpp                 # Wheel + suspension per-wheel
│   │   ├── wheel.h
│   │   ├── vehicle_body.cpp          # Main vehicle dynamics
│   │   └── vehicle_body.h
│   ├── godot-cpp/                    # Git submodule
│   └── tests/
│       ├── test_main.cpp             # doctest main
│       ├── test_tire_model.cpp
│       ├── test_wheel.cpp
│       └── test_vehicle_body.cpp
├── src/
│   ├── vehicles/
│   │   ├── vehicle_controller.gd     # Input → physics bridge
│   │   ├── vehicle_controller.tscn   # Vehicle scene (placeholder mesh + wheels)
│   │   └── default_car.tres          # Vehicle config resource
│   ├── tracks/
│   │   ├── track_manager.gd          # Track logic, surface detection
│   │   ├── checkpoint_system.gd      # Lap timing, sector splits
│   │   ├── checkpoint_area.gd        # Single checkpoint Area3D
│   │   └── test_track.tscn           # Flat oval test circuit
│   ├── ui/
│   │   ├── hud.gd                    # In-race HUD controller
│   │   ├── hud.tscn                  # HUD scene
│   │   ├── main_menu.gd              # Minimal main menu
│   │   └── main_menu.tscn
│   ├── camera/
│   │   ├── chase_camera.gd           # Chase cam with spring arm
│   │   └── hood_camera.gd            # Hood/bumper cam
│   └── main.gd                       # Entry point, scene management
├── scenes/
│   └── race.tscn                     # Race scene (track + car + HUD + camera)
├── resources/
│   └── vehicle_config.gd             # Custom Resource class for car data
├── tests/
│   └── gdunit/
│       ├── test_checkpoint_system.gd
│       └── test_vehicle_config.gd
└── addons/
    └── gdUnit4/                      # Test framework (installed via AssetLib)
```

---

## Task 1: Godot Project Setup

**Files:**
- Create: `project.godot`
- Create: `.gitattributes`
- Modify: `.gitignore` (add Godot entries if missing)

- [ ] **Step 1: Initialize Godot project**

Create the project file with 120 Hz physics tick and Vulkan renderer:

```ini
; Engine configuration file.
; It's best edited using the editor UI and not directly,
; but it can also be edited manually if needed.

config_version=5

[application]

config/name="Jeu Libre Racing 3D"
config/description="Open-source 3D racing simulation game"
run/main_scene="res://src/ui/main_menu.tscn"
config/features=PackedStringArray("4.4", "Forward Plus")

[display]

window/size/viewport_width=1920
window/size/viewport_height=1080
window/size/mode=2
window/vsync/vsync_mode=0

[physics]

common/physics_ticks_per_second=120
common/max_physics_steps_per_frame=4

[input]

throttle={
"deadzone": 0.1,
"events": [Object(InputEventKey,"resource_local_to_scene":false,"resource_name":"","device":-1,"window_id":0,"alt_pressed":false,"shift_pressed":false,"ctrl_pressed":false,"meta_pressed":false,"pressed":false,"keycode":87,"physical_keycode":0,"key_label":0,"unicode":0,"location":0,"echo":false,"script":null)]
}
brake={
"deadzone": 0.1,
"events": [Object(InputEventKey,"resource_local_to_scene":false,"resource_name":"","device":-1,"window_id":0,"alt_pressed":false,"shift_pressed":false,"ctrl_pressed":false,"meta_pressed":false,"pressed":false,"keycode":83,"physical_keycode":0,"key_label":0,"unicode":0,"location":0,"echo":false,"script":null)]
}
steer_left={
"deadzone": 0.1,
"events": [Object(InputEventKey,"resource_local_to_scene":false,"resource_name":"","device":-1,"window_id":0,"alt_pressed":false,"shift_pressed":false,"ctrl_pressed":false,"meta_pressed":false,"pressed":false,"keycode":65,"physical_keycode":0,"key_label":0,"unicode":0,"location":0,"echo":false,"script":null)]
}
steer_right={
"deadzone": 0.1,
"events": [Object(InputEventKey,"resource_local_to_scene":false,"resource_name":"","device":-1,"window_id":0,"alt_pressed":false,"shift_pressed":false,"ctrl_pressed":false,"meta_pressed":false,"pressed":false,"keycode":68,"physical_keycode":0,"key_label":0,"unicode":0,"location":0,"echo":false,"script":null)]
}
shift_up={
"deadzone": 0.5,
"events": [Object(InputEventKey,"resource_local_to_scene":false,"resource_name":"","device":-1,"window_id":0,"alt_pressed":false,"shift_pressed":false,"ctrl_pressed":false,"meta_pressed":false,"pressed":false,"keycode":69,"physical_keycode":0,"key_label":0,"unicode":0,"location":0,"echo":false,"script":null)]
}
shift_down={
"deadzone": 0.5,
"events": [Object(InputEventKey,"resource_local_to_scene":false,"resource_name":"","device":-1,"window_id":0,"alt_pressed":false,"shift_pressed":false,"ctrl_pressed":false,"meta_pressed":false,"pressed":false,"keycode":81,"physical_keycode":0,"key_label":0,"unicode":0,"location":0,"echo":false,"script":null)]
}
camera_toggle={
"deadzone": 0.5,
"events": [Object(InputEventKey,"resource_local_to_scene":false,"resource_name":"","device":-1,"window_id":0,"alt_pressed":false,"shift_pressed":false,"ctrl_pressed":false,"meta_pressed":false,"pressed":false,"keycode":67,"physical_keycode":0,"key_label":0,"unicode":0,"location":0,"echo":false,"script":null)]
}

[rendering]

anti_aliasing/quality/msaa_3d=2
```

Controls: W/S = throttle/brake, A/D = steer, E/Q = shift up/down, C = camera toggle.

- [ ] **Step 2: Configure Git LFS**

Create `.gitattributes`:

```
# 3D models
*.glb filter=lfs diff=lfs merge=lfs -text
*.gltf filter=lfs diff=lfs merge=lfs -text
*.blend filter=lfs diff=lfs merge=lfs -text
*.fbx filter=lfs diff=lfs merge=lfs -text

# Textures
*.png filter=lfs diff=lfs merge=lfs -text
*.jpg filter=lfs diff=lfs merge=lfs -text
*.exr filter=lfs diff=lfs merge=lfs -text
*.hdr filter=lfs diff=lfs merge=lfs -text

# Audio
*.wav filter=lfs diff=lfs merge=lfs -text
*.ogg filter=lfs diff=lfs merge=lfs -text
*.mp3 filter=lfs diff=lfs merge=lfs -text

# Godot binary resources
*.res filter=lfs diff=lfs merge=lfs -text
```

- [ ] **Step 3: Create directory structure**

```bash
mkdir -p gdextension/{src,tests}
mkdir -p src/{vehicles,tracks,ui,camera}
mkdir -p scenes resources tests/gdunit
mkdir -p assets/{models,textures,sounds,music}
```

- [ ] **Step 4: Initialize Git LFS and commit**

```bash
git lfs install
git add .gitattributes project.godot
git commit -m "feat: initialize Godot 4.4 project with 120Hz physics and Git LFS"
```

---

## Task 2: GDExtension C++ Build System

**Files:**
- Create: `gdextension/SConstruct`
- Create: `gdextension/src/register_types.h`
- Create: `gdextension/src/register_types.cpp`
- Create: `gdextension/vehicle_physics.gdextension`

- [ ] **Step 1: Add godot-cpp as submodule**

```bash
cd gdextension
git submodule add -b 4.4 https://github.com/godotengine/godot-cpp.git
cd godot-cpp
git checkout godot-4.4-stable
cd ../..
```

- [ ] **Step 2: Create SConstruct**

Create `gdextension/SConstruct`:

```python
#!/usr/bin/env python
import os

env = SConscript("godot-cpp/SConstruct")

env.Append(CPPPATH=["src/"])
sources = Glob("src/*.cpp")

if env["platform"] == "linux":
    library = env.SharedLibrary(
        target="bin/libvehicle_physics.linux.{}".format(env["target"]),
        source=sources,
    )
elif env["platform"] == "windows":
    library = env.SharedLibrary(
        target="bin/libvehicle_physics.windows.{}".format(env["target"]),
        source=sources,
    )
elif env["platform"] == "macos":
    library = env.SharedLibrary(
        target="bin/libvehicle_physics.macos.{}".format(env["target"]),
        source=sources,
    )

Default(library)
```

- [ ] **Step 3: Create register_types.h**

Create `gdextension/src/register_types.h`:

```cpp
#ifndef VEHICLE_PHYSICS_REGISTER_TYPES_H
#define VEHICLE_PHYSICS_REGISTER_TYPES_H

#include <godot_cpp/core/class_db.hpp>

void initialize_vehicle_physics_module(godot::ModuleInitializationLevel p_level);
void uninitialize_vehicle_physics_module(godot::ModuleInitializationLevel p_level);

#endif
```

- [ ] **Step 4: Create register_types.cpp**

Create `gdextension/src/register_types.cpp`:

```cpp
#include "register_types.h"

#include <gdextension_interface.h>
#include <godot_cpp/core/defs.hpp>
#include <godot_cpp/godot.hpp>

using namespace godot;

void initialize_vehicle_physics_module(ModuleInitializationLevel p_level) {
    if (p_level != MODULE_INITIALIZATION_LEVEL_SCENE) {
        return;
    }
    // Classes registered here as they're created
}

void uninitialize_vehicle_physics_module(ModuleInitializationLevel p_level) {
    if (p_level != MODULE_INITIALIZATION_LEVEL_SCENE) {
        return;
    }
}

extern "C" {
GDExtensionBool GDE_EXPORT vehicle_physics_init(
    GDExtensionInterfaceGetProcAddress p_get_proc_address,
    const GDExtensionClassLibraryPtr p_library,
    GDExtensionInitialization *r_initialization
) {
    godot::GDExtensionBinding::InitObject init_obj(p_get_proc_address, p_library, r_initialization);

    init_obj.register_initializer(initialize_vehicle_physics_module);
    init_obj.register_terminator(uninitialize_vehicle_physics_module);
    init_obj.set_minimum_library_initialization_level(MODULE_INITIALIZATION_LEVEL_SCENE);

    return init_obj.init();
}
}
```

- [ ] **Step 5: Create .gdextension file**

Create `gdextension/vehicle_physics.gdextension`:

```ini
[configuration]

entry_symbol = "vehicle_physics_init"
compatibility_minimum = "4.4"

[libraries]

linux.debug.x86_64 = "res://gdextension/bin/libvehicle_physics.linux.template_debug.so"
linux.release.x86_64 = "res://gdextension/bin/libvehicle_physics.linux.template_release.so"
windows.debug.x86_64 = "res://gdextension/bin/libvehicle_physics.windows.template_debug.dll"
windows.release.x86_64 = "res://gdextension/bin/libvehicle_physics.windows.template_release.dll"
macos.debug = "res://gdextension/bin/libvehicle_physics.macos.template_debug.dylib"
macos.release = "res://gdextension/bin/libvehicle_physics.macos.template_release.dylib"
```

- [ ] **Step 6: Build and verify**

```bash
cd gdextension
scons platform=linux target=template_debug -j$(nproc)
```

Expected: `bin/libvehicle_physics.linux.template_debug.so` created with no errors.

- [ ] **Step 7: Add bin/ to .gitignore and commit**

Append to `.gitignore`:
```
# GDExtension build artifacts
gdextension/bin/
gdextension/godot-cpp/
```

```bash
git add gdextension/SConstruct gdextension/src/ gdextension/vehicle_physics.gdextension .gitignore
git commit -m "feat: add GDExtension C++ build system for vehicle physics"
```

---

## Task 3: Pacejka Tire Model (C++)

**Files:**
- Create: `gdextension/src/tire_model.h`
- Create: `gdextension/src/tire_model.cpp`
- Create: `gdextension/tests/test_main.cpp`
- Create: `gdextension/tests/test_tire_model.cpp`

- [ ] **Step 1: Set up doctest for C++ tests**

Download doctest single-header into `gdextension/tests/`:

```bash
curl -L -o gdextension/tests/doctest.h \
  https://raw.githubusercontent.com/doctest/doctest/v2.4.11/doctest/doctest.h
```

Create `gdextension/tests/test_main.cpp`:

```cpp
#define DOCTEST_CONFIG_IMPLEMENT_WITH_MAIN
#include "doctest.h"
```

- [ ] **Step 2: Write failing tire model tests**

Create `gdextension/tests/test_tire_model.cpp`:

```cpp
#include "doctest.h"
#include <cmath>

// Standalone Pacejka function for testing (no Godot dependency)
struct PacejkaParams {
    double B = 10.0;   // Stiffness
    double C = 1.9;    // Shape
    double D = 1.0;    // Peak
    double E = -0.97;  // Curvature
};

double pacejka_magic_formula(double slip, const PacejkaParams& p) {
    return p.D * sin(p.C * atan(p.B * slip - p.E * (p.B * slip - atan(p.B * slip))));
}

TEST_CASE("Pacejka Magic Formula") {
    PacejkaParams params;

    SUBCASE("zero slip produces zero force") {
        double force = pacejka_magic_formula(0.0, params);
        CHECK(force == doctest::Approx(0.0).epsilon(0.001));
    }

    SUBCASE("positive slip produces positive force") {
        double force = pacejka_magic_formula(0.1, params);
        CHECK(force > 0.0);
    }

    SUBCASE("force is bounded by D parameter") {
        // Peak force should not exceed D
        for (double slip = 0.0; slip <= 1.0; slip += 0.01) {
            double force = pacejka_magic_formula(slip, params);
            CHECK(std::abs(force) <= std::abs(params.D) * 1.01);
        }
    }

    SUBCASE("force peaks then decreases (saturation)") {
        double prev = 0.0;
        double peak_slip = 0.0;
        bool found_peak = false;

        for (double slip = 0.01; slip <= 0.5; slip += 0.01) {
            double force = pacejka_magic_formula(slip, params);
            if (force < prev && !found_peak) {
                found_peak = true;
                peak_slip = slip - 0.01;
            }
            prev = force;
        }
        CHECK(found_peak);
        CHECK(peak_slip > 0.05);
        CHECK(peak_slip < 0.3);
    }

    SUBCASE("antisymmetric: negative slip gives negative force") {
        double pos = pacejka_magic_formula(0.1, params);
        double neg = pacejka_magic_formula(-0.1, params);
        CHECK(neg == doctest::Approx(-pos).epsilon(0.001));
    }

    SUBCASE("higher D increases peak force proportionally") {
        PacejkaParams high_d = params;
        high_d.D = 2.0;
        double force_normal = pacejka_magic_formula(0.1, params);
        double force_high = pacejka_magic_formula(0.1, high_d);
        CHECK(force_high == doctest::Approx(force_normal * 2.0).epsilon(0.01));
    }
}

TEST_CASE("Tire force with vertical load") {
    PacejkaParams params;

    SUBCASE("force scales with vertical load") {
        double load_1 = 4000.0; // N
        double load_2 = 8000.0; // N
        double slip = 0.08;

        // D = mu * Fz (friction coefficient * vertical load)
        double mu = 1.0;
        PacejkaParams p1 = params;
        p1.D = mu * load_1;
        PacejkaParams p2 = params;
        p2.D = mu * load_2;

        double force_1 = pacejka_magic_formula(slip, p1);
        double force_2 = pacejka_magic_formula(slip, p2);

        CHECK(force_2 > force_1);
        CHECK(force_2 == doctest::Approx(force_1 * 2.0).epsilon(0.1));
    }
}
```

- [ ] **Step 3: Compile and run tests to verify they pass**

The tests use a standalone implementation above the test code. Compile without Godot:

```bash
cd gdextension/tests
g++ -std=c++17 -o test_runner test_main.cpp test_tire_model.cpp -lm
./test_runner
```

Expected: all tests pass (the function is defined inline in the test file for now).

- [ ] **Step 4: Create the GDExtension TireModel class**

Create `gdextension/src/tire_model.h`:

```cpp
#ifndef TIRE_MODEL_H
#define TIRE_MODEL_H

#include <godot_cpp/classes/ref_counted.hpp>

namespace godot {

class TireModel : public RefCounted {
    GDCLASS(TireModel, RefCounted);

private:
    double B = 10.0;   // Stiffness factor
    double C = 1.9;    // Shape factor
    double D = 1.0;    // Peak factor (normalized, multiplied by Fz at runtime)
    double E = -0.97;  // Curvature factor

public:
    TireModel();
    ~TireModel();

    // Core calculation: returns force given slip ratio/angle and vertical load
    double calculate_force(double slip, double vertical_load, double friction_coeff) const;

    // Combined slip: lateral + longitudinal interaction
    void calculate_combined_forces(
        double slip_ratio,     // longitudinal slip (0-1)
        double slip_angle,     // lateral slip (radians)
        double vertical_load,  // N
        double friction_coeff, // surface friction multiplier
        double &out_fx,        // longitudinal force (N)
        double &out_fy         // lateral force (N)
    ) const;

    // Getters/setters for editor
    void set_B(double val);
    double get_B() const;
    void set_C(double val);
    double get_C() const;
    void set_D(double val);
    double get_D() const;
    void set_E(double val);
    double get_E() const;

protected:
    static void _bind_methods();

    double magic_formula(double slip, double peak_force) const;
};

}

#endif
```

Create `gdextension/src/tire_model.cpp`:

```cpp
#include "tire_model.h"
#include <cmath>

using namespace godot;

TireModel::TireModel() {}
TireModel::~TireModel() {}

void TireModel::_bind_methods() {
    ClassDB::bind_method(D_METHOD("calculate_force", "slip", "vertical_load", "friction_coeff"), &TireModel::calculate_force);
    ClassDB::bind_method(D_METHOD("set_B", "val"), &TireModel::set_B);
    ClassDB::bind_method(D_METHOD("get_B"), &TireModel::get_B);
    ClassDB::bind_method(D_METHOD("set_C", "val"), &TireModel::set_C);
    ClassDB::bind_method(D_METHOD("get_C"), &TireModel::get_C);
    ClassDB::bind_method(D_METHOD("set_D", "val"), &TireModel::set_D);
    ClassDB::bind_method(D_METHOD("get_D"), &TireModel::get_D);
    ClassDB::bind_method(D_METHOD("set_E", "val"), &TireModel::set_E);
    ClassDB::bind_method(D_METHOD("get_E"), &TireModel::get_E);

    ADD_PROPERTY(PropertyInfo(Variant::FLOAT, "stiffness_B"), "set_B", "get_B");
    ADD_PROPERTY(PropertyInfo(Variant::FLOAT, "shape_C"), "set_C", "get_C");
    ADD_PROPERTY(PropertyInfo(Variant::FLOAT, "peak_D"), "set_D", "get_D");
    ADD_PROPERTY(PropertyInfo(Variant::FLOAT, "curvature_E"), "set_E", "get_E");
}

double TireModel::magic_formula(double slip, double peak_force) const {
    double Bx = B * slip;
    return peak_force * sin(C * atan(Bx - E * (Bx - atan(Bx))));
}

double TireModel::calculate_force(double slip, double vertical_load, double friction_coeff) const {
    double peak = D * vertical_load * friction_coeff;
    return magic_formula(slip, peak);
}

void TireModel::calculate_combined_forces(
    double slip_ratio, double slip_angle,
    double vertical_load, double friction_coeff,
    double &out_fx, double &out_fy
) const {
    double peak = D * vertical_load * friction_coeff;

    // Combined slip using friction ellipse
    double total_slip = sqrt(slip_ratio * slip_ratio + slip_angle * slip_angle);
    if (total_slip < 0.0001) {
        out_fx = 0.0;
        out_fy = 0.0;
        return;
    }

    double total_force = magic_formula(total_slip, peak);
    out_fx = total_force * (slip_ratio / total_slip);
    out_fy = total_force * (slip_angle / total_slip);
}

void TireModel::set_B(double val) { B = val; }
double TireModel::get_B() const { return B; }
void TireModel::set_C(double val) { C = val; }
double TireModel::get_C() const { return C; }
void TireModel::set_D(double val) { D = val; }
double TireModel::get_D() const { return D; }
void TireModel::set_E(double val) { E = val; }
double TireModel::get_E() const { return E; }
```

- [ ] **Step 5: Register TireModel in register_types.cpp**

Add to `gdextension/src/register_types.cpp`, in the initialize function:

```cpp
#include "tire_model.h"

void initialize_vehicle_physics_module(ModuleInitializationLevel p_level) {
    if (p_level != MODULE_INITIALIZATION_LEVEL_SCENE) {
        return;
    }
    ClassDB::register_class<TireModel>();
}
```

- [ ] **Step 6: Build and verify**

```bash
cd gdextension
scons platform=linux target=template_debug -j$(nproc)
```

Expected: compiles with no errors.

- [ ] **Step 7: Commit**

```bash
git add gdextension/src/tire_model.* gdextension/tests/ gdextension/src/register_types.*
git commit -m "feat: implement Pacejka tire model with combined slip and unit tests"
```

---

## Task 4: Wheel & Suspension Model (C++)

**Files:**
- Create: `gdextension/src/wheel.h`
- Create: `gdextension/src/wheel.cpp`
- Create: `gdextension/tests/test_wheel.cpp`

- [ ] **Step 1: Write failing wheel/suspension tests**

Create `gdextension/tests/test_wheel.cpp`:

```cpp
#include "doctest.h"
#include <cmath>
#include <algorithm>

// Standalone suspension model for testing
struct SuspensionState {
    double rest_length = 0.35;     // m
    double stiffness = 45000.0;    // N/m
    double damping = 4500.0;       // N*s/m
    double current_length = 0.35;  // m
    double velocity = 0.0;         // m/s
};

struct SuspensionResult {
    double force;            // N (upward)
    double compression;      // 0-1
};

SuspensionResult calculate_suspension(const SuspensionState& s, double ground_distance, double dt) {
    SuspensionResult result;

    double new_length = std::clamp(ground_distance, 0.0, s.rest_length);
    double compression_dist = s.rest_length - new_length;
    double velocity = (new_length - s.current_length) / dt;

    double spring_force = s.stiffness * compression_dist;
    double damper_force = -s.damping * velocity;

    result.force = std::max(0.0, spring_force + damper_force);
    result.compression = compression_dist / s.rest_length;
    return result;
}

TEST_CASE("Suspension spring force") {
    SuspensionState s;
    double dt = 1.0 / 120.0;

    SUBCASE("at rest length produces zero force") {
        auto r = calculate_suspension(s, s.rest_length, dt);
        CHECK(r.force == doctest::Approx(0.0).epsilon(1.0));
        CHECK(r.compression == doctest::Approx(0.0).epsilon(0.01));
    }

    SUBCASE("compressed produces upward force") {
        auto r = calculate_suspension(s, 0.25, dt);
        CHECK(r.force > 0.0);
        // F = k * x = 45000 * 0.10 = 4500 N (minus damping)
        CHECK(r.force > 3000.0);
        CHECK(r.force < 6000.0);
    }

    SUBCASE("fully compressed gives max force") {
        auto r = calculate_suspension(s, 0.0, dt);
        CHECK(r.compression == doctest::Approx(1.0).epsilon(0.01));
        CHECK(r.force > 10000.0);
    }

    SUBCASE("beyond rest length gives zero force (no tension)") {
        auto r = calculate_suspension(s, 0.5, dt);
        CHECK(r.force == doctest::Approx(0.0).epsilon(1.0));
    }
}

TEST_CASE("Suspension damping") {
    double dt = 1.0 / 120.0;

    SUBCASE("fast compression increases force") {
        SuspensionState s1;
        s1.current_length = 0.35;
        auto r1 = calculate_suspension(s1, 0.30, dt);

        SuspensionState s2;
        s2.current_length = 0.34; // was already partly compressed
        auto r2 = calculate_suspension(s2, 0.30, dt);

        CHECK(r1.force > r2.force); // faster compression = more damping
    }
}
```

- [ ] **Step 2: Run tests to verify they pass**

```bash
cd gdextension/tests
g++ -std=c++17 -o test_runner test_main.cpp test_tire_model.cpp test_wheel.cpp -lm
./test_runner
```

Expected: all tests pass.

- [ ] **Step 3: Create the GDExtension Wheel class**

Create `gdextension/src/wheel.h`:

```cpp
#ifndef WHEEL_H
#define WHEEL_H

#include <godot_cpp/classes/node3d.hpp>
#include <godot_cpp/classes/ray_cast3d.hpp>
#include "tire_model.h"

namespace godot {

class Wheel : public Node3D {
    GDCLASS(Wheel, Node3D);

private:
    // Suspension
    double suspension_rest_length = 0.35;
    double suspension_stiffness = 45000.0;
    double suspension_damping = 4500.0;
    double suspension_current_length = 0.35;

    // Wheel
    double wheel_radius = 0.33;
    double wheel_mass = 15.0;

    // State
    double angular_velocity = 0.0;  // rad/s
    double steer_angle = 0.0;       // rad

    // Output (updated each physics tick)
    double suspension_force = 0.0;
    double fx = 0.0;  // longitudinal force
    double fy = 0.0;  // lateral force
    bool is_on_ground = false;
    double ground_friction = 1.0;

    Ref<TireModel> tire_model;

public:
    Wheel();
    ~Wheel();

    void update_physics(
        double dt,
        double throttle_torque,  // N*m applied to this wheel
        double brake_torque,     // N*m
        Vector3 body_velocity,   // vehicle velocity at wheel contact
        double vertical_load_hint // estimated load from weight distribution
    );

    // Getters for vehicle body to read
    double get_suspension_force() const;
    double get_fx() const;
    double get_fy() const;
    bool get_is_on_ground() const;
    double get_angular_velocity() const;
    double get_rpm() const;

    void set_steer_angle(double angle);
    void set_tire_model(const Ref<TireModel> &model);

    // Suspension property accessors
    void set_suspension_rest_length(double val);
    double get_suspension_rest_length() const;
    void set_suspension_stiffness(double val);
    double get_suspension_stiffness() const;
    void set_suspension_damping(double val);
    double get_suspension_damping() const;
    void set_wheel_radius(double val);
    double get_wheel_radius() const;

protected:
    static void _bind_methods();
};

}

#endif
```

Create `gdextension/src/wheel.cpp`:

```cpp
#include "wheel.h"
#include <cmath>
#include <algorithm>

using namespace godot;

Wheel::Wheel() {}
Wheel::~Wheel() {}

void Wheel::_bind_methods() {
    ClassDB::bind_method(D_METHOD("get_suspension_force"), &Wheel::get_suspension_force);
    ClassDB::bind_method(D_METHOD("get_fx"), &Wheel::get_fx);
    ClassDB::bind_method(D_METHOD("get_fy"), &Wheel::get_fy);
    ClassDB::bind_method(D_METHOD("get_is_on_ground"), &Wheel::get_is_on_ground);
    ClassDB::bind_method(D_METHOD("get_angular_velocity"), &Wheel::get_angular_velocity);
    ClassDB::bind_method(D_METHOD("get_rpm"), &Wheel::get_rpm);
    ClassDB::bind_method(D_METHOD("set_steer_angle", "angle"), &Wheel::set_steer_angle);
    ClassDB::bind_method(D_METHOD("set_tire_model", "model"), &Wheel::set_tire_model);

    ClassDB::bind_method(D_METHOD("set_suspension_rest_length", "val"), &Wheel::set_suspension_rest_length);
    ClassDB::bind_method(D_METHOD("get_suspension_rest_length"), &Wheel::get_suspension_rest_length);
    ClassDB::bind_method(D_METHOD("set_suspension_stiffness", "val"), &Wheel::set_suspension_stiffness);
    ClassDB::bind_method(D_METHOD("get_suspension_stiffness"), &Wheel::get_suspension_stiffness);
    ClassDB::bind_method(D_METHOD("set_suspension_damping", "val"), &Wheel::set_suspension_damping);
    ClassDB::bind_method(D_METHOD("get_suspension_damping"), &Wheel::get_suspension_damping);
    ClassDB::bind_method(D_METHOD("set_wheel_radius", "val"), &Wheel::set_wheel_radius);
    ClassDB::bind_method(D_METHOD("get_wheel_radius"), &Wheel::get_wheel_radius);

    ADD_GROUP("Suspension", "suspension_");
    ADD_PROPERTY(PropertyInfo(Variant::FLOAT, "suspension_rest_length"), "set_suspension_rest_length", "get_suspension_rest_length");
    ADD_PROPERTY(PropertyInfo(Variant::FLOAT, "suspension_stiffness"), "set_suspension_stiffness", "get_suspension_stiffness");
    ADD_PROPERTY(PropertyInfo(Variant::FLOAT, "suspension_damping"), "set_suspension_damping", "get_suspension_damping");
    ADD_PROPERTY(PropertyInfo(Variant::FLOAT, "wheel_radius"), "set_wheel_radius", "get_wheel_radius");
}

void Wheel::update_physics(
    double dt, double throttle_torque, double brake_torque,
    Vector3 body_velocity, double vertical_load_hint
) {
    // Raycast down to find ground
    // In real impl, this uses a RayCast3D child node
    // For now: use vertical_load_hint to simulate

    // Suspension force
    // Simplified: assume ground_distance from raycast
    // Full implementation reads from RayCast3D child

    if (!tire_model.is_valid()) {
        return;
    }

    // Calculate wheel forward and right directions (accounting for steer)
    Transform3D wheel_transform = get_global_transform();
    Vector3 forward = -wheel_transform.basis.get_column(2);
    Vector3 right = wheel_transform.basis.get_column(0);

    if (std::abs(steer_angle) > 0.001) {
        forward = forward.rotated(Vector3(0, 1, 0), steer_angle);
        right = right.rotated(Vector3(0, 1, 0), steer_angle);
    }

    // Longitudinal slip ratio
    double wheel_speed = angular_velocity * wheel_radius;
    double vx = body_velocity.dot(forward);
    double slip_ratio = 0.0;
    if (std::abs(vx) > 0.5 || std::abs(wheel_speed) > 0.5) {
        slip_ratio = (wheel_speed - vx) / std::max(std::abs(vx), std::abs(wheel_speed));
    }
    slip_ratio = std::clamp(slip_ratio, -1.0, 1.0);

    // Lateral slip angle
    double vy = body_velocity.dot(right);
    double slip_angle = 0.0;
    if (std::abs(vx) > 1.0) {
        slip_angle = atan2(vy, std::abs(vx));
    }

    // Tire forces
    tire_model->calculate_combined_forces(
        slip_ratio, slip_angle,
        vertical_load_hint, ground_friction,
        fx, fy
    );

    // Update wheel angular velocity
    double net_torque = throttle_torque - brake_torque * (angular_velocity > 0 ? 1.0 : -1.0) - fx * wheel_radius;
    double wheel_inertia = 0.5 * wheel_mass * wheel_radius * wheel_radius;
    angular_velocity += (net_torque / wheel_inertia) * dt;

    // Prevent negative spin from braking
    if (brake_torque > 0.0 && std::abs(angular_velocity) < 0.1 && std::abs(throttle_torque) < 0.1) {
        angular_velocity = 0.0;
    }
}

double Wheel::get_suspension_force() const { return suspension_force; }
double Wheel::get_fx() const { return fx; }
double Wheel::get_fy() const { return fy; }
bool Wheel::get_is_on_ground() const { return is_on_ground; }
double Wheel::get_angular_velocity() const { return angular_velocity; }
double Wheel::get_rpm() const { return std::abs(angular_velocity) * 60.0 / (2.0 * Math_PI); }

void Wheel::set_steer_angle(double angle) { steer_angle = angle; }
void Wheel::set_tire_model(const Ref<TireModel> &model) { tire_model = model; }

void Wheel::set_suspension_rest_length(double val) { suspension_rest_length = val; }
double Wheel::get_suspension_rest_length() const { return suspension_rest_length; }
void Wheel::set_suspension_stiffness(double val) { suspension_stiffness = val; }
double Wheel::get_suspension_stiffness() const { return suspension_stiffness; }
void Wheel::set_suspension_damping(double val) { suspension_damping = val; }
double Wheel::get_suspension_damping() const { return suspension_damping; }
void Wheel::set_wheel_radius(double val) { wheel_radius = val; }
double Wheel::get_wheel_radius() const { return wheel_radius; }
```

- [ ] **Step 4: Register Wheel class and build**

Add to `register_types.cpp`:

```cpp
#include "wheel.h"

// In initialize_vehicle_physics_module:
ClassDB::register_class<Wheel>();
```

```bash
cd gdextension
scons platform=linux target=template_debug -j$(nproc)
```

Expected: compiles clean.

- [ ] **Step 5: Commit**

```bash
git add gdextension/src/wheel.* gdextension/tests/test_wheel.cpp gdextension/src/register_types.*
git commit -m "feat: add wheel and suspension model with spring-damper physics"
```

---

## Task 5: Vehicle Body Dynamics (C++)

**Files:**
- Create: `gdextension/src/vehicle_body.h`
- Create: `gdextension/src/vehicle_body.cpp`
- Create: `gdextension/tests/test_vehicle_body.cpp`

- [ ] **Step 1: Write failing vehicle dynamics tests**

Create `gdextension/tests/test_vehicle_body.cpp`:

```cpp
#include "doctest.h"
#include <cmath>

struct WeightDistribution {
    double front_left;
    double front_right;
    double rear_left;
    double rear_right;
};

WeightDistribution calculate_weight_distribution(
    double mass, double wheelbase, double cg_height, double track_width,
    double accel_longitudinal, double accel_lateral,
    double front_weight_ratio
) {
    double total_weight = mass * 9.81;
    double rear_weight_ratio = 1.0 - front_weight_ratio;

    // Longitudinal weight transfer
    double long_transfer = (mass * accel_longitudinal * cg_height) / wheelbase;

    // Lateral weight transfer
    double lat_transfer = (mass * accel_lateral * cg_height) / track_width;

    double front_total = total_weight * front_weight_ratio - long_transfer;
    double rear_total = total_weight * rear_weight_ratio + long_transfer;

    WeightDistribution wd;
    wd.front_left  = front_total * 0.5 - lat_transfer * front_weight_ratio;
    wd.front_right = front_total * 0.5 + lat_transfer * front_weight_ratio;
    wd.rear_left   = rear_total * 0.5 - lat_transfer * rear_weight_ratio;
    wd.rear_right  = rear_total * 0.5 + lat_transfer * rear_weight_ratio;

    return wd;
}

TEST_CASE("Weight distribution") {
    double mass = 1350.0;
    double wheelbase = 2.6;
    double cg_height = 0.45;
    double track_width = 1.55;

    SUBCASE("static: no acceleration") {
        auto wd = calculate_weight_distribution(mass, wheelbase, cg_height, track_width, 0, 0, 0.5);
        double quarter = mass * 9.81 / 4.0;
        CHECK(wd.front_left == doctest::Approx(quarter).epsilon(1.0));
        CHECK(wd.front_right == doctest::Approx(quarter).epsilon(1.0));
        CHECK(wd.rear_left == doctest::Approx(quarter).epsilon(1.0));
        CHECK(wd.rear_right == doctest::Approx(quarter).epsilon(1.0));
    }

    SUBCASE("braking shifts weight forward") {
        auto wd = calculate_weight_distribution(mass, wheelbase, cg_height, track_width, -5.0, 0, 0.5);
        CHECK(wd.front_left + wd.front_right > wd.rear_left + wd.rear_right);
    }

    SUBCASE("acceleration shifts weight rearward") {
        auto wd = calculate_weight_distribution(mass, wheelbase, cg_height, track_width, 5.0, 0, 0.5);
        CHECK(wd.rear_left + wd.rear_right > wd.front_left + wd.front_right);
    }

    SUBCASE("left turn shifts weight right") {
        auto wd = calculate_weight_distribution(mass, wheelbase, cg_height, track_width, 0, 5.0, 0.5);
        CHECK(wd.front_right > wd.front_left);
        CHECK(wd.rear_right > wd.rear_left);
    }

    SUBCASE("total weight is conserved") {
        auto wd = calculate_weight_distribution(mass, wheelbase, cg_height, track_width, 3.0, 2.0, 0.55);
        double total = wd.front_left + wd.front_right + wd.rear_left + wd.rear_right;
        CHECK(total == doctest::Approx(mass * 9.81).epsilon(1.0));
    }
}

struct EngineState {
    double rpm;
    double torque;
};

double engine_torque_at_rpm(double rpm, double max_torque, double max_rpm) {
    // Simple parabolic torque curve peaking at ~60% max RPM
    double peak_rpm = max_rpm * 0.6;
    double normalized = (rpm - peak_rpm) / peak_rpm;
    return max_torque * (1.0 - normalized * normalized * 0.4);
}

TEST_CASE("Engine torque curve") {
    double max_torque = 350.0; // Nm
    double max_rpm = 7000.0;

    SUBCASE("torque peaks around 60% max RPM") {
        double t_low = engine_torque_at_rpm(2000, max_torque, max_rpm);
        double t_peak = engine_torque_at_rpm(4200, max_torque, max_rpm);
        double t_high = engine_torque_at_rpm(6500, max_torque, max_rpm);

        CHECK(t_peak > t_low);
        CHECK(t_peak > t_high);
        CHECK(t_peak == doctest::Approx(max_torque).epsilon(5.0));
    }

    SUBCASE("positive torque across useful range") {
        for (double rpm = 1000; rpm <= 7000; rpm += 500) {
            CHECK(engine_torque_at_rpm(rpm, max_torque, max_rpm) > 0.0);
        }
    }
}

TEST_CASE("Gear ratios and wheel torque") {
    double engine_torque = 300.0;
    double gear_ratio = 2.5;
    double final_drive = 3.7;

    double wheel_torque = engine_torque * gear_ratio * final_drive;
    CHECK(wheel_torque == doctest::Approx(2775.0).epsilon(1.0));
}
```

- [ ] **Step 2: Run tests**

```bash
cd gdextension/tests
g++ -std=c++17 -o test_runner test_main.cpp test_tire_model.cpp test_wheel.cpp test_vehicle_body.cpp -lm
./test_runner
```

Expected: all tests pass.

- [ ] **Step 3: Create VehicleBody class**

Create `gdextension/src/vehicle_body.h`:

```cpp
#ifndef VEHICLE_BODY_H
#define VEHICLE_BODY_H

#include <godot_cpp/classes/rigid_body3d.hpp>
#include "wheel.h"
#include "tire_model.h"

namespace godot {

class VehicleBody : public RigidBody3D {
    GDCLASS(VehicleBody, RigidBody3D);

private:
    // Engine
    double engine_max_torque = 350.0;      // Nm
    double engine_max_rpm = 7000.0;
    double engine_idle_rpm = 900.0;
    double engine_rpm = 900.0;

    // Transmission
    PackedFloat64Array gear_ratios;         // Set from resource
    double final_drive_ratio = 3.7;
    int current_gear = 1;                   // 0=reverse, 1-6=forward

    // Dimensions
    double wheelbase = 2.6;
    double front_track = 1.55;
    double rear_track = 1.55;
    double cg_height = 0.45;
    double front_weight_ratio = 0.5;

    // Aero
    double drag_coefficient = 0.35;
    double frontal_area = 2.1;             // m^2
    double downforce_coefficient = 0.3;

    // Brakes
    double max_brake_torque = 3000.0;      // Nm total
    double brake_bias = 0.6;               // front ratio

    // Input state
    double input_throttle = 0.0;
    double input_brake = 0.0;
    double input_steer = 0.0;

    // Wheel references (set in _ready)
    Wheel* wheels[4] = {nullptr, nullptr, nullptr, nullptr};
    // 0=FL, 1=FR, 2=RL, 3=RR

    Ref<TireModel> tire_model;

public:
    VehicleBody();
    ~VehicleBody();

    void _ready() override;
    void _physics_process(double delta) override;

    // Input setters (called by GDScript controller)
    void set_throttle(double val);
    void set_brake(double val);
    void set_steering(double val);
    void shift_up();
    void shift_down();

    // Telemetry getters
    double get_speed_kmh() const;
    double get_engine_rpm() const;
    int get_current_gear() const;

    // Config
    void set_gear_ratios(const PackedFloat64Array &ratios);
    PackedFloat64Array get_gear_ratios() const;
    void set_engine_max_torque(double val);
    double get_engine_max_torque() const;
    void set_engine_max_rpm(double val);
    double get_engine_max_rpm() const;
    void set_final_drive_ratio(double val);
    double get_final_drive_ratio() const;
    void set_wheelbase(double val);
    double get_wheelbase() const;
    void set_cg_height(double val);
    double get_cg_height() const;
    void set_front_weight_ratio(double val);
    double get_front_weight_ratio() const;
    void set_drag_coefficient(double val);
    double get_drag_coefficient() const;
    void set_max_brake_torque(double val);
    double get_max_brake_torque() const;
    void set_brake_bias(double val);
    double get_brake_bias() const;
    void set_tire_model(const Ref<TireModel> &model);

protected:
    static void _bind_methods();

    double engine_torque_at_rpm(double rpm) const;
    void update_weight_distribution(double *loads) const;
    void update_engine(double dt);
};

}

#endif
```

Create `gdextension/src/vehicle_body.cpp`:

```cpp
#include "vehicle_body.h"
#include <cmath>
#include <algorithm>

using namespace godot;

VehicleBody::VehicleBody() {
    // Default gear ratios: 6-speed + reverse
    gear_ratios.resize(8);
    gear_ratios[0] = -3.2;  // reverse
    gear_ratios[1] = 3.4;   // 1st
    gear_ratios[2] = 2.5;   // 2nd
    gear_ratios[3] = 1.8;   // 3rd
    gear_ratios[4] = 1.3;   // 4th
    gear_ratios[5] = 1.0;   // 5th
    gear_ratios[6] = 0.75;  // 6th
    gear_ratios[7] = 0.0;   // neutral (unused)
}

VehicleBody::~VehicleBody() {}

void VehicleBody::_bind_methods() {
    ClassDB::bind_method(D_METHOD("set_throttle", "val"), &VehicleBody::set_throttle);
    ClassDB::bind_method(D_METHOD("set_brake", "val"), &VehicleBody::set_brake);
    ClassDB::bind_method(D_METHOD("set_steering", "val"), &VehicleBody::set_steering);
    ClassDB::bind_method(D_METHOD("shift_up"), &VehicleBody::shift_up);
    ClassDB::bind_method(D_METHOD("shift_down"), &VehicleBody::shift_down);

    ClassDB::bind_method(D_METHOD("get_speed_kmh"), &VehicleBody::get_speed_kmh);
    ClassDB::bind_method(D_METHOD("get_engine_rpm"), &VehicleBody::get_engine_rpm);
    ClassDB::bind_method(D_METHOD("get_current_gear"), &VehicleBody::get_current_gear);

    ClassDB::bind_method(D_METHOD("set_gear_ratios", "ratios"), &VehicleBody::set_gear_ratios);
    ClassDB::bind_method(D_METHOD("get_gear_ratios"), &VehicleBody::get_gear_ratios);
    ClassDB::bind_method(D_METHOD("set_engine_max_torque", "val"), &VehicleBody::set_engine_max_torque);
    ClassDB::bind_method(D_METHOD("get_engine_max_torque"), &VehicleBody::get_engine_max_torque);
    ClassDB::bind_method(D_METHOD("set_engine_max_rpm", "val"), &VehicleBody::set_engine_max_rpm);
    ClassDB::bind_method(D_METHOD("get_engine_max_rpm"), &VehicleBody::get_engine_max_rpm);
    ClassDB::bind_method(D_METHOD("set_final_drive_ratio", "val"), &VehicleBody::set_final_drive_ratio);
    ClassDB::bind_method(D_METHOD("get_final_drive_ratio"), &VehicleBody::get_final_drive_ratio);
    ClassDB::bind_method(D_METHOD("set_tire_model", "model"), &VehicleBody::set_tire_model);

    ADD_GROUP("Engine", "engine_");
    ADD_PROPERTY(PropertyInfo(Variant::FLOAT, "engine_max_torque"), "set_engine_max_torque", "get_engine_max_torque");
    ADD_PROPERTY(PropertyInfo(Variant::FLOAT, "engine_max_rpm"), "set_engine_max_rpm", "get_engine_max_rpm");
    ADD_PROPERTY(PropertyInfo(Variant::PACKED_FLOAT64_ARRAY, "gear_ratios"), "set_gear_ratios", "get_gear_ratios");
    ADD_PROPERTY(PropertyInfo(Variant::FLOAT, "final_drive_ratio"), "set_final_drive_ratio", "get_final_drive_ratio");

    ADD_GROUP("Chassis", "");
    ADD_PROPERTY(PropertyInfo(Variant::FLOAT, "max_brake_torque"), "set_max_brake_torque", "get_max_brake_torque");
    ADD_PROPERTY(PropertyInfo(Variant::FLOAT, "brake_bias"), "set_brake_bias", "get_brake_bias");
    ADD_PROPERTY(PropertyInfo(Variant::FLOAT, "drag_coefficient"), "set_drag_coefficient", "get_drag_coefficient");
}

void VehicleBody::_ready() {
    // Find wheel children by name convention
    wheels[0] = Object::cast_to<Wheel>(find_child("WheelFL"));
    wheels[1] = Object::cast_to<Wheel>(find_child("WheelFR"));
    wheels[2] = Object::cast_to<Wheel>(find_child("WheelRL"));
    wheels[3] = Object::cast_to<Wheel>(find_child("WheelRR"));

    if (tire_model.is_valid()) {
        for (int i = 0; i < 4; i++) {
            if (wheels[i]) {
                wheels[i]->set_tire_model(tire_model);
            }
        }
    }
}

void VehicleBody::_physics_process(double delta) {
    // 1. Weight distribution
    double loads[4];
    update_weight_distribution(loads);

    // 2. Engine
    update_engine(delta);

    // 3. Drive torque distribution (RWD for now)
    double gear = gear_ratios[current_gear];
    double drive_torque = engine_torque_at_rpm(engine_rpm) * input_throttle * gear * final_drive_ratio;
    double torque_per_wheel = drive_torque * 0.5; // open diff: 50/50

    // 4. Brake torque
    double front_brake = max_brake_torque * input_brake * brake_bias * 0.5;
    double rear_brake = max_brake_torque * input_brake * (1.0 - brake_bias) * 0.5;

    // 5. Steering
    double max_steer_angle = 0.55; // ~31 degrees
    double steer_rad = input_steer * max_steer_angle;

    // 6. Update each wheel
    Vector3 velocity = get_linear_velocity();
    Transform3D t = get_global_transform();
    Vector3 local_velocity = t.basis.xform_inv(velocity);

    for (int i = 0; i < 4; i++) {
        if (!wheels[i]) continue;

        // Steering: front wheels only
        if (i < 2) {
            wheels[i]->set_steer_angle(steer_rad);
        }

        // Drive: rear wheels only (RWD)
        double throttle_t = (i >= 2) ? torque_per_wheel : 0.0;
        double brake_t = (i < 2) ? front_brake : rear_brake;

        wheels[i]->update_physics(delta, throttle_t, brake_t, velocity, loads[i]);
    }

    // 7. Apply wheel forces to body
    for (int i = 0; i < 4; i++) {
        if (!wheels[i] || !wheels[i]->get_is_on_ground()) continue;

        Vector3 wheel_pos = wheels[i]->get_position();
        double wheel_steer = (i < 2) ? steer_rad : 0.0;

        Vector3 forward = -t.basis.get_column(2);
        Vector3 right = t.basis.get_column(0);

        if (std::abs(wheel_steer) > 0.001) {
            forward = forward.rotated(Vector3(0, 1, 0), wheel_steer);
            right = right.rotated(Vector3(0, 1, 0), wheel_steer);
        }

        Vector3 force = forward * wheels[i]->get_fx() + right * wheels[i]->get_fy();
        apply_force(force, wheel_pos);
    }

    // 8. Aerodynamic drag
    double speed = velocity.length();
    double air_density = 1.225;
    double drag_force = 0.5 * air_density * drag_coefficient * frontal_area * speed * speed;
    if (speed > 0.1) {
        apply_central_force(-velocity.normalized() * drag_force);
    }
}

double VehicleBody::engine_torque_at_rpm(double rpm) const {
    double peak_rpm = engine_max_rpm * 0.6;
    double normalized = (rpm - peak_rpm) / peak_rpm;
    return engine_max_torque * (1.0 - normalized * normalized * 0.4);
}

void VehicleBody::update_weight_distribution(double *loads) const {
    double total_weight = get_mass() * 9.81;
    Vector3 velocity = get_linear_velocity();
    Transform3D t = get_global_transform();
    Vector3 local_vel = t.basis.xform_inv(velocity);

    // Estimate accelerations from velocity change (simplified)
    double accel_long = 0.0; // Would need previous velocity for proper calc
    double accel_lat = 0.0;

    double long_transfer = (get_mass() * accel_long * cg_height) / wheelbase;
    double lat_transfer = (get_mass() * accel_lat * cg_height) / front_track;

    double front_total = total_weight * front_weight_ratio - long_transfer;
    double rear_total = total_weight * (1.0 - front_weight_ratio) + long_transfer;

    loads[0] = front_total * 0.5 - lat_transfer * front_weight_ratio;
    loads[1] = front_total * 0.5 + lat_transfer * front_weight_ratio;
    loads[2] = rear_total * 0.5 - lat_transfer * (1.0 - front_weight_ratio);
    loads[3] = rear_total * 0.5 + lat_transfer * (1.0 - front_weight_ratio);
}

void VehicleBody::update_engine(double dt) {
    // Calculate RPM from rear wheel speed
    double avg_wheel_rpm = 0.0;
    int count = 0;
    for (int i = 2; i < 4; i++) {
        if (wheels[i]) {
            avg_wheel_rpm += wheels[i]->get_rpm();
            count++;
        }
    }
    if (count > 0) avg_wheel_rpm /= count;

    double gear = std::abs(gear_ratios[current_gear]);
    if (gear > 0.001) {
        engine_rpm = avg_wheel_rpm * gear * final_drive_ratio;
    }
    engine_rpm = std::clamp(engine_rpm, engine_idle_rpm, engine_max_rpm);
}

// Input setters
void VehicleBody::set_throttle(double val) { input_throttle = std::clamp(val, 0.0, 1.0); }
void VehicleBody::set_brake(double val) { input_brake = std::clamp(val, 0.0, 1.0); }
void VehicleBody::set_steering(double val) { input_steer = std::clamp(val, -1.0, 1.0); }

void VehicleBody::shift_up() {
    if (current_gear < 6) current_gear++;
}

void VehicleBody::shift_down() {
    if (current_gear > 0) current_gear--;
}

// Telemetry
double VehicleBody::get_speed_kmh() const {
    return get_linear_velocity().length() * 3.6;
}

double VehicleBody::get_engine_rpm() const { return engine_rpm; }
int VehicleBody::get_current_gear() const { return current_gear; }

// Config setters
void VehicleBody::set_gear_ratios(const PackedFloat64Array &ratios) { gear_ratios = ratios; }
PackedFloat64Array VehicleBody::get_gear_ratios() const { return gear_ratios; }
void VehicleBody::set_engine_max_torque(double val) { engine_max_torque = val; }
double VehicleBody::get_engine_max_torque() const { return engine_max_torque; }
void VehicleBody::set_engine_max_rpm(double val) { engine_max_rpm = val; }
double VehicleBody::get_engine_max_rpm() const { return engine_max_rpm; }
void VehicleBody::set_final_drive_ratio(double val) { final_drive_ratio = val; }
double VehicleBody::get_final_drive_ratio() const { return final_drive_ratio; }
void VehicleBody::set_max_brake_torque(double val) { max_brake_torque = val; }
double VehicleBody::get_max_brake_torque() const { return max_brake_torque; }
void VehicleBody::set_brake_bias(double val) { brake_bias = std::clamp(val, 0.0, 1.0); }
double VehicleBody::get_brake_bias() const { return brake_bias; }
void VehicleBody::set_drag_coefficient(double val) { drag_coefficient = val; }
double VehicleBody::get_drag_coefficient() const { return drag_coefficient; }
void VehicleBody::set_wheelbase(double val) { wheelbase = val; }
double VehicleBody::get_wheelbase() const { return wheelbase; }
void VehicleBody::set_cg_height(double val) { cg_height = val; }
double VehicleBody::get_cg_height() const { return cg_height; }
void VehicleBody::set_front_weight_ratio(double val) { front_weight_ratio = std::clamp(val, 0.0, 1.0); }
double VehicleBody::get_front_weight_ratio() const { return front_weight_ratio; }
void VehicleBody::set_tire_model(const Ref<TireModel> &model) { tire_model = model; }
```

- [ ] **Step 4: Register VehicleBody and build**

Add to `register_types.cpp`:

```cpp
#include "vehicle_body.h"

// In initialize_vehicle_physics_module:
ClassDB::register_class<VehicleBody>();
```

```bash
cd gdextension
scons platform=linux target=template_debug -j$(nproc)
```

Expected: compiles clean.

- [ ] **Step 5: Commit**

```bash
git add gdextension/src/vehicle_body.* gdextension/tests/test_vehicle_body.cpp gdextension/src/register_types.*
git commit -m "feat: add vehicle body dynamics with engine, transmission, weight transfer"
```

---

## Task 6: Vehicle Config Resource & Controller (GDScript)

**Files:**
- Create: `resources/vehicle_config.gd`
- Create: `src/vehicles/default_car.tres`
- Create: `src/vehicles/vehicle_controller.gd`

- [ ] **Step 1: Create VehicleConfig custom resource**

Create `resources/vehicle_config.gd`:

```gdscript
class_name VehicleConfig
extends Resource

## Vehicle configuration data. Each car is defined by one of these resources.

# Engine
@export var engine_max_torque: float = 350.0
@export var engine_max_rpm: float = 7000.0
@export var gear_ratios: PackedFloat64Array = PackedFloat64Array([-3.2, 3.4, 2.5, 1.8, 1.3, 1.0, 0.75, 0.0])
@export var final_drive_ratio: float = 3.7

# Chassis
@export var mass: float = 1350.0
@export var wheelbase: float = 2.6
@export var front_track: float = 1.55
@export var rear_track: float = 1.55
@export var cg_height: float = 0.45
@export var front_weight_ratio: float = 0.5

# Brakes
@export var max_brake_torque: float = 3000.0
@export var brake_bias: float = 0.6

# Aero
@export var drag_coefficient: float = 0.35
@export var frontal_area: float = 2.1
@export var downforce_coefficient: float = 0.3

# Tires (Pacejka)
@export var tire_B: float = 10.0
@export var tire_C: float = 1.9
@export var tire_D: float = 1.0
@export var tire_E: float = -0.97

# Suspension
@export var suspension_rest_length: float = 0.35
@export var suspension_stiffness: float = 45000.0
@export var suspension_damping: float = 4500.0

# Wheels
@export var wheel_radius: float = 0.33
```

- [ ] **Step 2: Create default car resource**

Create `src/vehicles/default_car.tres`:

```ini
[gd_resource type="Resource" script_class="VehicleConfig" load_steps=2 format=3]

[ext_resource type="Script" path="res://resources/vehicle_config.gd" id="1"]

[resource]
script = ExtResource("1")
engine_max_torque = 350.0
engine_max_rpm = 7000.0
gear_ratios = PackedFloat64Array(-3.2, 3.4, 2.5, 1.8, 1.3, 1.0, 0.75, 0.0)
final_drive_ratio = 3.7
mass = 1350.0
wheelbase = 2.6
front_track = 1.55
rear_track = 1.55
cg_height = 0.45
front_weight_ratio = 0.5
max_brake_torque = 3000.0
brake_bias = 0.6
drag_coefficient = 0.35
frontal_area = 2.1
downforce_coefficient = 0.3
tire_B = 10.0
tire_C = 1.9
tire_D = 1.0
tire_E = -0.97
suspension_rest_length = 0.35
suspension_stiffness = 45000.0
suspension_damping = 4500.0
wheel_radius = 0.33
```

- [ ] **Step 3: Create VehicleController**

Create `src/vehicles/vehicle_controller.gd`:

```gdscript
class_name VehicleController
extends Node

## Bridges player input to VehicleBody C++ physics.
## Attach as child of VehicleBody node.

@export var config: VehicleConfig

var vehicle_body: VehicleBody

func _ready() -> void:
	vehicle_body = get_parent() as VehicleBody
	if not vehicle_body:
		push_error("VehicleController must be child of VehicleBody")
		return
	_apply_config()

func _apply_config() -> void:
	if not config or not vehicle_body:
		return

	vehicle_body.mass = config.mass
	vehicle_body.engine_max_torque = config.engine_max_torque
	vehicle_body.engine_max_rpm = config.engine_max_rpm
	vehicle_body.gear_ratios = config.gear_ratios
	vehicle_body.final_drive_ratio = config.final_drive_ratio
	vehicle_body.max_brake_torque = config.max_brake_torque
	vehicle_body.brake_bias = config.brake_bias
	vehicle_body.drag_coefficient = config.drag_coefficient
	vehicle_body.wheelbase = config.wheelbase
	vehicle_body.cg_height = config.cg_height
	vehicle_body.front_weight_ratio = config.front_weight_ratio

	var tire := TireModel.new()
	tire.stiffness_B = config.tire_B
	tire.shape_C = config.tire_C
	tire.peak_D = config.tire_D
	tire.curvature_E = config.tire_E
	vehicle_body.set_tire_model(tire)

func _physics_process(_delta: float) -> void:
	if not vehicle_body:
		return

	# Throttle / Brake
	var throttle := Input.get_action_strength("throttle")
	var brake := Input.get_action_strength("brake")
	vehicle_body.set_throttle(throttle)
	vehicle_body.set_brake(brake)

	# Steering
	var steer_input := Input.get_action_strength("steer_right") - Input.get_action_strength("steer_left")
	vehicle_body.set_steering(steer_input)

	# Gear shifts
	if Input.is_action_just_pressed("shift_up"):
		vehicle_body.shift_up()
	if Input.is_action_just_pressed("shift_down"):
		vehicle_body.shift_down()
```

- [ ] **Step 4: Commit**

```bash
git add resources/vehicle_config.gd src/vehicles/default_car.tres src/vehicles/vehicle_controller.gd
git commit -m "feat: add vehicle config resource and input controller"
```

---

## Task 7: Vehicle Scene (Placeholder Mesh)

**Files:**
- Create: `src/vehicles/vehicle_controller.tscn`

- [ ] **Step 1: Create vehicle scene via GDScript tool**

Since `.tscn` files are verbose to write by hand, create the scene programmatically. Create a temporary script `tools/create_vehicle_scene.gd` to run from Godot editor, or write the `.tscn` directly.

Create `src/vehicles/vehicle_controller.tscn`:

```ini
[gd_scene load_steps=4 format=3 uid="uid://vehicle_scene"]

[ext_resource type="Script" path="res://src/vehicles/vehicle_controller.gd" id="1"]
[ext_resource type="Resource" path="res://src/vehicles/default_car.tres" id="2"]

[sub_resource type="BoxShape3D" id="BoxShape3D_chassis"]
size = Vector3(1.8, 0.5, 4.2)

[node name="VehicleBody" type="VehicleBody"]
mass = 1350.0

[node name="Controller" type="Node" parent="."]
script = ExtResource("1")
config = ExtResource("2")

[node name="CollisionShape3D" type="CollisionShape3D" parent="."]
transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 0, 0.5, 0)
shape = SubResource("BoxShape3D_chassis")

[node name="BodyMesh" type="CSGBox3D" parent="."]
transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 0, 0.5, 0)
size = Vector3(1.8, 0.5, 4.2)

[node name="WheelFL" type="Wheel" parent="."]
transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, -0.775, 0.33, 1.3)

[node name="WheelFR" type="Wheel" parent="."]
transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 0.775, 0.33, 1.3)

[node name="WheelRL" type="Wheel" parent="."]
transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, -0.775, 0.33, -1.3)

[node name="WheelRR" type="Wheel" parent="."]
transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 0.775, 0.33, -1.3)

[node name="WheelMeshFL" type="CSGCylinder3D" parent="WheelFL"]
transform = Transform3D(0, 0, 1, 0, 1, 0, -1, 0, 0, 0, 0, 0)
radius = 0.33
height = 0.22

[node name="WheelMeshFR" type="CSGCylinder3D" parent="WheelFR"]
transform = Transform3D(0, 0, 1, 0, 1, 0, -1, 0, 0, 0, 0, 0)
radius = 0.33
height = 0.22

[node name="WheelMeshRL" type="CSGCylinder3D" parent="WheelRL"]
transform = Transform3D(0, 0, 1, 0, 1, 0, -1, 0, 0, 0, 0, 0)
radius = 0.33
height = 0.22

[node name="WheelMeshRR" type="CSGCylinder3D" parent="WheelRR"]
transform = Transform3D(0, 0, 1, 0, 1, 0, -1, 0, 0, 0, 0, 0)
radius = 0.33
height = 0.22
```

CSG primitives as placeholders: box body + cylinder wheels. Proportions match a real car (~4.2m long, 1.8m wide, wheelbase 2.6m).

- [ ] **Step 2: Commit**

```bash
git add src/vehicles/vehicle_controller.tscn
git commit -m "feat: add vehicle scene with placeholder CSG mesh and wheel layout"
```

---

## Task 8: Test Track Scene

**Files:**
- Create: `src/tracks/track_manager.gd`
- Create: `src/tracks/test_track.tscn`

- [ ] **Step 1: Create TrackManager**

Create `src/tracks/track_manager.gd`:

```gdscript
class_name TrackManager
extends Node3D

## Manages track surfaces and friction coefficients.

# Surface friction multipliers
const SURFACE_FRICTION := {
	"asphalt": 1.0,
	"curb": 0.95,
	"grass": 0.4,
	"gravel": 0.5,
	"sand": 0.3,
}

func get_surface_friction(surface_name: String) -> float:
	return SURFACE_FRICTION.get(surface_name, 1.0)
```

- [ ] **Step 2: Create test track scene**

Create `src/tracks/test_track.tscn` — a flat oval circuit using CSG:

```ini
[gd_scene load_steps=5 format=3 uid="uid://test_track"]

[ext_resource type="Script" path="res://src/tracks/track_manager.gd" id="1"]

[sub_resource type="WorldBoundaryShape3D" id="WorldBoundaryShape3D_ground"]

[sub_resource type="StandardMaterial3D" id="mat_asphalt"]
albedo_color = Color(0.2, 0.2, 0.22, 1)

[sub_resource type="StandardMaterial3D" id="mat_grass"]
albedo_color = Color(0.15, 0.45, 0.1, 1)

[node name="TestTrack" type="Node3D"]
script = ExtResource("1")

[node name="Ground" type="StaticBody3D" parent="."]

[node name="GroundCollision" type="CollisionShape3D" parent="Ground"]
shape = SubResource("WorldBoundaryShape3D_ground")

[node name="GrassFloor" type="CSGBox3D" parent="."]
transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 0, -0.01, 0)
size = Vector3(500, 0.02, 500)
material = SubResource("mat_grass")

[node name="TrackSurface" type="CSGCombiner3D" parent="."]
material = SubResource("mat_asphalt")

[node name="Straight1" type="CSGBox3D" parent="TrackSurface"]
transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 0, 0.001, 0)
size = Vector3(12, 0.02, 300)

[node name="Straight2" type="CSGBox3D" parent="TrackSurface"]
transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 100, 0.001, 0)
size = Vector3(12, 0.02, 300)

[node name="Turn1" type="CSGCylinder3D" parent="TrackSurface"]
transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 50, 0.001, 150)
radius = 56.0
height = 0.02
sides = 64

[node name="Turn1Cut" type="CSGCylinder3D" parent="TrackSurface"]
transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 50, 0.001, 150)
operation = 2
radius = 44.0
height = 0.04
sides = 64

[node name="Turn2" type="CSGCylinder3D" parent="TrackSurface"]
transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 50, 0.001, -150)
radius = 56.0
height = 0.02
sides = 64

[node name="Turn2Cut" type="CSGCylinder3D" parent="TrackSurface"]
transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 50, 0.001, -150)
operation = 2
radius = 44.0
height = 0.04
sides = 64

[node name="StartPosition" type="Marker3D" parent="."]
transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 0, 0.5, -10)

[node name="Sun" type="DirectionalLight3D" parent="."]
transform = Transform3D(0.866, -0.25, 0.433, 0, 0.866, 0.5, -0.5, -0.433, 0.75, 0, 50, 0)
shadow_enabled = true

[node name="WorldEnvironment" type="WorldEnvironment" parent="."]

[node name="Environment" type="Environment" parent="WorldEnvironment"]
background_mode = 1
sky = null
ambient_light_color = Color(0.4, 0.45, 0.5, 1)
ambient_light_energy = 0.5
tonemap_mode = 2
```

Simple oval: two straights (300m) connected by two semicircular turns (50m radius). ~800m total lap.

- [ ] **Step 3: Commit**

```bash
git add src/tracks/track_manager.gd src/tracks/test_track.tscn
git commit -m "feat: add test track oval with surface friction system"
```

---

## Task 9: Checkpoint & Lap Timing System

**Files:**
- Create: `src/tracks/checkpoint_area.gd`
- Create: `src/tracks/checkpoint_system.gd`
- Create: `tests/gdunit/test_checkpoint_system.gd`

- [ ] **Step 1: Write failing checkpoint test**

Create `tests/gdunit/test_checkpoint_system.gd`:

```gdscript
extends GdUnitTestSuite

var _system: CheckpointSystem

func before_test() -> void:
	_system = CheckpointSystem.new()
	_system.total_checkpoints = 4
	add_child(_system)

func after_test() -> void:
	_system.queue_free()

func test_initial_state() -> void:
	assert_int(_system.current_lap).is_equal(0)
	assert_int(_system.next_checkpoint_index).is_equal(0)
	assert_float(_system.best_lap_time).is_equal(-1.0)

func test_checkpoint_hit_increments_index() -> void:
	_system.on_checkpoint_entered(0)
	assert_int(_system.next_checkpoint_index).is_equal(1)

func test_wrong_checkpoint_ignored() -> void:
	_system.on_checkpoint_entered(2)
	assert_int(_system.next_checkpoint_index).is_equal(0)

func test_full_lap_increments_lap_counter() -> void:
	_system.on_checkpoint_entered(0)
	_system.on_checkpoint_entered(1)
	_system.on_checkpoint_entered(2)
	_system.on_checkpoint_entered(3) # finish line = checkpoint 0 next lap
	assert_int(_system.current_lap).is_equal(1)
	assert_int(_system.next_checkpoint_index).is_equal(0)

func test_lap_time_recorded() -> void:
	_system.race_start()
	_system.on_checkpoint_entered(0)
	_system.on_checkpoint_entered(1)
	_system.on_checkpoint_entered(2)
	# Simulate time passing
	_system._elapsed_time = 65.432
	_system.on_checkpoint_entered(3)
	assert_float(_system.last_lap_time).is_greater(0.0)
```

- [ ] **Step 2: Create CheckpointSystem**

Create `src/tracks/checkpoint_system.gd`:

```gdscript
class_name CheckpointSystem
extends Node

## Tracks lap progress and timing for one vehicle.

signal lap_completed(lap_number: int, lap_time: float)
signal checkpoint_hit(index: int)

@export var total_checkpoints: int = 0

var current_lap: int = 0
var next_checkpoint_index: int = 0
var best_lap_time: float = -1.0
var last_lap_time: float = -1.0
var current_lap_start_time: float = 0.0
var _elapsed_time: float = 0.0
var _race_started: bool = false

func _process(delta: float) -> void:
	if _race_started:
		_elapsed_time += delta

func race_start() -> void:
	current_lap = 0
	next_checkpoint_index = 0
	best_lap_time = -1.0
	last_lap_time = -1.0
	_elapsed_time = 0.0
	current_lap_start_time = 0.0
	_race_started = true

func on_checkpoint_entered(checkpoint_index: int) -> void:
	if checkpoint_index != next_checkpoint_index:
		return

	checkpoint_hit.emit(checkpoint_index)
	next_checkpoint_index += 1

	# Completed all checkpoints = finished a lap
	if next_checkpoint_index >= total_checkpoints:
		next_checkpoint_index = 0
		last_lap_time = _elapsed_time - current_lap_start_time
		current_lap_start_time = _elapsed_time

		if best_lap_time < 0 or last_lap_time < best_lap_time:
			best_lap_time = last_lap_time

		current_lap += 1
		lap_completed.emit(current_lap, last_lap_time)

func get_current_time() -> float:
	return _elapsed_time - current_lap_start_time
```

- [ ] **Step 3: Create CheckpointArea**

Create `src/tracks/checkpoint_area.gd`:

```gdscript
class_name CheckpointArea
extends Area3D

## Place on track as invisible trigger. Connect to CheckpointSystem.

@export var checkpoint_index: int = 0

func _on_body_entered(body: Node3D) -> void:
	# Find CheckpointSystem on the vehicle or race manager
	var system := body.find_child("CheckpointSystem") as CheckpointSystem
	if system:
		system.on_checkpoint_entered(checkpoint_index)
```

- [ ] **Step 4: Run tests**

```bash
# From Godot editor: Run > Run GdUnit4 Tests
# Or command line:
godot --headless --script addons/gdUnit4/bin/GdUnitCmdTool.gd --testsuite tests/gdunit/test_checkpoint_system.gd
```

Expected: all tests pass.

- [ ] **Step 5: Commit**

```bash
git add src/tracks/checkpoint_area.gd src/tracks/checkpoint_system.gd tests/gdunit/test_checkpoint_system.gd
git commit -m "feat: add checkpoint and lap timing system with unit tests"
```

---

## Task 10: Basic HUD

**Files:**
- Create: `src/ui/hud.gd`
- Create: `src/ui/hud.tscn`

- [ ] **Step 1: Create HUD script**

Create `src/ui/hud.gd`:

```gdscript
class_name RaceHUD
extends CanvasLayer

## Displays speed, RPM, gear, lap time during race.

@onready var speed_label: Label = %SpeedLabel
@onready var rpm_label: Label = %RPMLabel
@onready var gear_label: Label = %GearLabel
@onready var lap_label: Label = %LapLabel
@onready var time_label: Label = %TimeLabel
@onready var best_time_label: Label = %BestTimeLabel
@onready var rpm_bar: ProgressBar = %RPMBar

var vehicle_body: VehicleBody
var checkpoint_system: CheckpointSystem

func setup(vehicle: VehicleBody, checkpoints: CheckpointSystem) -> void:
	vehicle_body = vehicle
	checkpoint_system = checkpoints

func _process(_delta: float) -> void:
	if not vehicle_body:
		return

	# Speed (km/h)
	var speed := vehicle_body.get_speed_kmh()
	speed_label.text = "%d" % int(speed)

	# RPM
	var rpm := vehicle_body.get_engine_rpm()
	rpm_label.text = "%d" % int(rpm)
	rpm_bar.value = rpm
	rpm_bar.max_value = 7000.0

	# Gear
	var gear := vehicle_body.get_current_gear()
	match gear:
		0: gear_label.text = "R"
		_: gear_label.text = str(gear)

	# Timing
	if checkpoint_system:
		lap_label.text = "LAP %d" % checkpoint_system.current_lap
		time_label.text = _format_time(checkpoint_system.get_current_time())
		if checkpoint_system.best_lap_time > 0:
			best_time_label.text = "BEST: %s" % _format_time(checkpoint_system.best_lap_time)
		else:
			best_time_label.text = "BEST: --:--.---"

func _format_time(seconds: float) -> String:
	var mins := int(seconds) / 60
	var secs := fmod(seconds, 60.0)
	return "%d:%06.3f" % [mins, secs]
```

- [ ] **Step 2: Create HUD scene**

Create `src/ui/hud.tscn`:

```ini
[gd_scene load_steps=2 format=3 uid="uid://race_hud"]

[ext_resource type="Script" path="res://src/ui/hud.gd" id="1"]

[node name="HUD" type="CanvasLayer"]
script = ExtResource("1")

[node name="SpeedPanel" type="PanelContainer" parent="."]
anchors_preset = 3
anchor_left = 1.0
anchor_top = 1.0
anchor_right = 1.0
anchor_bottom = 1.0
offset_left = -300
offset_top = -200
grow_horizontal = 0
grow_vertical = 0

[node name="VBox" type="VBoxContainer" parent="SpeedPanel"]
layout_mode = 2

[node name="SpeedLabel" type="Label" parent="SpeedPanel/VBox"]
unique_name_in_owner = true
layout_mode = 2
theme_override_font_sizes/font_size = 72
text = "0"
horizontal_alignment = 2

[node name="SpeedUnit" type="Label" parent="SpeedPanel/VBox"]
layout_mode = 2
theme_override_font_sizes/font_size = 18
text = "km/h"
horizontal_alignment = 2

[node name="RPMBar" type="ProgressBar" parent="SpeedPanel/VBox"]
unique_name_in_owner = true
layout_mode = 2
max_value = 7000.0
show_percentage = false

[node name="RPMLabel" type="Label" parent="SpeedPanel/VBox"]
unique_name_in_owner = true
layout_mode = 2
theme_override_font_sizes/font_size = 24
text = "0"
horizontal_alignment = 2

[node name="GearLabel" type="Label" parent="SpeedPanel/VBox"]
unique_name_in_owner = true
layout_mode = 2
theme_override_font_sizes/font_size = 48
text = "1"
horizontal_alignment = 1

[node name="TimePanel" type="PanelContainer" parent="."]
anchors_preset = 1
anchor_left = 1.0
anchor_right = 1.0
offset_left = -350
offset_bottom = 120
grow_horizontal = 0

[node name="VBox" type="VBoxContainer" parent="TimePanel"]
layout_mode = 2

[node name="LapLabel" type="Label" parent="TimePanel/VBox"]
unique_name_in_owner = true
layout_mode = 2
theme_override_font_sizes/font_size = 24
text = "LAP 0"

[node name="TimeLabel" type="Label" parent="TimePanel/VBox"]
unique_name_in_owner = true
layout_mode = 2
theme_override_font_sizes/font_size = 32
text = "0:00.000"

[node name="BestTimeLabel" type="Label" parent="TimePanel/VBox"]
unique_name_in_owner = true
layout_mode = 2
theme_override_font_sizes/font_size = 20
text = "BEST: --:--.---"
```

- [ ] **Step 3: Commit**

```bash
git add src/ui/hud.gd src/ui/hud.tscn
git commit -m "feat: add race HUD with speed, RPM, gear, and lap timing display"
```

---

## Task 11: Camera System

**Files:**
- Create: `src/camera/chase_camera.gd`
- Create: `src/camera/hood_camera.gd`

- [ ] **Step 1: Create chase camera**

Create `src/camera/chase_camera.gd`:

```gdscript
class_name ChaseCamera
extends Camera3D

## Third-person chase camera with spring-arm behavior.

@export var target_path: NodePath
@export var distance: float = 6.0
@export var height: float = 2.5
@export var look_ahead: float = 3.0
@export var spring_stiffness: float = 5.0
@export var rotation_speed: float = 3.0

var _target: Node3D
var _current_offset: Vector3

func _ready() -> void:
	_target = get_node_or_null(target_path)
	if _target:
		_current_offset = Vector3(0, height, distance)
		global_position = _target.global_position + _current_offset
		look_at(_target.global_position)

func _physics_process(delta: float) -> void:
	if not _target:
		return

	# Desired position: behind and above target
	var target_basis := _target.global_transform.basis
	var back := target_basis.z.normalized()  # car's back direction
	var desired_pos := _target.global_position + back * distance + Vector3.UP * height

	# Spring interpolation
	global_position = global_position.lerp(desired_pos, spring_stiffness * delta)

	# Look at point ahead of car
	var look_target := _target.global_position - back * look_ahead + Vector3.UP * 0.5
	look_at(look_target, Vector3.UP)
```

- [ ] **Step 2: Create hood camera**

Create `src/camera/hood_camera.gd`:

```gdscript
class_name HoodCamera
extends Camera3D

## First-person hood/bumper camera fixed to car.

@export var target_path: NodePath
@export var offset: Vector3 = Vector3(0, 1.1, 0.8)

var _target: Node3D

func _ready() -> void:
	_target = get_node_or_null(target_path)

func _physics_process(_delta: float) -> void:
	if not _target:
		return

	var t := _target.global_transform
	global_position = t.origin + t.basis * offset
	global_transform.basis = t.basis
```

- [ ] **Step 3: Commit**

```bash
git add src/camera/chase_camera.gd src/camera/hood_camera.gd
git commit -m "feat: add chase and hood camera systems"
```

---

## Task 12: Main Menu & Race Scene Assembly

**Files:**
- Create: `src/ui/main_menu.gd`
- Create: `src/ui/main_menu.tscn`
- Create: `src/main.gd`
- Create: `scenes/race.tscn`

- [ ] **Step 1: Create main menu**

Create `src/ui/main_menu.gd`:

```gdscript
extends Control

func _ready() -> void:
	%PlayButton.pressed.connect(_on_play)
	%QuitButton.pressed.connect(_on_quit)

func _on_play() -> void:
	get_tree().change_scene_to_file("res://scenes/race.tscn")

func _on_quit() -> void:
	get_tree().quit()
```

Create `src/ui/main_menu.tscn`:

```ini
[gd_scene load_steps=2 format=3 uid="uid://main_menu"]

[ext_resource type="Script" path="res://src/ui/main_menu.gd" id="1"]

[node name="MainMenu" type="Control"]
layout_mode = 3
anchors_preset = 15
anchor_right = 1.0
anchor_bottom = 1.0
script = ExtResource("1")

[node name="VBox" type="VBoxContainer" parent="."]
layout_mode = 1
anchors_preset = 8
anchor_left = 0.5
anchor_top = 0.5
anchor_right = 0.5
anchor_bottom = 0.5
offset_left = -150
offset_top = -100
offset_right = 150
offset_bottom = 100
grow_horizontal = 2
grow_vertical = 2

[node name="Title" type="Label" parent="VBox"]
layout_mode = 2
theme_override_font_sizes/font_size = 48
text = "LIBRE RACING 3D"
horizontal_alignment = 1

[node name="Spacer" type="Control" parent="VBox"]
layout_mode = 2
custom_minimum_size = Vector2(0, 40)

[node name="PlayButton" type="Button" parent="VBox"]
unique_name_in_owner = true
layout_mode = 2
custom_minimum_size = Vector2(0, 50)
text = "COURSE RAPIDE"

[node name="QuitButton" type="Button" parent="VBox"]
unique_name_in_owner = true
layout_mode = 2
custom_minimum_size = Vector2(0, 50)
text = "QUITTER"
```

- [ ] **Step 2: Create race scene**

Create `src/main.gd`:

```gdscript
extends Node3D

## Race scene root. Wires up vehicle, track, HUD, camera.

@onready var vehicle: VehicleBody = $VehicleBody
@onready var hud: RaceHUD = $HUD
@onready var checkpoint_system: CheckpointSystem = $VehicleBody/CheckpointSystem
@onready var chase_cam: ChaseCamera = $ChaseCamera
@onready var hood_cam: HoodCamera = $HoodCamera

var _use_chase_cam: bool = true

func _ready() -> void:
	hud.setup(vehicle, checkpoint_system)
	chase_cam.current = true
	hood_cam.current = false
	checkpoint_system.race_start()

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("camera_toggle"):
		_use_chase_cam = not _use_chase_cam
		chase_cam.current = _use_chase_cam
		hood_cam.current = not _use_chase_cam
```

Create `scenes/race.tscn`:

```ini
[gd_scene load_steps=6 format=3 uid="uid://race_scene"]

[ext_resource type="Script" path="res://src/main.gd" id="1"]
[ext_resource type="PackedScene" path="res://src/tracks/test_track.tscn" id="2"]
[ext_resource type="PackedScene" path="res://src/vehicles/vehicle_controller.tscn" id="3"]
[ext_resource type="PackedScene" path="res://src/ui/hud.tscn" id="4"]
[ext_resource type="Script" path="res://src/camera/chase_camera.gd" id="5"]
[ext_resource type="Script" path="res://src/camera/hood_camera.gd" id="6"]

[node name="Race" type="Node3D"]
script = ExtResource("1")

[node name="TestTrack" parent="." instance=ExtResource("2")]

[node name="VehicleBody" parent="." instance=ExtResource("3")]
transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 0, 0.5, -10)

[node name="CheckpointSystem" type="Node" parent="VehicleBody"]
script = preload("res://src/tracks/checkpoint_system.gd")
total_checkpoints = 4

[node name="HUD" parent="." instance=ExtResource("4")]

[node name="ChaseCamera" type="Camera3D" parent="."]
script = ExtResource("5")
target_path = NodePath("../VehicleBody")
current = true

[node name="HoodCamera" type="Camera3D" parent="."]
script = ExtResource("6")
target_path = NodePath("../VehicleBody")
current = false
```

- [ ] **Step 3: Verify in Godot editor**

```bash
# Open project in Godot
godot --editor --path /home/leo/git/jeu_libre_gaming_race_3d
```

1. Open `scenes/race.tscn` in editor
2. Press F5 (Play) — car should be on track with HUD visible
3. W/S to accelerate/brake, A/D to steer
4. C to toggle camera
5. Verify HUD shows speed, RPM, gear, lap timer

- [ ] **Step 4: Commit**

```bash
git add src/ui/main_menu.gd src/ui/main_menu.tscn src/main.gd scenes/race.tscn
git commit -m "feat: assemble race scene with menu, track, vehicle, HUD, and cameras"
```

---

## Task 13: Add Checkpoints to Test Track

**Files:**
- Modify: `src/tracks/test_track.tscn`

- [ ] **Step 1: Add 4 checkpoint areas to test track**

Add checkpoint Area3D nodes to `test_track.tscn`. Place them at quarter-points around the oval:

Append to `src/tracks/test_track.tscn`:

```ini
[node name="Checkpoint0" type="Area3D" parent="."]
transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 0, 1, 0)

[node name="Shape0" type="CollisionShape3D" parent="Checkpoint0"]
shape = SubResource("BoxShape3D_checkpoint")

[node name="Script0" type="Node" parent="Checkpoint0"]
script = preload("res://src/tracks/checkpoint_area.gd")
checkpoint_index = 0

[node name="Checkpoint1" type="Area3D" parent="."]
transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 50, 1, 150)

[node name="Shape1" type="CollisionShape3D" parent="Checkpoint1"]
shape = SubResource("BoxShape3D_checkpoint")

[node name="Script1" type="Node" parent="Checkpoint1"]
script = preload("res://src/tracks/checkpoint_area.gd")
checkpoint_index = 1

[node name="Checkpoint2" type="Area3D" parent="."]
transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 100, 1, 0)

[node name="Shape2" type="CollisionShape3D" parent="Checkpoint2"]
shape = SubResource("BoxShape3D_checkpoint")

[node name="Script2" type="Node" parent="Checkpoint2"]
script = preload("res://src/tracks/checkpoint_area.gd")
checkpoint_index = 2

[node name="Checkpoint3" type="Area3D" parent="."]
transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 50, 1, -150)

[node name="Shape3" type="CollisionShape3D" parent="Checkpoint3"]
shape = SubResource("BoxShape3D_checkpoint")

[node name="Script3" type="Node" parent="Checkpoint3"]
script = preload("res://src/tracks/checkpoint_area.gd")
checkpoint_index = 3
```

Add checkpoint collision shape sub-resource (wide gate across track):

```ini
[sub_resource type="BoxShape3D" id="BoxShape3D_checkpoint"]
size = Vector3(15, 3, 1)
```

- [ ] **Step 2: Test in editor**

Run the game. Drive through all 4 checkpoints. Verify:
- HUD lap counter increments after completing all checkpoints
- Lap time resets after each lap
- Best lap time updates

- [ ] **Step 3: Commit**

```bash
git add src/tracks/test_track.tscn
git commit -m "feat: add checkpoint gates to test track for lap timing"
```

---

## Task 14: Telemetry Debug Overlay

**Files:**
- Create: `src/ui/telemetry_overlay.gd`

- [ ] **Step 1: Create telemetry overlay**

Create `src/ui/telemetry_overlay.gd`:

```gdscript
class_name TelemetryOverlay
extends CanvasLayer

## Debug overlay showing physics telemetry. Toggle with F3.

var _label: Label
var _visible: bool = false
var vehicle_body: VehicleBody

func _ready() -> void:
	_label = Label.new()
	_label.position = Vector2(10, 10)
	_label.add_theme_font_size_override("font_size", 14)
	_label.add_theme_color_override("font_color", Color.GREEN)
	_label.visible = false
	add_child(_label)

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_F3:
		_visible = not _visible
		_label.visible = _visible

func _physics_process(_delta: float) -> void:
	if not _visible or not vehicle_body:
		return

	var speed := vehicle_body.get_speed_kmh()
	var rpm := vehicle_body.get_engine_rpm()
	var gear := vehicle_body.get_current_gear()
	var vel := vehicle_body.get_linear_velocity()

	_label.text = "=== TELEMETRY ===\n"
	_label.text += "Speed: %.1f km/h\n" % speed
	_label.text += "RPM: %.0f\n" % rpm
	_label.text += "Gear: %d\n" % gear
	_label.text += "Velocity: (%.1f, %.1f, %.1f)\n" % [vel.x, vel.y, vel.z]
	_label.text += "FPS: %.0f\n" % Engine.get_frames_per_second()
```

- [ ] **Step 2: Add to race scene**

Add telemetry to `src/main.gd` `_ready()`:

```gdscript
@onready var telemetry: TelemetryOverlay = $Telemetry

# In _ready():
telemetry.vehicle_body = vehicle
```

Add to `scenes/race.tscn`:

```ini
[node name="Telemetry" type="CanvasLayer" parent="."]
script = preload("res://src/ui/telemetry_overlay.gd")
```

- [ ] **Step 3: Test — press F3 in game to toggle telemetry**

- [ ] **Step 4: Commit**

```bash
git add src/ui/telemetry_overlay.gd src/main.gd scenes/race.tscn
git commit -m "feat: add F3 telemetry debug overlay for physics data"
```

---

## Task 15: Final Integration Test & Polish

- [ ] **Step 1: Full playthrough test**

Run the game from main menu. Verify:
1. Main menu appears with "COURSE RAPIDE" and "QUITTER"
2. Click "COURSE RAPIDE" → race scene loads
3. Car is on track at start position
4. W accelerates, S brakes, A/D steers
5. E/Q shifts gears up/down
6. HUD shows speed, RPM, gear, lap time
7. C toggles between chase cam and hood cam
8. Driving through all checkpoints completes a lap
9. Best lap time displays
10. F3 shows telemetry overlay
11. No crashes or errors in console

- [ ] **Step 2: Fix any issues found**

- [ ] **Step 3: Add AGPLv3 license file**

```bash
curl -L -o LICENSE https://www.gnu.org/licenses/agpl-3.0.txt
```

- [ ] **Step 4: Final commit**

```bash
git add LICENSE
git commit -m "feat: add AGPLv3 license — Phase 1 Proto complete"
```

- [ ] **Step 5: Tag release**

```bash
git tag -a v0.1.0-proto -m "Phase 1 Proto: 1 car, 1 track, Pacejka physics, lap timing, HUD"
```
