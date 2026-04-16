class_name VehicleConfig
extends Resource

## Vehicle configuration data. Each car is defined by one of these resources.

# Display
@export var display_name: String = "Car"
@export var category: String = "Standard"
@export var horsepower: int = 200
@export var tire_type: String = "Sport"
@export var max_steer_angle: float = 0.55
@export var body_color: Color = Color(0.3, 0.3, 0.35)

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
@export var arb_front: float = 5000.0
@export var arb_rear: float = 3000.0

# Differential
@export var diff_slip_max: float = 0.75
@export var diff_lock_tq: float = 300.0

# Wheels
@export var wheel_radius: float = 0.33
