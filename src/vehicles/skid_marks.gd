extends Node3D

## Draws skid marks on the ground when tires slide.

var vehicle_body: VehicleBody
var _marks: Array[MeshInstance3D] = []
var _max_marks: int = 200
var _mark_mat: StandardMaterial3D

func _ready() -> void:
	_mark_mat = StandardMaterial3D.new()
	_mark_mat.albedo_color = Color(0.05, 0.05, 0.05, 0.6)
	_mark_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mark_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

func _physics_process(_delta: float) -> void:
	if not vehicle_body or not vehicle_body.is_inside_tree():
		return

	var vel: Vector3 = vehicle_body.get_linear_velocity()
	var speed: float = vel.length() * 3.6
	if speed < 10.0:
		return

	var t: Transform3D = vehicle_body.global_transform
	var right: Vector3 = t.basis.x
	var lateral: float = abs(vel.dot(right))

	if lateral < 2.0:
		return

	# Place marks at rear wheel positions
	var scene := get_tree().current_scene
	if not scene:
		return

	for offset_x in [-0.775, 0.775]:
		var world_pos: Vector3 = t.origin + t.basis * Vector3(offset_x, -0.3, -1.3)
		world_pos.y = 0.005  # just above ground

		var quad := QuadMesh.new()
		quad.size = Vector2(0.25, 0.6)

		var mi := MeshInstance3D.new()
		mi.mesh = quad
		mi.material_override = _mark_mat
		scene.add_child(mi)
		mi.global_position = world_pos
		mi.rotate_x(-PI / 2.0)
		mi.rotate_y(atan2(vel.x, vel.z))
		_marks.append(mi)

	# Cleanup old marks
	while _marks.size() > _max_marks:
		var old: MeshInstance3D = _marks.pop_front()
		old.queue_free()
