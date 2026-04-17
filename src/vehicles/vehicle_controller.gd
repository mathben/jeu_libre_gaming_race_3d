class_name VehicleController
extends Node

## Bridges player input to VehicleBody C++ physics.
## Attach as child of VehicleBody node.

@export var config: VehicleConfig

var vehicle_body: VehicleBody
var _nitro_charge: float = 100.0  # percentage
var _nitro_active: bool = false

func _ready() -> void:
	vehicle_body = get_parent() as VehicleBody
	if not vehicle_body:
		push_error("VehicleController must be child of VehicleBody")
		return
	# Defer apply so VehicleBody._ready() finds wheels first
	call_deferred("_apply_config")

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
	tire.mf_B = config.tire_B
	tire.mf_C = config.tire_C
	tire.mf_E = config.tire_E
	tire.mu = config.tire_D
	tire.lf_min = 0.8
	tire.lf_max = 1.1
	tire.lf_k = -3.0
	tire.op_load = config.mass * 9.81 / 4.0
	vehicle_body.set_tire_model(tire)

	if "arb_front" in config:
		vehicle_body.arb_front_K = config.arb_front
		vehicle_body.arb_rear_K = config.arb_rear

	# Apply body color to all body parts
	var mat := StandardMaterial3D.new()
	mat.albedo_color = config.body_color
	mat.metallic = 0.6
	mat.roughness = 0.3
	for part_name in ["BodyMesh", "Cabin", "Hood", "Spoiler", "SpoilerStandL", "SpoilerStandR"]:
		var part := vehicle_body.get_node_or_null(part_name)
		if part and part is CSGShape3D:
			part.material = mat
	# Cabin darker (windshield feel)
	var cabin := vehicle_body.get_node_or_null("Cabin")
	if cabin and cabin is CSGShape3D:
		var cabin_mat := StandardMaterial3D.new()
		cabin_mat.albedo_color = Color(0.1, 0.1, 0.15, 1)
		cabin_mat.metallic = 0.3
		cabin_mat.roughness = 0.1
		cabin.material = cabin_mat

func _physics_process(delta: float) -> void:
	if not vehicle_body:
		return

	# Block input during countdown
	if not GameState.race_active:
		vehicle_body.set_throttle(0.0)
		vehicle_body.set_brake(1.0)  # hold brakes during countdown
		vehicle_body.set_steering(0.0)
		return

	var throttle := Input.get_action_strength("throttle")
	var brake := Input.get_action_strength("brake")
	var speed := vehicle_body.get_speed_kmh()

	# Auto-reverse: hold brake when nearly stopped → go backward
	if brake > 0.5 and speed < 3.0 and throttle < 0.1:
		vehicle_body.set_throttle(brake * 0.5)  # reverse uses brake as gas
		vehicle_body.set_brake(0.0)
		if vehicle_body.get_current_gear() != 0:
			vehicle_body.shift_down()  # shift to reverse
			# Keep shifting down until reverse
			for i in range(6):
				if vehicle_body.get_current_gear() > 0:
					vehicle_body.shift_down()
	else:
		vehicle_body.set_throttle(throttle)
		vehicle_body.set_brake(brake)
		# Shift out of reverse when accelerating forward
		if throttle > 0.1 and vehicle_body.get_current_gear() == 0:
			vehicle_body.shift_up()

	var steer_input := Input.get_action_strength("steer_right") - Input.get_action_strength("steer_left")
	# Scale steering by car's max_steer_angle relative to the default (0.55 rad)
	var steer_scale := config.max_steer_angle / 0.55 if config else 1.0
	vehicle_body.set_steering(steer_input * steer_scale)

	if Input.is_action_just_pressed("shift_up"):
		vehicle_body.shift_up()
	if Input.is_action_just_pressed("shift_down"):
		vehicle_body.shift_down()

	# Nitro boost (N, Space, or gamepad A)
	var nitro_pressed: bool = Input.is_action_pressed("nitro")
	if nitro_pressed and _nitro_charge > 0.0 and speed > 5.0:
		_nitro_active = true
		_nitro_charge -= delta * 25.0  # drains in 4 seconds
		_nitro_charge = maxf(_nitro_charge, 0.0)
		# Apply forward boost force
		var fwd: Vector3 = -vehicle_body.global_transform.basis.z
		vehicle_body.apply_central_force(fwd * vehicle_body.mass * 8.0)
	else:
		_nitro_active = false
		# Recharge slowly when not using
		_nitro_charge = minf(_nitro_charge + delta * 5.0, 100.0)
