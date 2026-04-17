extends Control

## Displays vehicle damage as a horizontal bar.

var damage_system: Node  # DamageSystem
var _bar_bg: ColorRect
var _bar_fill: ColorRect
var _label: Label

func _ready() -> void:
	custom_minimum_size = Vector2(160, 25)
	size = Vector2(160, 25)

	_label = Label.new()
	_label.text = "ÉTAT"
	_label.add_theme_font_size_override("font_size", 10)
	_label.add_theme_color_override("font_color", Color(0.6, 0.6, 0.7))
	add_child(_label)

	_bar_bg = ColorRect.new()
	_bar_bg.color = Color(0.15, 0.15, 0.2)
	_bar_bg.size = Vector2(160, 12)
	_bar_bg.position = Vector2(0, 14)
	add_child(_bar_bg)

	_bar_fill = ColorRect.new()
	_bar_fill.size = Vector2(160, 12)
	_bar_fill.position = Vector2(0, 14)
	add_child(_bar_fill)

func _process(_delta: float) -> void:
	if not damage_system:
		return

	var dmg: float = damage_system.get_damage_percent() if damage_system.has_method("get_damage_percent") else 0.0
	var health: float = 100.0 - dmg
	_bar_fill.size.x = health / 100.0 * 160.0

	if health > 70:
		_bar_fill.color = Color(0.1, 0.8, 0.2)
		_label.text = "ÉTAT: BON"
	elif health > 40:
		_bar_fill.color = Color(0.9, 0.7, 0.1)
		_label.text = "ÉTAT: ENDOMMAGÉ"
	else:
		_bar_fill.color = Color(0.9, 0.1, 0.1)
		_label.text = "ÉTAT: CRITIQUE"
