# Physics Phase B — Drivetrain, Force Relaxation & Moments

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Port differential LSD, force relaxation, rolling resistance, self-aligning torque, and proper moment-based force application from Speed Dreams to fix cornering physics.

**Architecture:** Add differential.h/cpp, modify tire/wheel/vehicle_body. Replace central force hack with proper moment arm calculations matching Speed Dreams car.cpp:654-669.

**Tech Stack:** C++17 (GDExtension), doctest, Godot 4.4

**Reference:** `/home/leo/git/speed-dreams-code/src/modules/simu/simuv5/`

---

## File Structure

```
gdextension/src/
├── differential.h       # NEW — LSD differential
├── differential.cpp     # NEW
├── tire_model.h         # MODIFY — add self-aligning torque
├── tire_model.cpp       # MODIFY
├── wheel.h              # MODIFY — force relaxation, rolling resistance
├── wheel.cpp            # MODIFY
├── vehicle_body.h       # MODIFY — moment-based forces, differential
├── vehicle_body.cpp     # MODIFY
gdextension/tests/
├── test_differential.cpp # NEW
├── test_tire_model.cpp   # UPDATE
```

---

## Task 1: Force Relaxation in Wheel

**Files:**
- Modify: `gdextension/src/wheel.h`
- Modify: `gdextension/src/wheel.cpp`

Force relaxation smooths tire forces frame-to-frame, preventing snappy behavior in corners. From Speed Dreams `wheel.cpp:791-792` with `FLOAT_RELAXATION2` macro at rate 50.0 (= 50% smoothing per frame).

**Formula:** `force_new = force_prev + 0.5 * (force_raw - force_prev)`

- [ ] **Step 1: Add previous force state to wheel.h**

Add after `double fy = 0.0;`:
```cpp
    double prev_fx = 0.0;  // for force relaxation
    double prev_fy = 0.0;
```

- [ ] **Step 2: Apply relaxation in wheel.cpp after tire force calculation**

After `tire_model->calculate_forces(sx, sy, vertical_load, ground_friction, fx, fy);`, add:

```cpp
    // Force relaxation (Speed Dreams: FLOAT_RELAXATION2, rate=50 → 50% smoothing)
    double relax = 0.5;
    double raw_fx = fx;
    double raw_fy = fy;
    fx = prev_fx + relax * (raw_fx - prev_fx);
    fy = prev_fy + relax * (raw_fy - prev_fy);
    prev_fx = raw_fx;
    prev_fy = raw_fy;
```

- [ ] **Step 3: Build and test**

```bash
cd /home/leo/git/jeu_libre_gaming_race_3d
source venv/bin/activate && cd gdextension
rm -f src/*.os bin/*
scons platform=linux target=template_debug -j$(nproc)
```

- [ ] **Step 4: Commit**

```bash
git add gdextension/src/wheel.*
git commit -m "feat: add force relaxation to tire output (Speed Dreams FLOAT_RELAXATION2)"
```

---

## Task 2: Rolling Resistance

**Files:**
- Modify: `gdextension/src/wheel.h`
- Modify: `gdextension/src/wheel.cpp`
- Modify: `gdextension/src/vehicle_body.cpp`

Rolling resistance = `Fz * kRollRes`, applied opposing velocity. From Speed Dreams `wheel.cpp:774` and `car.cpp:685-713`.

- [ ] **Step 1: Add rolling resistance to wheel**

In wheel.h, add after `double prev_fy`:
```cpp
    double roll_res = 0.0;  // rolling resistance force (N)
```

Add getter:
```cpp
    double get_roll_res() const;
```

In wheel.cpp, after force relaxation block, add:
```cpp
    // Rolling resistance (Speed Dreams: wheel.cpp:774)
    double kRollRes = 0.015;  // typical tire rolling resistance coefficient
    roll_res = vertical_load * kRollRes;
```

Add getter:
```cpp
double Wheel::get_roll_res() const { return roll_res; }
```

- [ ] **Step 2: Apply rolling resistance in vehicle_body.cpp**

After the aerodynamic drag section, add:

```cpp
    // 8.5 Rolling resistance (Speed Dreams: car.cpp:685-713)
    double total_roll_res = 0.0;
    for (int i = 0; i < 4; i++) {
        if (wheels[i] && wheels[i]->get_is_on_ground()) {
            total_roll_res += wheels[i]->get_roll_res();
        }
    }
    if (speed > 0.5) {
        apply_central_force(-velocity.normalized() * total_roll_res);
    } else if (speed > 0.01) {
        // At very low speed, scale down to prevent oscillation
        apply_central_force(-velocity.normalized() * total_roll_res * (speed / 0.5));
    }
```

- [ ] **Step 3: Build and test**

- [ ] **Step 4: Commit**

```bash
git add gdextension/src/wheel.* gdextension/src/vehicle_body.cpp
git commit -m "feat: add rolling resistance from vertical load"
```

---

## Task 3: Limited Slip Differential

**Files:**
- Create: `gdextension/src/differential.h`
- Create: `gdextension/src/differential.cpp`
- Create: `gdextension/tests/test_differential.cpp`
- Modify: `gdextension/src/vehicle_body.h`
- Modify: `gdextension/src/vehicle_body.cpp`

From Speed Dreams `differential.cpp:301-330`. LSD distributes torque based on wheel speed difference.

- [ ] **Step 1: Write differential tests**

Create `gdextension/tests/test_differential.cpp`:

```cpp
#include "doctest.h"
#include <cmath>

struct LSDParams {
    double dSlipMax = 0.75;
    double lockInputTq = 300.0;
};

struct LSDResult { double torque_left; double torque_right; };

LSDResult lsd_update(double drive_torque, double spin_left, double spin_right, const LSDParams& p) {
    double propTq = std::abs(drive_torque) / p.lockInputTq;
    double rate = (propTq > 0.0) ? (1.0 - exp(-propTq * propTq)) : 0.0;
    double pressure = tanh(rate * (spin_right - spin_left));
    double bias = p.dSlipMax * 0.5 * pressure;

    LSDResult r;
    r.torque_left = drive_torque * (0.5 + bias);
    r.torque_right = drive_torque * (0.5 - bias);
    return r;
}

TEST_CASE("LSD Differential") {
    LSDParams p;

    SUBCASE("equal spin = equal torque") {
        auto r = lsd_update(1000.0, 100.0, 100.0, p);
        CHECK(r.torque_left == doctest::Approx(500.0).epsilon(1.0));
        CHECK(r.torque_right == doctest::Approx(500.0).epsilon(1.0));
    }

    SUBCASE("right spins faster = more torque to left") {
        auto r = lsd_update(1000.0, 50.0, 150.0, p);
        CHECK(r.torque_left > r.torque_right);
        CHECK(r.torque_left > 500.0);
    }

    SUBCASE("left spins faster = more torque to right") {
        auto r = lsd_update(1000.0, 150.0, 50.0, p);
        CHECK(r.torque_right > r.torque_left);
    }

    SUBCASE("low torque = weak locking") {
        auto r_low = lsd_update(100.0, 50.0, 150.0, {0.75, 300.0});
        auto r_high = lsd_update(1000.0, 50.0, 150.0, {0.75, 300.0});
        double bias_low = r_low.torque_left - r_low.torque_right;
        double bias_high = r_high.torque_left - r_high.torque_right;
        CHECK(std::abs(bias_high) > std::abs(bias_low));
    }

    SUBCASE("torque sums to input") {
        auto r = lsd_update(1000.0, 50.0, 150.0, p);
        CHECK(r.torque_left + r.torque_right == doctest::Approx(1000.0).epsilon(0.1));
    }

    SUBCASE("zero torque = zero output") {
        auto r = lsd_update(0.0, 100.0, 200.0, p);
        CHECK(r.torque_left == doctest::Approx(0.0).epsilon(0.1));
        CHECK(r.torque_right == doctest::Approx(0.0).epsilon(0.1));
    }
}
```

- [ ] **Step 2: Run tests**

```bash
cd gdextension/tests
g++ -std=c++17 -o test_runner test_main.cpp test_differential.cpp -lm
./test_runner
```

- [ ] **Step 3: Create differential.h**

```cpp
#ifndef DIFFERENTIAL_H
#define DIFFERENTIAL_H

namespace godot {

struct Differential {
    double dSlipMax = 0.75;       // max slip bias
    double lockInputTq = 300.0;   // torque for 66% lock

    // Returns torque split: first = left, second = right
    void update(double drive_torque, double spin_left, double spin_right,
                double &out_left, double &out_right) const;
};

}

#endif
```

- [ ] **Step 4: Create differential.cpp**

```cpp
#include "differential.h"
#include <cmath>

namespace godot {

void Differential::update(
    double drive_torque, double spin_left, double spin_right,
    double &out_left, double &out_right
) const {
    // Speed Dreams: differential.cpp:301-330 (DIFF_LIMITED_SLIP)
    double propTq = std::abs(drive_torque) / lockInputTq;
    double rate = (propTq > 0.0) ? (1.0 - exp(-propTq * propTq)) : 0.0;
    double pressure = tanh(rate * (spin_right - spin_left));
    double bias = dSlipMax * 0.5 * pressure;

    out_left = drive_torque * (0.5 + bias);
    out_right = drive_torque * (0.5 - bias);
}

}
```

- [ ] **Step 5: Integrate LSD into VehicleBody**

In vehicle_body.h, add:
```cpp
#include "differential.h"

// After brake_bias:
Differential rear_diff;
```

In vehicle_body.cpp `_physics_process()`, replace the open diff torque split:

```cpp
    // 3. Drive torque through LSD (replaces open diff 50/50)
    double gear = gear_ratios[current_gear];
    double drive_torque = engine_torque_at_rpm(engine_rpm) * input_throttle * gear * final_drive_ratio;

    double torque_left = 0.0, torque_right = 0.0;
    double spin_left = wheels[2] ? wheels[2]->get_angular_velocity() : 0.0;
    double spin_right = wheels[3] ? wheels[3]->get_angular_velocity() : 0.0;
    rear_diff.update(drive_torque, spin_left, spin_right, torque_left, torque_right);
```

Then in the wheel update loop, replace the throttle assignment:
```cpp
    // Drive: rear wheels with LSD split
    double throttle_t = 0.0;
    if (i == 2) throttle_t = torque_left;
    if (i == 3) throttle_t = torque_right;
```

- [ ] **Step 6: Build and test**

- [ ] **Step 7: Commit**

```bash
git add gdextension/src/differential.* gdextension/tests/test_differential.cpp gdextension/src/vehicle_body.*
git commit -m "feat: add LSD differential (Speed Dreams DIFF_LIMITED_SLIP)"
```

---

## Task 4: Proper Moment-Based Force Application

**Files:**
- Modify: `gdextension/src/vehicle_body.cpp`

Replace the current "longitudinal at center + lateral at wheel" hack with Speed Dreams proper moment calculations from `car.cpp:654-669`.

**Speed Dreams formula:**
```
Yaw:  M.z = Σ(-Fx[i] × y[i] + Fy[i] × x[i])
Roll: M.x = Σ(Fz[i] × y[i] + Fy[i] × h[i])  
Pitch: M.y = Σ(-Fz[i] × x[i] - Fx[i] × h[i])
```

- [ ] **Step 1: Rewrite force application section**

Replace step 7 in `_physics_process()`:

```cpp
    // 7. Apply wheel forces to body (Speed Dreams: car.cpp:654-669)
    Vector3 total_force = Vector3();
    Vector3 total_torque = Vector3();

    for (int i = 0; i < 4; i++) {
        if (!wheels[i] || !wheels[i]->get_is_on_ground()) continue;

        double wheel_steer = (i < 2) ? steer_rad : 0.0;

        Vector3 forward = -t.basis.get_column(2);
        Vector3 right = t.basis.get_column(0);
        Vector3 up = t.basis.get_column(1);

        if (std::abs(wheel_steer) > 0.001) {
            forward = forward.rotated(Vector3(0, 1, 0), wheel_steer);
            right = right.rotated(Vector3(0, 1, 0), wheel_steer);
        }

        double w_fx = wheels[i]->get_fx();
        double w_fy = -wheels[i]->get_fy();  // negate for opposing convention
        double w_fz = wheels[i]->get_suspension_force();

        // World-space forces from this wheel
        Vector3 wheel_force = forward * w_fx + right * w_fy;
        total_force += wheel_force;

        // Suspension force (upward at wheel position)
        Vector3 susp_force = up * w_fz;
        Vector3 wheel_pos = wheels[i]->get_position();
        apply_force(susp_force, wheel_pos);

        // Yaw moment: M.z = -Fx * y + Fy * x (Speed Dreams: car.cpp:666-667)
        double wx = wheels[i]->get_position().z;  // longitudinal dist from CG
        double wy = wheels[i]->get_position().x;  // lateral dist from CG
        double yaw = -w_fx * wy + w_fy * wx;

        // Apply yaw as torque around up axis
        total_torque += up * yaw;
    }

    // Apply net drive force at center (no roll torque)
    apply_central_force(total_force);
    // Apply yaw torque for steering
    apply_torque(total_torque);
```

- [ ] **Step 2: Build and test**

- [ ] **Step 3: Commit**

```bash
git add gdextension/src/vehicle_body.cpp
git commit -m "feat: proper moment-based force application (Speed Dreams car.cpp)"
```

---

## Task 5: Self-Aligning Torque

**Files:**
- Modify: `gdextension/src/wheel.h`
- Modify: `gdextension/src/wheel.cpp`
- Modify: `gdextension/src/vehicle_body.cpp`

Self-aligning torque makes the steering feel centered. From Speed Dreams `wheel.cpp:760-767`.

**Formula:** `torqueAlign = 0.025 * Fz * mu * kFriction * sin(2 * atan(sa / maxTorqueSlipAngle))`

- [ ] **Step 1: Add aligning torque to wheel**

In wheel.h, add:
```cpp
    double align_torque = 0.0;
```

Add getter:
```cpp
    double get_align_torque() const;
```

In wheel.cpp, after force relaxation, add:
```cpp
    // Self-aligning torque (Speed Dreams: wheel.cpp:760-767)
    double speed = body_velocity.length();
    if (std::abs(sy) > 0.000001 && speed > 1.5) {
        double optimal_slip = 0.1;  // slip angle at peak force
        double align_factor = 0.6;
        double max_torque_angle = align_factor * asin(std::min(optimal_slip, 1.0));
        double sa = atan2(vy, std::max(std::abs(vx), 0.5));
        align_torque = 0.025 * vertical_load * ground_friction *
                       sin(2.0 * atan(sa / std::max(max_torque_angle, 0.01)));
    } else {
        align_torque = 0.0;
    }
```

- [ ] **Step 2: Apply in vehicle_body.cpp**

In the yaw calculation, add aligning torque contribution:
```cpp
        // Self-aligning torque resists steering
        yaw += wheels[i]->get_align_torque();
```

- [ ] **Step 3: Build and test**

- [ ] **Step 4: Commit**

```bash
git add gdextension/src/wheel.* gdextension/src/vehicle_body.cpp
git commit -m "feat: add self-aligning torque for steering feel"
```

---

## Task 6: Update VehicleConfig for new parameters

**Files:**
- Modify: `resources/vehicle_config.gd`
- Modify: `src/vehicles/vehicle_controller.gd`
- Modify: all `.tres` files

- [ ] **Step 1: Add diff params to VehicleConfig**

In `resources/vehicle_config.gd`, add after arb_rear:
```gdscript
# Differential
@export var diff_slip_max: float = 0.75
@export var diff_lock_tq: float = 300.0
```

- [ ] **Step 2: Apply in vehicle_controller.gd**

In `_apply_config()`, after ARB section:
```gdscript
	# Differential config would go through C++ if exposed
	# For now LSD uses defaults (0.75 slip, 300 Nm lock)
```

- [ ] **Step 3: Add to .tres files**

Add to each car:
- Urbana: `diff_slip_max = 0.5` / `diff_lock_tq = 150.0`
- Strada: `diff_slip_max = 0.6` / `diff_lock_tq = 250.0`
- Veloce: `diff_slip_max = 0.75` / `diff_lock_tq = 300.0`
- Furio: `diff_slip_max = 0.85` / `diff_lock_tq = 400.0`
- Apex: `diff_slip_max = 0.95` / `diff_lock_tq = 500.0`

- [ ] **Step 4: Commit**

```bash
git add resources/ src/vehicles/
git commit -m "feat: add differential config to vehicle resources"
```
