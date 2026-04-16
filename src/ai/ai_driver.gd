extends Node3D

## Simple AI driver that follows waypoints around the track.
## Attach to a VehicleBody with a Controller child.

var vehicle_body: VehicleBody
var waypoints: PackedVector3Array = PackedVector3Array()
var current_wp: int = 0
var target_speed: float = 60.0  # km/h

func setup(body: VehicleBody, wps: PackedVector3Array, speed: float) -> void:
	vehicle_body = body
	waypoints = wps
	target_speed = speed

func _physics_process(_delta: float) -> void:
	if not vehicle_body or not vehicle_body.is_inside_tree() or waypoints.size() < 2:
		return

	var car_pos: Vector3 = vehicle_body.global_position
	var target: Vector3 = waypoints[current_wp]

	# Check if reached waypoint
	var dist: float = car_pos.distance_to(target)
	if dist < 15.0:
		current_wp = (current_wp + 1) % waypoints.size()
		target = waypoints[current_wp]

	# Direction to target
	var to_target: Vector3 = (target - car_pos).normalized()
	var car_forward: Vector3 = -vehicle_body.global_transform.basis.z.normalized()
	var car_right: Vector3 = vehicle_body.global_transform.basis.x.normalized()

	# Steering: dot product with right vector
	var steer_dot: float = to_target.dot(car_right)
	var steer: float = clampf(steer_dot * 3.0, -1.0, 1.0)

	# Speed control
	var speed: float = vehicle_body.get_speed_kmh()
	var throttle: float = 0.0
	var brake: float = 0.0

	if speed < target_speed * 0.9:
		throttle = 1.0
	elif speed > target_speed * 1.1:
		brake = 0.5
	else:
		throttle = 0.3

	# Slow down for turns
	var angle_to_target: float = abs(steer_dot)
	if angle_to_target > 0.3 and speed > 40.0:
		throttle *= 0.3
		if speed > target_speed * 0.8:
			brake = 0.3

	vehicle_body.set_throttle(throttle)
	vehicle_body.set_brake(brake)
	vehicle_body.set_steering(steer)
