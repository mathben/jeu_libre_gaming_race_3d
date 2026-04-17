extends HBoxContainer

## Reusable garage slider: label + slider + value display.

signal value_changed(new_value: float)

var _label: Label
var _slider: HSlider
var _value_label: Label
var _format: String = "%.0f"

func setup(label_text: String, min_val: float, max_val: float, current: float, step: float, fmt: String = "%.0f") -> void:
	_format = fmt

	_label = Label.new()
	_label.text = label_text
	_label.custom_minimum_size = Vector2(180, 0)
	_label.add_theme_font_size_override("font_size", 14)
	add_child(_label)

	_slider = HSlider.new()
	_slider.min_value = min_val
	_slider.max_value = max_val
	_slider.step = step
	_slider.value = current
	_slider.custom_minimum_size = Vector2(300, 0)
	_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_slider.value_changed.connect(_on_changed)
	add_child(_slider)

	_value_label = Label.new()
	_value_label.text = fmt % current
	_value_label.custom_minimum_size = Vector2(80, 0)
	_value_label.add_theme_font_size_override("font_size", 14)
	_value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(_value_label)

func _on_changed(val: float) -> void:
	_value_label.text = _format % val
	value_changed.emit(val)

func get_value() -> float:
	return _slider.value if _slider else 0.0

func set_value(val: float) -> void:
	if _slider:
		_slider.value = val
		_value_label.text = _format % val
