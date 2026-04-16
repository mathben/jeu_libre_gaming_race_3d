extends Control

## Animated banner messages during race (wrong way, new lap, final lap).

var vehicle_body: VehicleBody
var checkpoint_system: CheckpointSystem
var _label: Label
var _timer: float = 0.0
var _showing: bool = false
var _last_lap: int = -1

# Wrong way detection
var _wrong_way_timer: float = 0.0

var _checkpoint_positions: PackedVector3Array = PackedVector3Array([
	Vector3(0, 0, 0), Vector3(50, 0, 150),
	Vector3(100, 0, 0), Vector3(50, 0, -150),
])

func _ready() -> void:
	_label = Label.new()
	_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_label.position.y = 150
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.add_theme_font_size_override("font_size", 42)
	_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	_label.add_theme_constant_override("shadow_offset_x", 3)
	_label.add_theme_constant_override("shadow_offset_y", 3)
	_label.visible = false
	add_child(_label)

func _process(delta: float) -> void:
	if not vehicle_body or not vehicle_body.is_inside_tree() or not checkpoint_system:
		return

	# Check for new lap
	if checkpoint_system.current_lap != _last_lap and checkpoint_system.current_lap > 0:
		_last_lap = checkpoint_system.current_lap
		if checkpoint_system.current_lap == checkpoint_system.total_laps - 1:
			_show("DERNIER TOUR!", Color(1.0, 0.3, 0.3))
		elif not checkpoint_system.is_finished:
			_show("TOUR %d" % (checkpoint_system.current_lap + 1), Color.WHITE)

	# Wrong way detection
	_detect_wrong_way(delta)

	# Fade timer
	if _showing:
		_timer -= delta
		if _timer <= 0.5:
			_label.modulate.a = _timer / 0.5
		if _timer <= 0.0:
			_label.visible = false
			_showing = false

func _detect_wrong_way(delta: float) -> void:
	var idx: int = checkpoint_system.next_checkpoint_index
	if idx >= _checkpoint_positions.size():
		return

	var target: Vector3 = _checkpoint_positions[idx]
	var car_pos: Vector3 = vehicle_body.global_position
	var car_fwd: Vector3 = -vehicle_body.global_transform.basis.z
	var to_target: Vector3 = (target - car_pos).normalized()

	var dot: float = car_fwd.dot(to_target)
	var speed: float = vehicle_body.get_speed_kmh()

	if dot < -0.5 and speed > 20.0:
		_wrong_way_timer += delta
		if _wrong_way_timer > 1.5:
			_show("MAUVAIS SENS!", Color.RED)
			_wrong_way_timer = 0.0
	else:
		_wrong_way_timer = 0.0

func _show(text: String, color: Color) -> void:
	_label.text = text
	_label.add_theme_color_override("font_color", color)
	_label.modulate.a = 1.0
	_label.visible = true
	_showing = true
	_timer = 2.5
