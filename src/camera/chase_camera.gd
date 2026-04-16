class_name ChaseCamera
extends Camera3D

## Third-person chase camera with speed effects.

@export var target_path: NodePath
@export var distance: float = 6.0
@export var height: float = 2.5
@export var look_ahead: float = 3.0
@export var spring_stiffness: float = 5.0

var _target: Node3D
var _orbit_angle: float = 0.0
var _orbit_target: float = 0.0
var _base_fov: float = 70.0
var _shake_intensity: float = 0.0

func _ready() -> void:
	_target = get_node_or_null(target_path)
	fov = _base_fov
	if _target and _target.is_inside_tree():
		global_position = _target.global_position + Vector3(0, height, distance)
		look_at(_target.global_position)

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed:
		if event.keycode == KEY_U:
			_orbit_target -= PI / 4.0
		elif event.keycode == KEY_I:
			_orbit_target = 0.0

func _physics_process(delta: float) -> void:
	if not _target or not _target.is_inside_tree():
		return

	_orbit_angle = lerp(_orbit_angle, _orbit_target, 5.0 * delta)

	var target_basis := _target.global_transform.basis
	var back := target_basis.z.normalized()
	var cam_dir := back.rotated(Vector3.UP, _orbit_angle)

	# Speed-dependent distance (pull back at high speed)
	var speed: float = _target.get_linear_velocity().length() * 3.6  # km/h
	var speed_factor: float = clampf(speed / 200.0, 0.0, 1.0)
	var dynamic_dist: float = distance + speed_factor * 3.0
	var dynamic_height: float = height + speed_factor * 0.5

	var desired_pos := _target.global_position + cam_dir * dynamic_dist + Vector3.UP * dynamic_height
	global_position = global_position.lerp(desired_pos, spring_stiffness * delta)

	# Speed-dependent FOV (wider at high speed)
	var target_fov: float = _base_fov + speed_factor * 15.0
	fov = lerp(fov, target_fov, 3.0 * delta)

	# Camera shake at very high speed
	_shake_intensity = speed_factor * 0.03
	var shake := Vector3(
		randf_range(-_shake_intensity, _shake_intensity),
		randf_range(-_shake_intensity, _shake_intensity),
		0
	)

	var look_target := _target.global_position + Vector3.UP * 0.5 + shake
	look_at(look_target, Vector3.UP)
