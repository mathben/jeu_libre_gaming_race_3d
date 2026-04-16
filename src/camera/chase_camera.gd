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

func _ready() -> void:
	_target = get_node_or_null(target_path)
	if _target:
		_current_offset = Vector3(0, height, distance)
		global_position = _target.global_position + _current_offset
		look_at(_target.global_position)

func _physics_process(delta: float) -> void:
	if not _target:
		return

	var target_basis := _target.global_transform.basis
	var back := target_basis.z.normalized()
	var desired_pos := _target.global_position + back * distance + Vector3.UP * height

	global_position = global_position.lerp(desired_pos, spring_stiffness * delta)

	var look_target := _target.global_position - back * look_ahead + Vector3.UP * 0.5
	look_at(look_target, Vector3.UP)
