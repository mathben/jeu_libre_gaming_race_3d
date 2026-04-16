class_name ChaseCamera
extends Camera3D

## Third-person chase camera with spring-arm behavior.

@export var target_path: NodePath
@export var distance: float = 6.0
@export var height: float = 2.5
@export var look_ahead: float = 3.0
@export var spring_stiffness: float = 5.0
@export var rotation_speed: float = 3.0

var _target: Node3D
var _current_offset: Vector3
var _orbit_angle: float = 0.0  # radians, 0 = behind car
var _orbit_target: float = 0.0

func _ready() -> void:
	_target = get_node_or_null(target_path)
	if _target and _target.is_inside_tree():
		_current_offset = Vector3(0, height, distance)
		global_position = _target.global_position + _current_offset
		look_at(_target.global_position)

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed:
		if event.keycode == KEY_U:
			_orbit_target -= PI / 4.0  # rotate 45° left
		elif event.keycode == KEY_I:
			_orbit_target = 0.0  # reset to behind

func _physics_process(delta: float) -> void:
	if not _target or not _target.is_inside_tree():
		return

	# Smooth orbit angle
	_orbit_angle = lerp(_orbit_angle, _orbit_target, 5.0 * delta)

	var target_basis := _target.global_transform.basis
	var back := target_basis.z.normalized()

	# Rotate camera direction around car by orbit angle
	var cam_dir := back.rotated(Vector3.UP, _orbit_angle)
	var desired_pos := _target.global_position + cam_dir * distance + Vector3.UP * height

	global_position = global_position.lerp(desired_pos, spring_stiffness * delta)

	var look_target := _target.global_position + Vector3.UP * 0.5
	look_at(look_target, Vector3.UP)
