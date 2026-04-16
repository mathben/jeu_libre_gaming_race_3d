class_name Minimap
extends Control

## Top-down minimap showing car position on track.

var vehicle_body: VehicleBody
var _map_size: float = 150.0
var _world_scale: float = 0.35  # world meters to pixels

func _ready() -> void:
	custom_minimum_size = Vector2(_map_size, _map_size)
	size = Vector2(_map_size, _map_size)

func _draw() -> void:
	# Background
	draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.6))
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.4, 0.4, 0.4), false, 1.0)

	var center := size / 2.0

	if not vehicle_body or not vehicle_body.is_inside_tree():
		return

	var car_pos := vehicle_body.global_position
	var car_fwd := -vehicle_body.global_transform.basis.z.normalized()

	# Draw oval track outline (relative to car position)
	# Straight1 at x=0, Straight2 at x=100, turns at z=±150, radius 50
	_draw_track_line(car_pos, center, Vector3(0, 0, -150), Vector3(0, 0, 150))
	_draw_track_line(car_pos, center, Vector3(100, 0, -150), Vector3(100, 0, 150))

	# Draw turn arcs
	for turn_z in [150.0, -150.0]:
		var turn_center := Vector3(50, 0, turn_z)
		var prev_pt := Vector2.ZERO
		for j in range(33):
			var angle: float = float(j) / 32.0 * PI
			if turn_z < 0:
				angle += PI
			var wx: float = turn_center.x + 50.0 * cos(angle)
			var wz: float = turn_center.z + 50.0 * sin(angle)
			var screen_pt := _world_to_map(Vector3(wx, 0, wz), car_pos, center)
			if j > 0:
				draw_line(prev_pt, screen_pt, Color(0.5, 0.5, 0.5), 1.5)
			prev_pt = screen_pt

	# Draw car as triangle
	var car_screen := center  # car always at center
	var fwd_2d := Vector2(car_fwd.x, -car_fwd.z).normalized()
	var right_2d := Vector2(fwd_2d.y, -fwd_2d.x)

	var tri := PackedVector2Array([
		car_screen + fwd_2d * 6.0,
		car_screen - fwd_2d * 4.0 + right_2d * 3.5,
		car_screen - fwd_2d * 4.0 - right_2d * 3.5,
	])
	draw_colored_polygon(tri, Color.RED)

	# Speed text
	if vehicle_body:
		var spd: int = int(vehicle_body.get_speed_kmh())
		draw_string(ThemeDB.fallback_font, Vector2(5, _map_size - 5), "%d km/h" % spd, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color.WHITE)

func _world_to_map(world_pos: Vector3, car_pos: Vector3, center: Vector2) -> Vector2:
	var dx: float = (world_pos.x - car_pos.x) * _world_scale
	var dz: float = (world_pos.z - car_pos.z) * _world_scale
	return center + Vector2(dx, -dz)

func _draw_track_line(car_pos: Vector3, center: Vector2, from: Vector3, to: Vector3) -> void:
	var a := _world_to_map(from, car_pos, center)
	var b := _world_to_map(to, car_pos, center)
	draw_line(a, b, Color(0.5, 0.5, 0.5), 1.5)

func _process(_delta: float) -> void:
	queue_redraw()
