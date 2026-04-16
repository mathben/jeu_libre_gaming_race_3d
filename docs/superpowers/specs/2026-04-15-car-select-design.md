# Car Selection Screen — Design Spec

**Date :** 2026-04-15

## Overview

Add a car selection screen between main menu and race. Player picks from 5 cars with visible stats, then starts the race with that car.

## Flow

Menu Principal → **Sélection Voiture** → Course

## Cars

| Nom | Catégorie | Puissance | Couple | Masse | Pneus (tire_D) | Steering (rad) |
|---|---|---|---|---|---|---|
| Urbana 110 | Citadine | 90 ch | 140 Nm | 980 kg | Confort (1.2) | 0.65 |
| Strada RS | Berline sport | 220 ch | 320 Nm | 1350 kg | Sport (1.6) | 0.55 |
| Veloce GT | Grand Tourisme | 380 ch | 400 Nm | 1250 kg | Sport+ (2.0) | 0.50 |
| Furio 500 | Supercar | 520 ch | 480 Nm | 1150 kg | Compétition (2.5) | 0.45 |
| Apex Proto | Prototype | 700 ch | 550 Nm | 950 kg | Slick (3.0) | 0.40 |

## Files

- Modify: `resources/vehicle_config.gd` — add display_name, category, horsepower, tire_type, max_steer_angle
- Create: `src/vehicles/urbana_110.tres`
- Create: `src/vehicles/strada_rs.tres`
- Modify: `src/vehicles/default_car.tres` → rename to `veloce_gt.tres`
- Create: `src/vehicles/furio_500.tres`
- Create: `src/vehicles/apex_proto.tres`
- Create: `src/game_state.gd` — autoload, stores selected_car_config
- Create: `src/ui/car_select.gd` + `car_select.tscn` — selection grid UI
- Modify: `src/ui/main_menu.gd` — "Course Rapide" goes to car_select
- Modify: `scenes/race.tscn` + `src/main.gd` — read car from GameState
- Modify: `project.godot` — register GameState autoload

## GameState Autoload

Simple script holding `selected_car_config: VehicleConfig`. Car select writes it, race scene reads it.

## UI Layout

5 cards in horizontal row. Each card shows: name, category, torque, horsepower, tire type, steering, mass. Selected card highlighted. "Démarrer" button at bottom.
