# Garage — Vehicle Setup Screen Design Spec

**Date:** 2026-04-16

## Overview

Full vehicle setup screen accessible pre-course and from pause menu. Sliders for all car parameters with real-time stat bars.

## Flow

- Car Select → **Garage** → Track Select → Race
- Pause Menu → **Garage** → Resume Race (apply live)

## UI Layout

### Top: Stat Bars (4 horizontal bars)
- **Vitesse max** = f(power, mass, drag, top gear ratio)
- **Accélération** = f(torque, mass, grip, 1st gear ratio)
- **Grip** = f(tire_D, downforce, mass)
- **Stabilité** = f(ARB, suspension_stiffness, cg_height, mass)

### Bottom: Tabbed Sliders

| Tab | Parameter | Property | Min | Max | Step |
|-----|-----------|----------|-----|-----|------|
| Suspension | Raideur | suspension_stiffness | 20000 | 120000 | 1000 |
| Suspension | Amortissement | suspension_damping | 2000 | 12000 | 500 |
| Suspension | Hauteur de caisse | suspension_rest_length | 0.20 | 0.50 | 0.01 |
| Suspension | ARB Avant | arb_front | 1000 | 15000 | 500 |
| Suspension | ARB Arrière | arb_rear | 1000 | 15000 | 500 |
| Pneus | Composé | tire_D | preset: 1.2/1.6/2.0/3.0 | — | — |
| Aéro | Downforce | downforce_coefficient | 0.0 | 2.0 | 0.05 |
| Aéro | Surface frontale | frontal_area | 1.5 | 2.5 | 0.05 |
| Transmission | Gear 1-8 | gear_ratios[1-8] | 0.4 | 4.0 | 0.05 |
| Transmission | Final drive | final_drive_ratio | 2.0 | 5.0 | 0.1 |
| Freins | Force max | max_brake_torque | 1000 | 6000 | 100 |
| Freins | Répartition F/R | brake_bias | 0.40 | 0.70 | 0.01 |
| Différentiel | Slip max | diff_slip_max | 0.30 | 1.00 | 0.05 |
| Différentiel | Lock torque | diff_lock_tq | 100 | 800 | 25 |
| Châssis | Lest masse | mass (offset) | -100 | +100 | 5 |
| Châssis | CG hauteur | cg_height | 0.15 | 0.50 | 0.01 |
| Châssis | Poids F/R | front_weight_ratio | 0.35 | 0.55 | 0.01 |

### Controls
- "RESET DÉFAUT" button — restore original .tres values
- "APPLIQUER" button — return to previous screen
- Tab buttons along bottom to switch categories

## Files

- Create: `src/ui/garage.gd` + `garage.tscn` — main garage screen
- Create: `src/ui/garage_stats.gd` — stat bar calculation and display
- Create: `src/ui/garage_slider.gd` — reusable slider widget
- Modify: `src/ui/car_select.gd` — "GARAGE" button after car selection
- Modify: `src/ui/pause_menu.gd` — "GARAGE" button
- Modify: `src/vehicles/vehicle_controller.gd` — re-apply config on resume

## Storage

Modifications applied to `GameState.selected_car_config` in memory. Original values stored for reset. No disk persistence (resets on restart).
