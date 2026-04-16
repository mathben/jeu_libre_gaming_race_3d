class_name TelemetryOverlay
extends CanvasLayer

## Debug overlay with live speed graph + physics data. Toggle with F3.

var _label: Label
var _graph: Control
var _visible: bool = false
var vehicle_body: VehicleBody

# Speed history for graph
var _speed_history: PackedFloat64Array = PackedFloat64Array()
var _max_history: int = 600  # 5 seconds at 120Hz
var _time_elapsed: float = 0.0
var _peak_speed: float = 1.0

func _ready() -> void:
	# Text overlay
	_label = Label.new()
	_label.position = Vector2(10, 10)
	_label.add_theme_font_size_override("font_size", 13)
	_label.add_theme_color_override("font_color", Color.GREEN)
	_label.visible = false
	add_child(_label)

	# Speed graph
	_graph = Control.new()
	_graph.position = Vector2(10, 300)
	_graph.custom_minimum_size = Vector2(400, 200)
	_graph.size = Vector2(400, 200)
	_graph.visible = false
	_graph.draw.connect(_draw_graph)
	add_child(_graph)

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_F3:
		_visible = not _visible
		_label.visible = _visible
		_graph.visible = _visible

func _physics_process(delta: float) -> void:
	if not vehicle_body:
		return

	var speed: float = vehicle_body.get_speed_kmh()

	if _visible:
		_time_elapsed += delta

		# Record speed
		_speed_history.append(speed)
		if _speed_history.size() > _max_history:
			_speed_history.remove_at(0)

		# Track peak
		if speed > _peak_speed:
			_peak_speed = speed

		var rpm: float = vehicle_body.get_engine_rpm()
		var gear: int = vehicle_body.get_current_gear()
		var vel: Vector3 = vehicle_body.get_linear_velocity()
		var throttle_input: float = Input.get_action_strength("throttle")
		var brake_input: float = Input.get_action_strength("brake")

		# Acceleration estimate (m/s² from velocity change)
		var speed_ms: float = vel.length()

		_label.text = "=== TELEMETRY ===\n"
		_label.text += "Speed: %.1f km/h (peak: %.1f)\n" % [speed, _peak_speed]
		_label.text += "Speed: %.1f m/s\n" % speed_ms
		_label.text += "RPM: %.0f\n" % rpm
		_label.text += "Gear: %d\n" % gear
		_label.text += "Throttle: %.0f%%  Brake: %.0f%%\n" % [throttle_input * 100, brake_input * 100]
		_label.text += "Velocity: (%.1f, %.1f, %.1f)\n" % [vel.x, vel.y, vel.z]
		_label.text += "Time: %.1f s\n" % _time_elapsed
		_label.text += "FPS: %.0f\n" % Engine.get_frames_per_second()
		_label.text += "\nPress R to reset timer/graph"

		_graph.queue_redraw()

	# Reset with R key
	if Input.is_key_pressed(KEY_R):
		_speed_history.clear()
		_peak_speed = 1.0
		_time_elapsed = 0.0

func _draw_graph() -> void:
	if _speed_history.size() < 2:
		return

	var w: float = 400.0
	var h: float = 200.0

	# Background
	_graph.draw_rect(Rect2(0, 0, w, h), Color(0, 0, 0, 0.7))

	# Grid lines and labels
	var max_speed: float = max(_peak_speed, 100.0)
	# Round up to next 50
	max_speed = ceil(max_speed / 50.0) * 50.0

	for spd in [50, 100, 150, 200, 250, 300]:
		if spd > max_speed:
			break
		var y_pos: float = h - (float(spd) / max_speed) * h
		_graph.draw_line(Vector2(0, y_pos), Vector2(w, y_pos), Color(0.3, 0.3, 0.3), 1.0)
		_graph.draw_string(ThemeDB.fallback_font, Vector2(2, y_pos - 2), "%d" % spd, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.5, 0.5, 0.5))

	# Speed curve
	var points: PackedVector2Array = PackedVector2Array()
	var count: int = _speed_history.size()
	for i in range(count):
		var x_pos: float = (float(i) / float(_max_history)) * w
		var y_pos: float = h - (_speed_history[i] / max_speed) * h
		points.append(Vector2(x_pos, y_pos))

	if points.size() >= 2:
		_graph.draw_polyline(points, Color.GREEN, 2.0)

	# 100 km/h marker
	var y100: float = h - (100.0 / max_speed) * h
	_graph.draw_line(Vector2(0, y100), Vector2(w, y100), Color(1, 0.3, 0.3, 0.6), 1.0)
	_graph.draw_string(ThemeDB.fallback_font, Vector2(w - 80, y100 - 2), "100 km/h", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(1, 0.3, 0.3))

	# Labels
	_graph.draw_string(ThemeDB.fallback_font, Vector2(5, 15), "SPEED (km/h) — 5s window", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color.WHITE)
	_graph.draw_string(ThemeDB.fallback_font, Vector2(5, h - 5), "Time: %.1fs" % _time_elapsed, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color.YELLOW)

	# Border
	_graph.draw_rect(Rect2(0, 0, w, h), Color(0.4, 0.4, 0.4), false, 1.0)
