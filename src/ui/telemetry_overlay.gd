class_name TelemetryOverlay
extends CanvasLayer

## Debug overlay with live speed graph + physics data. Toggle with F3.

var _root: Control
var _label: Label
var _graph: SpeedGraph
var _visible: bool = true  # visible by default for debugging
var vehicle_body: VehicleBody

var _speed_history: PackedFloat64Array = PackedFloat64Array()
var _max_history: int = 600  # 5 seconds at 120Hz
var _time_elapsed: float = 0.0
var _peak_speed: float = 1.0
var _zero_to_100: float = -1.0  # time to reach 100 km/h
var _zero_to_200: float = -1.0  # time to reach 200 km/h
var _accel_started: bool = false
var _accel_start_time: float = 0.0

func _ready() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.visible = true
	add_child(_root)

	_label = Label.new()
	_label.position = Vector2(10, 750)
	_label.add_theme_font_size_override("font_size", 13)
	_label.add_theme_color_override("font_color", Color.GREEN)
	_root.add_child(_label)

	_graph = SpeedGraph.new()
	_graph.position = Vector2(10, 830)
	_graph.size = Vector2(400, 200)
	_root.add_child(_graph)

	var controls := Label.new()
	controls.position = Vector2(420, 830)
	controls.add_theme_font_size_override("font_size", 12)
	controls.add_theme_color_override("font_color", Color(0.7, 0.7, 0.8))
	controls.text = "--- CONTROLS ---\n"
	controls.text += "W      Gas (accelerate)\n"
	controls.text += "S      Brake\n"
	controls.text += "A      Steer right\n"
	controls.text += "D      Steer left\n"
	controls.text += "E      Shift up\n"
	controls.text += "Q      Shift down\n"
	controls.text += "C      Toggle camera\n"
	controls.text += "U      Orbit camera left\n"
	controls.text += "I      Reset camera angle\n"
	controls.text += "T/F3   Toggle telemetry\n"
	controls.text += "R      Reset timer/graph\n"
	controls.text += "N/SPC  Nitro boost\n"
	controls.text += "X      Reset car\n"
	controls.text += "5/F5   Toggle rain\n"
	controls.text += "P/ESC  Pause menu\n"
	controls.text += "8/F8   Record video\n"
	controls.text += "PIT    Drive into pit zone"
	_root.add_child(controls)

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and (event.keycode == KEY_F3 or event.keycode == KEY_T):
		_visible = not _visible
		_root.visible = _visible

func _physics_process(delta: float) -> void:
	if not vehicle_body or not vehicle_body.is_inside_tree():
		return

	var speed: float = vehicle_body.get_speed_kmh()

	if _visible:
		_time_elapsed += delta
		_speed_history.append(speed)
		if _speed_history.size() > _max_history:
			_speed_history.remove_at(0)
		if speed > _peak_speed:
			_peak_speed = speed

		var rpm: float = vehicle_body.get_engine_rpm()
		var gear: int = vehicle_body.get_current_gear()
		var vel: Vector3 = vehicle_body.get_linear_velocity()
		var throttle_input: float = Input.get_action_strength("throttle")
		var brake_input: float = Input.get_action_strength("brake")

		# Acceleration from speed delta
		var accel: float = 0.0
		if _speed_history.size() >= 2:
			var prev_spd: float = _speed_history[_speed_history.size() - 2]
			accel = (speed - prev_spd) / 3.6 / delta  # m/s²

		# Auto 0-100 / 0-200 timer
		if not _accel_started and speed > 2.0 and throttle_input > 0.5:
			_accel_started = true
			_accel_start_time = _time_elapsed
			_zero_to_100 = -1.0
			_zero_to_200 = -1.0
		if _accel_started:
			if _zero_to_100 < 0 and speed >= 100.0:
				_zero_to_100 = _time_elapsed - _accel_start_time
			if _zero_to_200 < 0 and speed >= 200.0:
				_zero_to_200 = _time_elapsed - _accel_start_time
		if speed < 1.0:
			_accel_started = false

		_label.text = "=== TELEMETRY ===\n"
		_label.text += "Speed: %.1f km/h (peak: %.1f)\n" % [speed, _peak_speed]
		_label.text += "Accel: %.1f m/s² (%.2f g)\n" % [accel, accel / 9.81]
		_label.text += "RPM: %.0f  Gear: %d (auto)\n" % [rpm, gear]
		_label.text += "Throttle: %.0f%%  Brake: %.0f%%\n" % [throttle_input * 100, brake_input * 100]
		var t100: String = "%.2fs" % _zero_to_100 if _zero_to_100 > 0 else "---"
		var t200: String = "%.2fs" % _zero_to_200 if _zero_to_200 > 0 else "---"
		_label.text += "0-100: %s  0-200: %s\n" % [t100, t200]
		_label.text += "Height: %.2f m  FPS: %.0f\n" % [vehicle_body.global_position.y, Engine.get_frames_per_second()]
		_label.text += "\n[R] reset"

		_graph.speed_history = _speed_history
		_graph.peak_speed = _peak_speed
		_graph.time_elapsed = _time_elapsed
		_graph.max_history = _max_history
		_graph.queue_redraw()

	if Input.is_key_pressed(KEY_R):
		_speed_history.clear()
		_peak_speed = 1.0
		_time_elapsed = 0.0
		_zero_to_100 = -1.0
		_zero_to_200 = -1.0
		_accel_started = false


class SpeedGraph extends Control:
	var speed_history: PackedFloat64Array
	var peak_speed: float = 1.0
	var time_elapsed: float = 0.0
	var max_history: int = 600

	func _draw() -> void:
		if speed_history == null or speed_history.size() < 2:
			return

		var w: float = size.x
		var h: float = size.y
		var max_speed: float = max(peak_speed, 100.0)
		max_speed = ceil(max_speed / 50.0) * 50.0

		# Background
		draw_rect(Rect2(0, 0, w, h), Color(0, 0, 0, 0.8))

		# Grid
		var spd_val: int = 50
		while spd_val <= int(max_speed):
			var yp: float = h - (float(spd_val) / max_speed) * h
			draw_line(Vector2(0, yp), Vector2(w, yp), Color(0.3, 0.3, 0.3), 1.0)
			draw_string(ThemeDB.fallback_font, Vector2(3, yp - 2), str(spd_val), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.5, 0.5, 0.5))
			spd_val += 50

		# 100 km/h line
		var y100: float = h - (100.0 / max_speed) * h
		draw_line(Vector2(0, y100), Vector2(w, y100), Color(1, 0.2, 0.2, 0.7), 2.0)
		draw_string(ThemeDB.fallback_font, Vector2(w - 75, y100 - 3), "100 km/h", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(1, 0.3, 0.3))

		# Speed curve
		var pts: PackedVector2Array = PackedVector2Array()
		var count: int = speed_history.size()
		for i in range(count):
			var xp: float = (float(i) / float(max_history)) * w
			var yp: float = h - (speed_history[i] / max_speed) * h
			pts.append(Vector2(xp, yp))

		if pts.size() >= 2:
			draw_polyline(pts, Color.GREEN, 2.0)

		# Title
		draw_string(ThemeDB.fallback_font, Vector2(5, 14), "SPEED (km/h)", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color.WHITE)
		draw_string(ThemeDB.fallback_font, Vector2(w - 80, 14), "%.1fs" % time_elapsed, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color.YELLOW)

		# Border
		draw_rect(Rect2(0, 0, w, h), Color(0.5, 0.5, 0.5), false, 1.0)
