class_name Countdown
extends CanvasLayer

## 3-2-1-GO countdown at race start. Blocks vehicle input until GO.

signal countdown_finished

var _label: Label
var _timer: float = 0.0
var _phase: int = 0  # 0=waiting, 1=3, 2=2, 3=1, 4=GO, 5=done
var _active: bool = false

func _ready() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	_label = Label.new()
	_label.set_anchors_preset(Control.PRESET_CENTER)
	_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_label.grow_vertical = Control.GROW_DIRECTION_BOTH
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.add_theme_font_size_override("font_size", 120)
	_label.add_theme_color_override("font_color", Color.WHITE)
	_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.7))
	_label.add_theme_constant_override("shadow_offset_x", 3)
	_label.add_theme_constant_override("shadow_offset_y", 3)
	root.add_child(_label)

func start() -> void:
	_phase = 1
	_timer = 0.0
	_active = true
	_label.text = "3"
	_label.visible = true

func _process(delta: float) -> void:
	if not _active:
		return

	_timer += delta

	if _phase == 1 and _timer >= 1.0:
		_phase = 2
		_timer = 0.0
		_label.text = "2"
		_label.add_theme_color_override("font_color", Color.YELLOW)
	elif _phase == 2 and _timer >= 1.0:
		_phase = 3
		_timer = 0.0
		_label.text = "1"
		_label.add_theme_color_override("font_color", Color.ORANGE)
	elif _phase == 3 and _timer >= 1.0:
		_phase = 4
		_timer = 0.0
		_label.text = "GO!"
		_label.add_theme_color_override("font_color", Color.GREEN)
		countdown_finished.emit()
	elif _phase == 4 and _timer >= 1.5:
		_phase = 5
		_active = false
		_label.visible = false
