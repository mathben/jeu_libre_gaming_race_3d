extends Control

## Large centered gear number display.

var vehicle_body: VehicleBody
var _label: Label

func _ready() -> void:
	custom_minimum_size = Vector2(80, 80)
	size = Vector2(80, 80)

	_label = Label.new()
	_label.add_theme_font_size_override("font_size", 56)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_label)

func _process(_delta: float) -> void:
	if not vehicle_body or not vehicle_body.is_inside_tree():
		return

	var gear: int = vehicle_body.get_current_gear()
	var rpm: float = vehicle_body.get_engine_rpm()
	var rpm_ratio: float = rpm / 8000.0

	match gear:
		0: _label.text = "R"
		_: _label.text = str(gear)

	# Flash red near redline
	if rpm_ratio > 0.9:
		var flash: float = abs(sin(Time.get_ticks_msec() * 0.01))
		_label.add_theme_color_override("font_color", Color(1, flash * 0.3, flash * 0.3))
	elif rpm_ratio > 0.75:
		_label.add_theme_color_override("font_color", Color.YELLOW)
	else:
		_label.add_theme_color_override("font_color", Color.WHITE)
