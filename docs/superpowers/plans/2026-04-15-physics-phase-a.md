# Physics Phase A — Speed Dreams Port Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Port the core physics from Speed Dreams (simuv5) to replace our simplified physics, achieving realistic tire grip, suspension behavior, and anti-roll bar stability.

**Architecture:** Replace TireModel, Wheel suspension, and VehicleBody force application with formulas extracted from Speed Dreams simuv5. Keep GDExtension architecture, keep Godot RigidBody3D integration. C++ standalone tests for all physics math.

**Tech Stack:** C++17 (GDExtension), doctest, Godot 4.4

**Reference:** `/home/leo/git/speed-dreams-code/src/modules/simu/simuv5/` (GPL licensed, our project is AGPLv3 — compatible)

---

## File Structure

```
gdextension/
├── src/
│   ├── tire_model.h          # REWRITE — Pacejka + load sensitivity
│   ├── tire_model.cpp         # REWRITE
│   ├── suspension.h           # NEW — 2-stage damper from Speed Dreams
│   ├── suspension.cpp         # NEW
│   ├── wheel.h                # MODIFY — use new suspension + tire
│   ├── wheel.cpp              # MODIFY
│   ├── vehicle_body.h         # MODIFY — ARB, remove self-righting hack
│   ├── vehicle_body.cpp       # MODIFY
│   └── register_types.cpp     # No change needed
├── tests/
│   ├── test_tire_model.cpp    # REWRITE
│   ├── test_suspension.cpp    # NEW
│   ├── test_wheel.cpp         # REWRITE
│   └── test_vehicle_body.cpp  # UPDATE
```

---

## Task 1: Tire Model — Speed Dreams Pacejka + Load Sensitivity

**Files:**
- Rewrite: `gdextension/src/tire_model.h`
- Rewrite: `gdextension/src/tire_model.cpp`
- Rewrite: `gdextension/tests/test_tire_model.cpp`

**Source reference:** `speed-dreams-code/src/modules/simu/simuv5/wheel.cpp` lines 729-798

Speed Dreams Magic Formula:
```
Bx = B * slip
F = sin(C * atan(Bx * (1 - E) + E * atan(Bx)))
mu = mu_base * (lfMin + (lfMax - lfMin) * exp(lfK * Fz / opLoad))
F_total = F * Fz * mu * surface_friction
```

Force split:
```
Ft = -F_total * sx / s  (longitudinal)
Fn = -F_total * sy / s  (lateral)
```

Where sx = longitudinal slip, sy = sin(slip_angle), s = sqrt(sx² + sy²)

- [ ] **Step 1: Write new tire model tests**

Create `gdextension/tests/test_tire_model.cpp`:

```cpp
#include "doctest.h"
#include <cmath>
#include <algorithm>

// Standalone tire model matching Speed Dreams simuv5/wheel.cpp:731-757
struct SDTireParams {
    double mfB = 10.0;    // stiffness
    double mfC = 1.9;     // shape
    double mfE = -0.97;   // curvature
    double mu = 1.0;      // base friction coefficient
    double lfMin = 0.8;   // load sensitivity min
    double lfMax = 1.1;   // load sensitivity max
    double lfK = -3.0;    // load sensitivity rate
    double opLoad = 4000.0; // optimal load (N)
};

struct SDTireResult {
    double fx;  // longitudinal force
    double fy;  // lateral force
};

double sd_magic_formula(double slip, const SDTireParams& p) {
    double capped = std::min(std::abs(slip), 150.0);
    double Bx = p.mfB * capped;
    return sin(p.mfC * atan(Bx * (1.0 - p.mfE) + p.mfE * atan(Bx)));
}

double sd_load_sensitivity(double Fz, const SDTireParams& p) {
    return p.mu * (p.lfMin + (p.lfMax - p.lfMin) * exp(p.lfK * Fz / p.opLoad));
}

SDTireResult sd_tire_forces(
    double sx, double sy, double Fz,
    double surface_friction, const SDTireParams& p
) {
    double s = sqrt(sx * sx + sy * sy);
    double F = sd_magic_formula(s, p);
    double mu = sd_load_sensitivity(Fz, p);
    double total = F * Fz * mu * surface_friction;

    SDTireResult r;
    if (s > 0.000001) {
        r.fx = -total * sx / s;
        r.fy = -total * sy / s;
    } else {
        r.fx = 0.0;
        r.fy = 0.0;
    }
    return r;
}

TEST_CASE("Speed Dreams Magic Formula") {
    SDTireParams p;

    SUBCASE("zero slip = zero force") {
        double F = sd_magic_formula(0.0, p);
        CHECK(F == doctest::Approx(0.0).epsilon(0.001));
    }

    SUBCASE("force peaks then saturates") {
        double prev = 0.0;
        bool found_peak = false;
        for (double s = 0.01; s <= 1.0; s += 0.01) {
            double F = std::abs(sd_magic_formula(s, p));
            if (F < prev && !found_peak) {
                found_peak = true;
            }
            prev = F;
        }
        CHECK(found_peak);
    }

    SUBCASE("force bounded by 1.0") {
        for (double s = 0.0; s <= 5.0; s += 0.1) {
            double F = std::abs(sd_magic_formula(s, p));
            CHECK(F <= 1.01);
        }
    }

    SUBCASE("slip capped at 150") {
        double f150 = sd_magic_formula(150.0, p);
        double f200 = sd_magic_formula(200.0, p);
        CHECK(f150 == doctest::Approx(f200).epsilon(0.001));
    }
}

TEST_CASE("Load sensitivity") {
    SDTireParams p;

    SUBCASE("at optimal load, mu near base") {
        double mu = sd_load_sensitivity(p.opLoad, p);
        // exp(-3) ≈ 0.05, so mu ≈ 1.0 * (0.8 + 0.3 * 0.05) ≈ 0.815
        CHECK(mu > 0.7);
        CHECK(mu < 1.0);
    }

    SUBCASE("light load has higher mu") {
        double mu_light = sd_load_sensitivity(1000.0, p);
        double mu_heavy = sd_load_sensitivity(6000.0, p);
        CHECK(mu_light > mu_heavy);
    }

    SUBCASE("very light load approaches lfMax") {
        double mu = sd_load_sensitivity(100.0, p);
        CHECK(mu > 1.0);
    }

    SUBCASE("mu always positive") {
        for (double fz = 500; fz <= 10000; fz += 500) {
            CHECK(sd_load_sensitivity(fz, p) > 0.0);
        }
    }
}

TEST_CASE("Combined tire forces") {
    SDTireParams p;
    double Fz = 4000.0;

    SUBCASE("pure longitudinal") {
        auto r = sd_tire_forces(0.1, 0.0, Fz, 1.0, p);
        CHECK(std::abs(r.fx) > 100.0);
        CHECK(std::abs(r.fy) < 1.0);
    }

    SUBCASE("pure lateral") {
        double sy = sin(0.1); // slip angle 0.1 rad
        auto r = sd_tire_forces(0.0, sy, Fz, 1.0, p);
        CHECK(std::abs(r.fx) < 1.0);
        CHECK(std::abs(r.fy) > 100.0);
    }

    SUBCASE("combined reduces each") {
        auto pure_long = sd_tire_forces(0.1, 0.0, Fz, 1.0, p);
        double sy = sin(0.1);
        auto combined = sd_tire_forces(0.1, sy, Fz, 1.0, p);
        CHECK(std::abs(combined.fx) < std::abs(pure_long.fx));
    }

    SUBCASE("surface friction scales force") {
        auto dry = sd_tire_forces(0.1, 0.0, Fz, 1.0, p);
        auto wet = sd_tire_forces(0.1, 0.0, Fz, 0.5, p);
        CHECK(std::abs(wet.fx) == doctest::Approx(std::abs(dry.fx) * 0.5).epsilon(1.0));
    }

    SUBCASE("more load = more force but lower mu") {
        auto light = sd_tire_forces(0.1, 0.0, 2000.0, 1.0, p);
        auto heavy = sd_tire_forces(0.1, 0.0, 6000.0, 1.0, p);
        CHECK(std::abs(heavy.fx) > std::abs(light.fx));
        // But not 3x more (load sensitivity)
        CHECK(std::abs(heavy.fx) < std::abs(light.fx) * 3.0);
    }
}
```

- [ ] **Step 2: Compile and run tests**

```bash
cd gdextension/tests
g++ -std=c++17 -o test_runner test_main.cpp test_tire_model.cpp -lm
./test_runner
```

Expected: all pass.

- [ ] **Step 3: Rewrite tire_model.h**

```cpp
#ifndef TIRE_MODEL_H
#define TIRE_MODEL_H

#include <godot_cpp/classes/ref_counted.hpp>

namespace godot {

class TireModel : public RefCounted {
    GDCLASS(TireModel, RefCounted);

private:
    // Magic Formula params (Speed Dreams convention)
    double mfB = 10.0;     // Stiffness
    double mfC = 1.9;      // Shape
    double mfE = -0.97;    // Curvature

    // Friction
    double mu = 1.0;       // Base friction coefficient

    // Load sensitivity (exponential model from Speed Dreams)
    double lf_min = 0.8;   // Min load factor
    double lf_max = 1.1;   // Max load factor
    double lf_k = -3.0;    // Load sensitivity rate
    double op_load = 4000.0; // Optimal load (N)

public:
    TireModel();
    ~TireModel();

    // Main interface: compute combined longitudinal + lateral forces
    // sx = longitudinal slip ratio
    // sy = sin(slip_angle)
    // Fz = vertical load (N)
    // surface_friction = track surface multiplier
    void calculate_forces(
        double sx, double sy, double Fz,
        double surface_friction,
        double &out_fx, double &out_fy
    ) const;

    // Magic Formula: returns normalized force [-1, 1]
    double magic_formula(double slip) const;

    // Load-dependent friction coefficient
    double load_sensitivity(double Fz) const;

    // GDScript property accessors
    void set_mfB(double val);
    double get_mfB() const;
    void set_mfC(double val);
    double get_mfC() const;
    void set_mfE(double val);
    double get_mfE() const;
    void set_mu(double val);
    double get_mu() const;
    void set_lf_min(double val);
    double get_lf_min() const;
    void set_lf_max(double val);
    double get_lf_max() const;
    void set_lf_k(double val);
    double get_lf_k() const;
    void set_op_load(double val);
    double get_op_load() const;

protected:
    static void _bind_methods();
};

}

#endif
```

- [ ] **Step 4: Rewrite tire_model.cpp**

```cpp
#include "tire_model.h"
#include <cmath>
#include <algorithm>

using namespace godot;

TireModel::TireModel() {}
TireModel::~TireModel() {}

void TireModel::_bind_methods() {
    ClassDB::bind_method(D_METHOD("set_mfB", "val"), &TireModel::set_mfB);
    ClassDB::bind_method(D_METHOD("get_mfB"), &TireModel::get_mfB);
    ClassDB::bind_method(D_METHOD("set_mfC", "val"), &TireModel::set_mfC);
    ClassDB::bind_method(D_METHOD("get_mfC"), &TireModel::get_mfC);
    ClassDB::bind_method(D_METHOD("set_mfE", "val"), &TireModel::set_mfE);
    ClassDB::bind_method(D_METHOD("get_mfE"), &TireModel::get_mfE);
    ClassDB::bind_method(D_METHOD("set_mu", "val"), &TireModel::set_mu);
    ClassDB::bind_method(D_METHOD("get_mu"), &TireModel::get_mu);
    ClassDB::bind_method(D_METHOD("set_lf_min", "val"), &TireModel::set_lf_min);
    ClassDB::bind_method(D_METHOD("get_lf_min"), &TireModel::get_lf_min);
    ClassDB::bind_method(D_METHOD("set_lf_max", "val"), &TireModel::set_lf_max);
    ClassDB::bind_method(D_METHOD("get_lf_max"), &TireModel::get_lf_max);
    ClassDB::bind_method(D_METHOD("set_lf_k", "val"), &TireModel::set_lf_k);
    ClassDB::bind_method(D_METHOD("get_lf_k"), &TireModel::get_lf_k);
    ClassDB::bind_method(D_METHOD("set_op_load", "val"), &TireModel::set_op_load);
    ClassDB::bind_method(D_METHOD("get_op_load"), &TireModel::get_op_load);

    ADD_GROUP("Magic Formula", "mf_");
    ADD_PROPERTY(PropertyInfo(Variant::FLOAT, "mf_B"), "set_mfB", "get_mfB");
    ADD_PROPERTY(PropertyInfo(Variant::FLOAT, "mf_C"), "set_mfC", "get_mfC");
    ADD_PROPERTY(PropertyInfo(Variant::FLOAT, "mf_E"), "set_mfE", "get_mfE");

    ADD_GROUP("Friction", "");
    ADD_PROPERTY(PropertyInfo(Variant::FLOAT, "mu"), "set_mu", "get_mu");
    ADD_PROPERTY(PropertyInfo(Variant::FLOAT, "lf_min"), "set_lf_min", "get_lf_min");
    ADD_PROPERTY(PropertyInfo(Variant::FLOAT, "lf_max"), "set_lf_max", "get_lf_max");
    ADD_PROPERTY(PropertyInfo(Variant::FLOAT, "lf_k"), "set_lf_k", "get_lf_k");
    ADD_PROPERTY(PropertyInfo(Variant::FLOAT, "op_load"), "set_op_load", "get_op_load");
}

double TireModel::magic_formula(double slip) const {
    // Speed Dreams: wheel.cpp:732
    double capped = std::min(std::abs(slip), 150.0);
    double Bx = mfB * capped;
    return sin(mfC * atan(Bx * (1.0 - mfE) + mfE * atan(Bx)));
}

double TireModel::load_sensitivity(double Fz) const {
    // Speed Dreams: wheel.cpp:736
    return mu * (lf_min + (lf_max - lf_min) * exp(lf_k * Fz / op_load));
}

void TireModel::calculate_forces(
    double sx, double sy, double Fz,
    double surface_friction,
    double &out_fx, double &out_fy
) const {
    // Speed Dreams: wheel.cpp:729-798
    double s = sqrt(sx * sx + sy * sy);
    double F = magic_formula(s);
    double mu_eff = load_sensitivity(Fz);
    double total_force = F * Fz * mu_eff * surface_friction;

    if (s > 0.000001) {
        out_fx = -total_force * sx / s;
        out_fy = -total_force * sy / s;
    } else {
        out_fx = 0.0;
        out_fy = 0.0;
    }
}

void TireModel::set_mfB(double val) { mfB = val; }
double TireModel::get_mfB() const { return mfB; }
void TireModel::set_mfC(double val) { mfC = val; }
double TireModel::get_mfC() const { return mfC; }
void TireModel::set_mfE(double val) { mfE = val; }
double TireModel::get_mfE() const { return mfE; }
void TireModel::set_mu(double val) { mu = val; }
double TireModel::get_mu() const { return mu; }
void TireModel::set_lf_min(double val) { lf_min = val; }
double TireModel::get_lf_min() const { return lf_min; }
void TireModel::set_lf_max(double val) { lf_max = val; }
double TireModel::get_lf_max() const { return lf_max; }
void TireModel::set_lf_k(double val) { lf_k = val; }
double TireModel::get_lf_k() const { return lf_k; }
void TireModel::set_op_load(double val) { op_load = val; }
double TireModel::get_op_load() const { return op_load; }
```

- [ ] **Step 5: Update vehicle_controller.gd to use new tire API**

The new TireModel has different property names. Update `src/vehicles/vehicle_controller.gd` `_apply_config()`:

```gdscript
# Replace old tire config block with:
var tire := TireModel.new()
tire.mf_B = config.tire_B
tire.mf_C = config.tire_C
tire.mf_E = config.tire_E
tire.mu = config.tire_D  # tire_D was our friction coeff, maps to mu
tire.lf_min = 0.8
tire.lf_max = 1.1
tire.lf_k = -3.0
tire.op_load = config.mass * 9.81 / 4.0  # quarter car weight
vehicle_body.set_tire_model(tire)
```

- [ ] **Step 6: Update wheel.cpp to use new tire API**

In `wheel.cpp` `update_physics()`, replace the tire force calculation section:

```cpp
// Compute slip components (Speed Dreams convention)
double sx = 0.0;  // longitudinal slip
double sy = 0.0;  // lateral slip = sin(slip_angle)

double wheel_speed = angular_velocity * wheel_radius;
double vx = body_velocity.dot(forward);
if (std::abs(vx) > 0.5 || std::abs(wheel_speed) > 0.5) {
    double denom = std::max(std::abs(vx), std::abs(wheel_speed));
    sx = (wheel_speed - vx) / denom;
}
sx = std::clamp(sx, -1.0, 1.0);

double vy = body_velocity.dot(right);
if (std::abs(vx) > 0.5) {
    sy = sin(atan2(vy, std::abs(vx)));
} else if (std::abs(vy) > 0.1) {
    sy = (vy > 0) ? 1.0 : -1.0;
}

// Tire forces (Speed Dreams model)
tire_model->calculate_forces(sx, sy, vertical_load, ground_friction, fx, fy);
```

- [ ] **Step 7: Build and run all tests**

```bash
cd gdextension/tests
g++ -std=c++17 -o test_runner test_main.cpp test_tire_model.cpp -lm
./test_runner
```

Then full build:
```bash
cd gdextension && source ../venv/bin/activate
rm -f src/*.os bin/*
scons platform=linux target=template_debug -j$(nproc)
```

- [ ] **Step 8: Commit**

```bash
git add gdextension/src/tire_model.* gdextension/tests/test_tire_model.cpp src/vehicles/vehicle_controller.gd
git commit -m "feat: port Speed Dreams Pacejka tire model with load sensitivity"
```

---

## Task 2: Suspension — 2-Stage Damper from Speed Dreams

**Files:**
- Create: `gdextension/src/suspension.h`
- Create: `gdextension/src/suspension.cpp`
- Create: `gdextension/tests/test_suspension.cpp`

**Source reference:** `speed-dreams-code/src/modules/simu/simuv5/susp.cpp`

Speed Dreams suspension:
- Spring: `F = K * (x - x0) + F0` (K is negative by convention, stored as positive)
- Damper 2-stage: slow (C1, b1) below v1, fast (C2, b2) above v1
- Separate bump (compression) and rebound (extension) coefficients
- Bellcrank ratio multiplies travel and divides force
- Packers = minimum travel hardstop

- [ ] **Step 1: Write suspension tests**

Create `gdextension/tests/test_suspension.cpp`:

```cpp
#include "doctest.h"
#include <cmath>
#include <algorithm>

// Speed Dreams suspension model (susp.cpp)
struct DamperDef {
    double C1 = 5000.0;   // slow rate (N/m/s)
    double b1 = 0.0;      // slow offset
    double v1 = 0.5;      // velocity threshold (m/s)
    double C2 = 3000.0;   // fast rate (N/m/s)
    double b2 = 0.0;      // fast offset (computed)
};

struct SDSuspension {
    // Spring
    double K = 55000.0;       // Spring stiffness (positive, applied as negative)
    double F0 = 0.0;          // Preload force
    double x0 = 0.0;          // Initial compression
    double xMax = 0.5;        // Max extension
    double packers = 0.0;     // Min compression (hardstop)
    double bellcrank = 1.0;   // Mechanical ratio

    // Damper
    DamperDef bump;
    DamperDef rebound;

    // State
    double x = 0.0;           // Current compression
    double v = 0.0;           // Current velocity
    double force = 0.0;
};

void init_damper(DamperDef& d) {
    d.b2 = (d.C1 - d.C2) * d.v1 + d.b1;
}

double damper_force(const SDSuspension& s) {
    double v = std::clamp(s.v, -10.0, 10.0);
    const DamperDef& def = (v < 0.0) ? s.rebound : s.bump;
    double av = std::abs(v);
    double f;
    if (av < def.v1) {
        f = def.C1 * av + def.b1;
    } else {
        f = def.C2 * av + def.b2;
    }
    return f * ((v >= 0) ? 1.0 : -1.0);
}

double spring_force(const SDSuspension& s) {
    double f = -s.K * (s.x - s.x0) + s.F0;
    return std::max(0.0, f);
}

double susp_update(SDSuspension& s) {
    s.x = std::clamp(s.x, s.packers, s.xMax);
    double sf = spring_force(s);
    double df = damper_force(s);
    s.force = (sf + df) * s.bellcrank;
    return s.force;
}

TEST_CASE("Spring force") {
    SDSuspension s;
    s.K = 55000.0;
    s.x0 = 0.0;
    s.F0 = 0.0;

    SUBCASE("at rest = zero") {
        s.x = 0.0;
        CHECK(spring_force(s) == doctest::Approx(0.0));
    }

    SUBCASE("compressed = positive force") {
        s.x = -0.05; // 5cm compressed
        double f = spring_force(s);
        CHECK(f == doctest::Approx(2750.0).epsilon(1.0));
    }

    SUBCASE("extended = clamped to zero") {
        s.x = 0.05;
        CHECK(spring_force(s) == doctest::Approx(0.0));
    }

    SUBCASE("preload adds constant") {
        s.F0 = 500.0;
        s.x = 0.0;
        CHECK(spring_force(s) == doctest::Approx(500.0));
    }
}

TEST_CASE("2-stage damper") {
    SDSuspension s;
    s.bump.C1 = 5000.0;
    s.bump.C2 = 3000.0;
    s.bump.v1 = 0.5;
    s.bump.b1 = 0.0;
    init_damper(s.bump);
    s.rebound.C1 = 4000.0;
    s.rebound.C2 = 2500.0;
    s.rebound.v1 = 0.5;
    s.rebound.b1 = 0.0;
    init_damper(s.rebound);

    SUBCASE("slow bump") {
        s.v = 0.3;
        double f = damper_force(s);
        CHECK(f == doctest::Approx(1500.0).epsilon(1.0));
    }

    SUBCASE("fast bump uses C2 + b2") {
        s.v = 1.0;
        double f = damper_force(s);
        // b2 = (5000 - 3000) * 0.5 + 0 = 1000
        // f = 3000 * 1.0 + 1000 = 4000
        CHECK(f == doctest::Approx(4000.0).epsilon(1.0));
    }

    SUBCASE("continuity at v1") {
        s.v = 0.499;
        double f_slow = damper_force(s);
        s.v = 0.501;
        double f_fast = damper_force(s);
        CHECK(f_slow == doctest::Approx(f_fast).epsilon(10.0));
    }

    SUBCASE("rebound is negative direction") {
        s.v = -0.3;
        double f = damper_force(s);
        CHECK(f < 0.0);
        CHECK(f == doctest::Approx(-1200.0).epsilon(1.0));
    }

    SUBCASE("bump > rebound (asymmetric)") {
        s.v = 0.3;
        double bump_f = std::abs(damper_force(s));
        s.v = -0.3;
        double reb_f = std::abs(damper_force(s));
        CHECK(bump_f > reb_f);
    }

    SUBCASE("velocity clamped at 10 m/s") {
        s.v = 15.0;
        double f15 = damper_force(s);
        s.v = 10.0;
        double f10 = damper_force(s);
        CHECK(f15 == doctest::Approx(f10).epsilon(1.0));
    }
}

TEST_CASE("Full suspension update") {
    SDSuspension s;
    s.K = 55000.0;
    s.bump.C1 = 5000.0; s.bump.C2 = 3000.0; s.bump.v1 = 0.5; s.bump.b1 = 0.0;
    init_damper(s.bump);
    s.rebound.C1 = 4000.0; s.rebound.C2 = 2500.0; s.rebound.v1 = 0.5; s.rebound.b1 = 0.0;
    init_damper(s.rebound);
    s.xMax = 0.5;
    s.packers = 0.0;
    s.bellcrank = 1.0;

    SUBCASE("compressed with bump velocity") {
        s.x = -0.05;
        s.v = 0.3;
        double f = susp_update(s);
        CHECK(f > 2750.0); // spring + damper
    }

    SUBCASE("bellcrank scales force") {
        s.x = -0.05;
        s.v = 0.0;
        s.bellcrank = 0.8;
        double f = susp_update(s);
        CHECK(f == doctest::Approx(2750.0 * 0.8).epsilon(10.0));
    }

    SUBCASE("packers clamp minimum") {
        s.x = -0.1;
        s.packers = -0.05;
        susp_update(s);
        CHECK(s.x == doctest::Approx(-0.05));
    }
}
```

- [ ] **Step 2: Run tests**

```bash
cd gdextension/tests
g++ -std=c++17 -o test_runner test_main.cpp test_tire_model.cpp test_suspension.cpp -lm
./test_runner
```

- [ ] **Step 3: Create suspension.h**

```cpp
#ifndef SUSPENSION_H
#define SUSPENSION_H

namespace godot {

struct DamperDef {
    double C1 = 5000.0;   // slow damping rate (N/m/s)
    double b1 = 0.0;      // slow offset
    double v1 = 0.5;      // velocity threshold (m/s)
    double C2 = 3000.0;   // fast damping rate (N/m/s)
    double b2 = 0.0;      // computed: continuity offset
};

struct Suspension {
    // Spring
    double K = 55000.0;
    double F0 = 0.0;
    double x0 = 0.0;
    double xMax = 0.5;
    double packers = 0.0;
    double bellcrank = 1.0;

    // Damper
    DamperDef bump;
    DamperDef rebound;

    // State
    double x = 0.0;
    double v = 0.0;
    double force = 0.0;

    void init();
    void check_limits();
    void update();

    static double compute_spring_force(double K, double x, double x0, double F0);
    static double compute_damper_force(double v, const DamperDef& bump, const DamperDef& rebound);
};

}

#endif
```

- [ ] **Step 4: Create suspension.cpp**

```cpp
#include "suspension.h"
#include <cmath>
#include <algorithm>

namespace godot {

void Suspension::init() {
    bump.b2 = (bump.C1 - bump.C2) * bump.v1 + bump.b1;
    rebound.b2 = (rebound.C1 - rebound.C2) * rebound.v1 + rebound.b1;
}

void Suspension::check_limits() {
    x = std::clamp(x, packers, xMax);
}

double Suspension::compute_spring_force(double K, double x, double x0, double F0) {
    double f = -K * (x - x0) + F0;
    return std::max(0.0, f);
}

double Suspension::compute_damper_force(double v, const DamperDef& bump_def, const DamperDef& rebound_def) {
    double clamped_v = std::clamp(v, -10.0, 10.0);
    const DamperDef& def = (clamped_v < 0.0) ? rebound_def : bump_def;
    double av = std::abs(clamped_v);
    double f;
    if (av < def.v1) {
        f = def.C1 * av + def.b1;
    } else {
        f = def.C2 * av + def.b2;
    }
    return f * ((clamped_v >= 0) ? 1.0 : -1.0);
}

void Suspension::update() {
    check_limits();
    double sf = compute_spring_force(K, x, x0, F0);
    double df = compute_damper_force(v, bump, rebound);
    force = (sf + df) * bellcrank;
}

}
```

- [ ] **Step 5: Build and verify**

```bash
cd gdextension
scons platform=linux target=template_debug -j$(nproc)
```

Note: suspension.h/cpp don't need Godot bindings — they're a pure C++ struct used internally by Wheel.

- [ ] **Step 6: Commit**

```bash
git add gdextension/src/suspension.* gdextension/tests/test_suspension.cpp
git commit -m "feat: add Speed Dreams 2-stage suspension model"
```

---

## Task 3: Integrate New Suspension into Wheel

**Files:**
- Modify: `gdextension/src/wheel.h`
- Modify: `gdextension/src/wheel.cpp`
- Rewrite: `gdextension/tests/test_wheel.cpp`

- [ ] **Step 1: Update wheel.h to use Suspension struct**

Replace suspension fields with:

```cpp
#include "suspension.h"

// Replace:
//   double suspension_rest_length, suspension_stiffness, suspension_damping, suspension_current_length
// With:
Suspension susp;
```

Keep: wheel_radius, wheel_mass, angular_velocity, steer_angle, fx, fy, is_on_ground, ground_friction, tire_model, raycast.

Add: `double axle_fz = 0.0;` for ARB force from VehicleBody.

Update setters to configure susp struct fields.

- [ ] **Step 2: Update wheel.cpp update_physics()**

Replace the suspension section with:

```cpp
// Ground detection
is_on_ground = raycast->is_colliding();
if (!is_on_ground) {
    fx = 0.0; fy = 0.0;
    susp.force = 0.0;
    return;
}

// Suspension travel from raycast
Vector3 collision_point = raycast->get_collision_point();
double ground_dist = get_global_position().y - collision_point.y - wheel_radius;
double prev_x = susp.x;
susp.x = -(susp.xMax - ground_dist);  // negative = compressed
susp.v = (susp.x - prev_x) / dt;
susp.update();

double vertical_load = susp.force + axle_fz;  // suspension + ARB
```

- [ ] **Step 3: Update wheel tests**

Rewrite `test_wheel.cpp` to test new suspension integration.

- [ ] **Step 4: Build and test**

```bash
cd gdextension/tests
g++ -std=c++17 -o test_runner test_main.cpp test_tire_model.cpp test_suspension.cpp test_wheel.cpp -lm
./test_runner
```

Then full scons build.

- [ ] **Step 5: Commit**

```bash
git add gdextension/src/wheel.* gdextension/tests/test_wheel.cpp
git commit -m "feat: integrate Speed Dreams suspension into wheel physics"
```

---

## Task 4: Anti-Roll Bar in VehicleBody

**Files:**
- Modify: `gdextension/src/vehicle_body.h`
- Modify: `gdextension/src/vehicle_body.cpp`
- Update: `gdextension/tests/test_vehicle_body.cpp`

**Source reference:** `speed-dreams-code/src/modules/simu/simuv5/axle.cpp:104-135`

Speed Dreams ARB:
```
arb_x = |left_susp.x - right_susp.x|
arb_force = K_arb * arb_x
right_wheel.axleFz = +sgn * arb_force
left_wheel.axleFz  = -sgn * arb_force
```

- [ ] **Step 1: Add ARB parameters to vehicle_body.h**

```cpp
// Anti-roll bar
double arb_front_K = 5000.0;  // Front ARB stiffness (N/m)
double arb_rear_K = 3000.0;   // Rear ARB stiffness (N/m)
```

Add bind_method + ADD_PROPERTY for both.

- [ ] **Step 2: Implement ARB in _physics_process()**

After wheel suspension update, before force application, add:

```cpp
// Anti-roll bars (Speed Dreams: axle.cpp:104-135)
for (int axle = 0; axle < 2; axle++) {
    int left = axle * 2 + 1;   // FL=1, RL=3
    int right = axle * 2;      // FR=0, RR=2
    if (!wheels[left] || !wheels[right]) continue;

    double K = (axle == 0) ? arb_front_K : arb_rear_K;
    double diff = wheels[left]->get_susp_x() - wheels[right]->get_susp_x();
    double sgn = (diff >= 0) ? 1.0 : -1.0;
    double arb_force = K * std::abs(diff);

    wheels[right]->set_axle_fz(sgn * arb_force);
    wheels[left]->set_axle_fz(-sgn * arb_force);
}
```

- [ ] **Step 3: Remove self-righting hack**

Delete the "Step 10: Self-righting" section from `_physics_process()`. The ARB handles roll stability now. Keep the angular velocity damping (Step 9) but reduce values:

```cpp
double roll_damp = 80.0;   // reduced from 200
double pitch_damp = 40.0;  // reduced from 100
```

- [ ] **Step 4: Add get_susp_x() and set_axle_fz() to Wheel**

In wheel.h, add:
```cpp
double get_susp_x() const;
void set_axle_fz(double fz);
```

In wheel.cpp:
```cpp
double Wheel::get_susp_x() const { return susp.x; }
void Wheel::set_axle_fz(double fz) { axle_fz = fz; }
```

- [ ] **Step 5: Update VehicleConfig and .tres files**

Add to `resources/vehicle_config.gd`:
```gdscript
@export var arb_front: float = 5000.0
@export var arb_rear: float = 3000.0
```

Add to vehicle_controller.gd `_apply_config()`:
```gdscript
vehicle_body.arb_front_K = config.arb_front
vehicle_body.arb_rear_K = config.arb_rear
```

Add to each .tres file:
```
arb_front = 5000.0
arb_rear = 3000.0
```

Scale per car: Urbana 3000/2000, Strada 4000/2500, Veloce 5000/3000, Furio 6000/4000, Apex 8000/5000.

- [ ] **Step 6: Update tests**

Add ARB test to `test_vehicle_body.cpp`:

```cpp
TEST_CASE("Anti-roll bar") {
    double K = 5000.0;

    SUBCASE("equal compression = zero force") {
        double diff = 0.0;
        double force = K * std::abs(diff);
        CHECK(force == doctest::Approx(0.0));
    }

    SUBCASE("differential compression creates opposing forces") {
        double left_x = -0.05;
        double right_x = -0.02;
        double diff = left_x - right_x;
        double force = K * std::abs(diff);
        CHECK(force == doctest::Approx(150.0).epsilon(1.0));
    }
}
```

- [ ] **Step 7: Build and test everything**

```bash
cd gdextension/tests
g++ -std=c++17 -o test_runner test_main.cpp test_tire_model.cpp test_suspension.cpp test_wheel.cpp test_vehicle_body.cpp -lm
./test_runner
```

Full scons build.

- [ ] **Step 8: Commit**

```bash
git add gdextension/src/ gdextension/tests/ resources/ src/vehicles/ src/ui/
git commit -m "feat: add anti-roll bars, remove self-righting hack, tune per car"
```

---

## Task 5: Update Design Spec

**Files:**
- Modify: `docs/superpowers/specs/2026-04-15-racing-3d-design.md`

- [ ] **Step 1: Update physics section in design spec**

Replace Section 1 (Physique Véhicule) with updated description reflecting Speed Dreams port:

- Tire model: Pacejka Magic Formula with load sensitivity (from Speed Dreams simuv5)
- Suspension: 2-stage damper (bump/rebound), spring with preload, bellcrank, packers
- Anti-roll bar: per-axle, computed from differential suspension compression
- Reference Speed Dreams simuv5 as physics source

- [ ] **Step 2: Commit**

```bash
git add docs/superpowers/specs/2026-04-15-racing-3d-design.md
git commit -m "docs: update design spec with Speed Dreams physics port"
```
