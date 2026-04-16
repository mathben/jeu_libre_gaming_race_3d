extends Node3D

## AI driver that follows waypoints with varied behavior.

var vehicle_body: VehicleBody
var waypoints: PackedVector3Array = PackedVector3Array()
var current_wp: int = 0
var target_speed: float = 60.0  # km/h

# Personality variation
var _aggression: float = 1.0      # 0.5 = cautious, 1.5 = aggressive
var _consistency: float = 1.0     # lower = more mistakes
var _noise_timer: float = 0.0
var _steer_noise: float = 0.0
var _stuck_timer: float = 0.0

func setup(body: VehicleBody, wps: PackedVector3Array, speed: float) -> void:
	vehicle_body = body
	waypoints = wps
	target_speed = speed
	# Random personality
	_aggression = randf_range(0.7, 1.3)
	_consistency = randf_range(0.85, 1.0)

func _physics_process(delta: float) -> void:
	if not vehicle_body or not vehicle_body.is_inside_tree() or waypoints.size() < 2:
		return

	var car_pos: Vector3 = vehicle_body.global_position
	var target: Vector3 = waypoints[current_wp]
	var speed: float = vehicle_body.get_speed_kmh()

	# Check if reached waypoint
	var dist: float = car_pos.distance_to(target)
	if dist < 15.0:
		current_wp = (current_wp + 1) % waypoints.size()
		target = waypoints[current_wp]

	# Look ahead: also consider next waypoint for smoother cornering
	var next_wp: int = (current_wp + 1) % waypoints.size()
	var next_target: Vector3 = waypoints[next_wp]
	var blend: float = clampf(1.0 - dist / 30.0, 0.0, 0.5)
	var aim_point: Vector3 = target.lerp(next_target, blend)

	# Direction to aim point
	var to_target: Vector3 = (aim_point - car_pos).normalized()
	var car_forward: Vector3 = -vehicle_body.global_transform.basis.z.normalized()
	var car_right: Vector3 = vehicle_body.global_transform.basis.x.normalized()

	# Steering with smoothing
	var steer_dot: float = to_target.dot(car_right)
	# Slight random noise for natural feel
	_noise_timer += delta
	if _noise_timer > 0.3:
		_noise_timer = 0.0
		_steer_noise = randf_range(-0.05, 0.05) * (1.0 - _consistency)
	var steer: float = clampf((steer_dot * 2.5 + _steer_noise) * _aggression, -1.0, 1.0)

	# Speed control
	var throttle: float = 0.0
	var brake: float = 0.0
	var adjusted_target: float = target_speed * _aggression

	if speed < adjusted_target * 0.85:
		throttle = 1.0
	elif speed < adjusted_target:
		throttle = 0.5
	elif speed > adjusted_target * 1.15:
		brake = 0.4
	else:
		throttle = 0.2

	# Slow down for sharp turns (look at angle to next waypoint)
	var angle_to_next: float = abs(steer_dot)
	if angle_to_next > 0.2 and speed > 30.0:
		var turn_brake: float = clampf((angle_to_next - 0.2) * 2.0, 0.0, 0.8)
		throttle *= (1.0 - turn_brake)
		if speed > adjusted_target * 0.7:
			brake = maxf(brake, turn_brake * 0.5)

	# Stuck detection — reverse if not moving
	if speed < 2.0:
		_stuck_timer += delta
		if _stuck_timer > 3.0:
			# Try reversing
			vehicle_body.set_throttle(0.5)
			vehicle_body.set_brake(0.0)
			vehicle_body.set_steering(-steer)
			for i in range(6):
				vehicle_body.shift_down()
			_stuck_timer = -2.0  # reverse for 2 seconds
			return
	else:
		_stuck_timer = 0.0

	# Make sure in forward gear
	if vehicle_body.get_current_gear() == 0 and speed < 1.0:
		vehicle_body.shift_up()

	vehicle_body.set_throttle(throttle)
	vehicle_body.set_brake(brake)
	vehicle_body.set_steering(steer)
