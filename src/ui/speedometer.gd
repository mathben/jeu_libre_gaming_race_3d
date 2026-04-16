extends Control

## Visual speedometer gauge with needle.

var vehicle_body: VehicleBody
var _max_speed: float = 300.0

func _ready() -> void:
	custom_minimum_size = Vector2(160, 160)
	size = Vector2(160, 160)

func _draw() -> void:
	var center := size / 2.0
	var radius: float = 70.0

	# Background arc
	draw_arc(center, radius, deg_to_rad(135), deg_to_rad(405), 64, Color(0.2, 0.2, 0.25), 8.0)

	# Speed tick marks
	for i in range(7):
		var spd: float = float(i) * 50.0
		var angle: float = deg_to_rad(135 + (spd / _max_speed) * 270.0)
		var inner: Vector2 = center + Vector2(cos(angle), sin(angle)) * (radius - 10)
		var outer: Vector2 = center + Vector2(cos(angle), sin(angle)) * radius
		draw_line(inner, outer, Color(0.6, 0.6, 0.6), 2.0)
		var text_pos: Vector2 = center + Vector2(cos(angle), sin(angle)) * (radius - 20)
		draw_string(ThemeDB.fallback_font, text_pos - Vector2(8, -4), str(int(spd)), HORIZONTAL_ALIGNMENT_CENTER, -1, 9, Color(0.6, 0.6, 0.6))

	if not vehicle_body or not vehicle_body.is_inside_tree():
		return

	var speed: float = vehicle_body.get_speed_kmh()
	var clamped: float = clampf(speed, 0.0, _max_speed)

	# Needle
	var needle_angle: float = deg_to_rad(135 + (clamped / _max_speed) * 270.0)
	var needle_end: Vector2 = center + Vector2(cos(needle_angle), sin(needle_angle)) * (radius - 5)
	draw_line(center, needle_end, Color.RED, 2.5)

	# Center dot
	draw_circle(center, 4.0, Color.WHITE)

	# Digital speed
	draw_string(ThemeDB.fallback_font, Vector2(center.x - 20, center.y + 30), "%d" % int(speed), HORIZONTAL_ALIGNMENT_CENTER, 40, 18, Color.WHITE)
	draw_string(ThemeDB.fallback_font, Vector2(center.x - 12, center.y + 42), "km/h", HORIZONTAL_ALIGNMENT_CENTER, 30, 10, Color(0.5, 0.5, 0.5))

func _process(_delta: float) -> void:
	queue_redraw()
