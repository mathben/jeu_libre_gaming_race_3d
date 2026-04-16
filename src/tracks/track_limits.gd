extends Node

## Detects when player goes off-track and applies slowdown penalty.

var vehicle_body: VehicleBody
var _off_track_time: float = 0.0
var _penalty_label: Label
var _penalty_layer: CanvasLayer
var _warning_shown: bool = false

func _ready() -> void:
	_penalty_layer = CanvasLayer.new()
	add_child(_penalty_layer)

	_penalty_label = Label.new()
	_penalty_label.text = "HORS PISTE!"
	_penalty_label.add_theme_font_size_override("font_size", 30)
	_penalty_label.add_theme_color_override("font_color", Color(1, 0.3, 0.3))
	_penalty_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.7))
	_penalty_label.add_theme_constant_override("shadow_offset_x", 2)
	_penalty_label.add_theme_constant_override("shadow_offset_y", 2)
	_penalty_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_penalty_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_penalty_label.position.y = -80
	_penalty_label.visible = false
	_penalty_layer.add_child(_penalty_label)

func _physics_process(delta: float) -> void:
	if not vehicle_body or not vehicle_body.is_inside_tree():
		return

	var pos: Vector3 = vehicle_body.global_position
	var on_track: bool = _is_on_any_track(pos)
	var speed: float = vehicle_body.get_speed_kmh()

	if not on_track and speed > 5.0:
		_off_track_time += delta
		_penalty_label.visible = true

		# Apply drag penalty when off-track for > 0.5s
		if _off_track_time > 0.5:
			var penalty_force: float = 800.0
			var vel: Vector3 = vehicle_body.get_linear_velocity()
			if vel.length() > 1.0:
				vehicle_body.apply_central_force(-vel.normalized() * penalty_force)
	else:
		_off_track_time = 0.0
		_penalty_label.visible = false

func _is_on_any_track(pos: Vector3) -> bool:
	# Oval track check
	if abs(pos.x) < 8.0 and pos.z > -155.0 and pos.z < 155.0:
		return true
	if abs(pos.x - 100.0) < 8.0 and pos.z > -155.0 and pos.z < 155.0:
		return true
	var d1: float = Vector2(pos.x - 50.0, pos.z - 150.0).length()
	if d1 > 40.0 and d1 < 60.0:
		return true
	var d2: float = Vector2(pos.x - 50.0, pos.z + 150.0).length()
	if d2 > 40.0 and d2 < 60.0:
		return true

	# Serpent track — generous bounds
	if abs(pos.x) < 45.0 and abs(pos.z) < 90.0:
		return true

	# Colline track — generous bounds
	if abs(pos.x) < 80.0 and abs(pos.z) < 95.0:
		return true

	return false
