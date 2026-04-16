extends Control

## Nitro charge bar display.

var vehicle_controller: Node  # VehicleController
var _bar_bg: ColorRect
var _bar_fill: ColorRect
var _label: Label

func _ready() -> void:
	custom_minimum_size = Vector2(200, 25)
	size = Vector2(200, 25)

	_bar_bg = ColorRect.new()
	_bar_bg.color = Color(0.15, 0.15, 0.2)
	_bar_bg.size = Vector2(200, 20)
	_bar_bg.position = Vector2(0, 15)
	add_child(_bar_bg)

	_bar_fill = ColorRect.new()
	_bar_fill.color = Color(0.0, 0.6, 1.0)
	_bar_fill.size = Vector2(200, 20)
	_bar_fill.position = Vector2(0, 15)
	add_child(_bar_fill)

	_label = Label.new()
	_label.text = "NITRO [N/SPACE]"
	_label.add_theme_font_size_override("font_size", 11)
	_label.add_theme_color_override("font_color", Color(0.5, 0.7, 1.0))
	add_child(_label)

func _process(_delta: float) -> void:
	if not vehicle_controller:
		return

	var charge: float = vehicle_controller._nitro_charge if "_nitro_charge" in vehicle_controller else 100.0
	var active: bool = vehicle_controller._nitro_active if "_nitro_active" in vehicle_controller else false

	_bar_fill.size.x = charge / 100.0 * 200.0

	if active:
		_bar_fill.color = Color(1.0, 0.5, 0.0)  # orange when active
		_label.text = "NITRO ACTIVE!"
		_label.add_theme_color_override("font_color", Color.ORANGE)
	elif charge < 10.0:
		_bar_fill.color = Color(0.5, 0.1, 0.1)  # red when empty
		_label.text = "NITRO [RECHARGE]"
		_label.add_theme_color_override("font_color", Color(0.5, 0.3, 0.3))
	else:
		_bar_fill.color = Color(0.0, 0.6, 1.0)  # blue normal
		_label.text = "NITRO [N/SPACE]"
		_label.add_theme_color_override("font_color", Color(0.5, 0.7, 1.0))
