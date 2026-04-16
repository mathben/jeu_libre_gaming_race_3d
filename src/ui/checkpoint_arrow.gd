extends Control

## Arrow pointing towards the next checkpoint.

var vehicle_body: VehicleBody
var checkpoint_system: CheckpointSystem

# Checkpoint positions on oval track
var _checkpoint_positions: PackedVector3Array = PackedVector3Array([
	Vector3(0, 1, 0),
	Vector3(50, 1, 150),
	Vector3(100, 1, 0),
	Vector3(50, 1, -150),
])

func _ready() -> void:
	custom_minimum_size = Vector2(60, 60)
	size = Vector2(60, 60)

func _draw() -> void:
	if not vehicle_body or not vehicle_body.is_inside_tree() or not checkpoint_system:
		return

	var idx: int = checkpoint_system.next_checkpoint_index
	if idx >= _checkpoint_positions.size():
		return

	var target: Vector3 = _checkpoint_positions[idx]
	var car_pos: Vector3 = vehicle_body.global_position
	var car_fwd: Vector3 = -vehicle_body.global_transform.basis.z

	var to_target: Vector3 = (target - car_pos).normalized()
	var angle: float = atan2(to_target.x, to_target.z) - atan2(car_fwd.x, car_fwd.z)

	var center := size / 2.0
	var arrow_len: float = 22.0

	# Arrow triangle
	var tip := center + Vector2(sin(angle), -cos(angle)) * arrow_len
	var left := center + Vector2(sin(angle - 2.5), -cos(angle - 2.5)) * 12.0
	var right := center + Vector2(sin(angle + 2.5), -cos(angle + 2.5)) * 12.0

	# Background circle
	draw_circle(center, 28.0, Color(0, 0, 0, 0.5))
	draw_arc(center, 28.0, 0, TAU, 32, Color(0.4, 0.4, 0.4), 1.5)

	# Distance
	var dist: float = car_pos.distance_to(target)
	var color: Color = Color.GREEN if dist < 50.0 else Color.YELLOW if dist < 100.0 else Color.WHITE

	draw_colored_polygon(PackedVector2Array([tip, left, right]), color)

	# Distance text
	draw_string(ThemeDB.fallback_font, Vector2(center.x - 12, center.y + 38), "%dm" % int(dist), HORIZONTAL_ALIGNMENT_CENTER, 30, 10, Color.WHITE)

func _process(_delta: float) -> void:
	queue_redraw()
