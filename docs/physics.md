# Physics Engine — Libre Racing 3D

## Overview

Physics ported from **Speed Dreams simuv5** (GPL), adapted for Godot 4.4 GDExtension (C++17). Runs at **120 Hz** fixed timestep.

## Architecture

```
VehicleBody (RigidBody3D)
├── Wheel × 4 (Node3D + RayCast3D)
│   ├── Suspension (2-stage spring-damper)
│   ├── TireModel (Pacejka Magic Formula)
│   └── Traction Control
├── Differential (LSD)
├── Engine (parabolic torque curve)
└── Transmission (auto-shift, 6-8 speeds)
```

## 1. Tire Model — Pacejka Magic Formula

**Source:** `speed-dreams-code/src/modules/simu/simuv5/wheel.cpp:731-757`

### Magic Formula
```
F = sin(C × atan(Bx × (1 - E) + E × atan(Bx)))
```
Where `Bx = B × slip`, slip capped at 150.

- **B** (stiffness): 10-15 — how fast grip builds with slip
- **C** (shape): 1.9 — controls curve shape
- **E** (curvature): -0.97 — tail behavior past peak

### Load Sensitivity
```
μ = μ_base × (lfMin + (lfMax - lfMin) × exp(lfK × Fz / opLoad))
```
- **μ_base** (tire_D): 1.2 to 5.0 depending on tire compound
- **lfMin**: 0.8 — minimum friction at high load
- **lfMax**: 1.1 — maximum friction at low load
- **lfK**: -3.0 — sensitivity rate
- **opLoad**: quarter car weight (N)

**Effect:** Heavier-loaded tires have lower friction coefficient → natural weight transfer behavior in corners and under braking.

### Combined Slip
```
s = sqrt(sx² + sy²)
F_total = F(s) × Fz × μ × surface_friction
fx = F_total × sx / s
fy = F_total × sy / s
```
Where:
- **sx** = longitudinal slip ratio = (wheel_speed - ground_speed) / max(|wheel_speed|, |ground_speed|)
- **sy** = sin(slip_angle) = sin(atan2(lateral_vel, forward_vel))

### Force Relaxation
**Source:** `FLOAT_RELAXATION2` macro, rate=50 → 50% smoothing per frame.
```
force = prev_force + 0.5 × (raw_force - prev_force)
```
Prevents snappy force changes that cause instability.

## 2. Suspension — 2-Stage Spring-Damper

**Source:** `speed-dreams-code/src/modules/simu/simuv5/susp.cpp`

### Spring
```
F_spring = -K × (x - x0) + F0
```
Clamped to ≥ 0 (no tension). K = 35,000 to 95,000 N/m depending on car.

### Damper (2-stage, asymmetric)
```
Slow (|v| < v1):  F = C1 × |v| + b1
Fast (|v| ≥ v1):  F = C2 × |v| + b2
```
Where b2 = (C1 - C2) × v1 + b1 ensures continuity.

- **Bump** (compression): C1=5000, C2=3000 N/m/s
- **Rebound** (extension): C1=4000, C2=2500 N/m/s
- **v1** = 0.5 m/s threshold

**Asymmetric:** Bump is stiffer than rebound → car compresses firmly over bumps but extends smoothly.

### Ground Detection
Each wheel has a `RayCast3D` pointing down by `(xMax + wheel_radius + 0.1)` meters. Compression calculated as:
```
susp.x = ground_dist - xMax
susp.v = clamp((x - prev_x) / dt, -2.0, 2.0)
```
Velocity clamped to prevent first-frame spike.

## 3. Anti-Roll Bar (ARB)

**Source:** `speed-dreams-code/src/modules/simu/simuv5/axle.cpp:104-135`

Per-axle stiffness resists differential compression:
```
diff = left_susp.x - right_susp.x
arb_force = K_arb × |diff|
right_wheel.axle_fz = +sign(diff) × arb_force
left_wheel.axle_fz  = -sign(diff) × arb_force
```
- Front ARB: 3,000 to 10,000 N/m
- Rear ARB: 2,000 to 7,000 N/m

**Effect:** Reduces body roll in corners without affecting straight-line behavior.

## 4. Differential — Limited Slip (LSD)

**Source:** `speed-dreams-code/src/modules/simu/simuv5/differential.cpp:301-330`

```
propTq = |drive_torque| / lockInputTq
rate = 1 - exp(-propTq²)
pressure = tanh(rate × (ω_right - ω_left))
bias = dSlipMax × 0.5 × pressure
torque_left  = drive_torque × (0.5 + bias)
torque_right = drive_torque × (0.5 - bias)
```

- **lockInputTq**: 150-600 Nm — torque for 66% lock engagement
- **dSlipMax**: 0.5-0.98 — maximum torque bias

**Effect:** Sends more torque to the slower wheel in corners, preventing inside wheel spin.

## 5. Engine & Transmission

### Engine Torque
Parabolic approximation:
```
peak_rpm = max_rpm × 0.6
normalized = (current_rpm - peak_rpm) / peak_rpm
torque = max_torque × (1 - normalized² × 0.4)
```
Range: 140 Nm (Urbana 110) to 900 Nm (Turismo EV).

### Auto-Shift
- **Shift up:** RPM > 85% of max, next gear has valid ratio
- **Shift down:** RPM < 30% of max, throttle > 10%
- Dynamically uses `gear_ratios.size()` — supports 5 to 8 speeds

### Gear Ratios
Array format: `[reverse, 1st, 2nd, ..., Nth]`
- Urbana 110: 5-speed, ratios 3.6→0.95
- Turismo EV: 8-speed, ratios 3.2→0.56

## 6. Force Application

### Drive Forces (longitudinal)
Applied at center of mass → no roll torque from acceleration.

### Lateral Forces
Applied at wheel positions → creates yaw torque for steering.
```
yaw = -Fx × wheel_y + Fy × wheel_x
```

### Suspension Forces
Applied at wheel positions → supports car weight, creates pitch/roll.

### Self-Aligning Torque
**Source:** `speed-dreams-code/src/modules/simu/simuv5/wheel.cpp:760-767`
```
torqueAlign = 0.025 × Fz × μ × surface_friction × sin(2 × atan(sa / maxTorqueAngle))
```
Adds yaw resistance that naturally centers steering.

### Angular Damping
Roll and pitch velocity damped (80 and 40 N·m·s/rad) to prevent oscillation.

## 7. Additional Systems

### Traction Control
Limits throttle torque when longitudinal slip > 0.25:
```
excess = (|sx| - 0.25) / 0.75
throttle *= (1 - clamp(excess, 0, 0.7))
```

### Rolling Resistance
```
F_roll = Fz × 0.015
```
Applied opposing velocity, scaled down below 0.5 m/s.

### Aerodynamic Drag
```
F_drag = 0.5 × ρ × Cd × A × v²
```
Where ρ=1.225 kg/m³, Cd=0.28-0.35, A=1.85-2.1 m².

### Weather
Rain reduces surface friction by 45%:
```
grip = 1.0 - rain_intensity × 0.45
```

## 8. Vehicle Parameters

| Car | HP | Torque | Mass | Tire μ | Gears | ARB F/R |
|-----|---:|-------:|-----:|-------:|------:|--------:|
| Urbana 110 | 90 | 140 | 980 | 1.2 | 5 | 3k/2k |
| Strada RS | 220 | 320 | 1350 | 1.6 | 6 | 4k/2.5k |
| Veloce GT | 380 | 400 | 1250 | 2.0 | 6 | 5k/3k |
| Furio 500 | 520 | 480 | 1150 | 2.5 | 6 | 6k/4k |
| Apex Proto | 700 | 550 | 950 | 3.0 | 7 | 8k/5k |
| Nemesis GT3 | 600 | 530 | 1200 | 2.8 | 7 | 7.5k/5k |
| Vortex RS | 750 | 620 | 1100 | 3.2 | 7 | 9k/6k |
| Turismo EV | 1000 | 900 | 1350 | 5.0 | 8 | 10k/7k |

## 9. Files

| File | Responsibility |
|------|---------------|
| `gdextension/src/tire_model.cpp` | Pacejka + load sensitivity |
| `gdextension/src/suspension.cpp` | 2-stage spring-damper |
| `gdextension/src/wheel.cpp` | Ground contact, slip, forces |
| `gdextension/src/vehicle_body.cpp` | Engine, transmission, force application |
| `gdextension/src/differential.cpp` | LSD torque split |
| `gdextension/tests/test_*.cpp` | Unit tests (doctest) |
