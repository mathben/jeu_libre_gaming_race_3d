class_name HoodCamera
extends Camera3D

## First-person hood/bumper camera fixed to car.

@export var target_path: NodePath
@export var offset: Vector3 = Vector3(0, 1.1, 0.8)

var _target: Node3D

func _ready() -> void:
	_target = get_node_or_null(target_path)

func _physics_process(_delta: float) -> void:
	if not _target or not _target.is_inside_tree():
		return

	var t := _target.global_transform
	global_position = t.origin + t.basis * offset
	global_transform.basis = t.basis
