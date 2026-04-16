class_name TelemetryOverlay
extends CanvasLayer

## Debug overlay showing physics telemetry. Toggle with F3.

var _label: Label
var _visible: bool = false
var vehicle_body: VehicleBody

func _ready() -> void:
	_label = Label.new()
	_label.position = Vector2(10, 10)
	_label.add_theme_font_size_override("font_size", 14)
	_label.add_theme_color_override("font_color", Color.GREEN)
	_label.visible = false
	add_child(_label)

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_F3:
		_visible = not _visible
		_label.visible = _visible

func _physics_process(_delta: float) -> void:
	if not _visible or not vehicle_body:
		return

	var speed := vehicle_body.get_speed_kmh()
	var rpm := vehicle_body.get_engine_rpm()
	var gear := vehicle_body.get_current_gear()
	var vel := vehicle_body.get_linear_velocity()

	_label.text = "=== TELEMETRY ===\n"
	_label.text += "Speed: %.1f km/h\n" % speed
	_label.text += "RPM: %.0f\n" % rpm
	_label.text += "Gear: %d\n" % gear
	_label.text += "Velocity: (%.1f, %.1f, %.1f)\n" % [vel.x, vel.y, vel.z]
	_label.text += "FPS: %.0f\n" % Engine.get_frames_per_second()
