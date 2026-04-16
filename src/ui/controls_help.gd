extends Control

## Shows gamepad/keyboard control mapping overlay. Toggle with F1 or H.

var _root: Control
var _visible_state: bool = false

func _ready() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.visible = false
	add_child(_root)

	var bg := ColorRect.new()
	bg.color = Color(0, 0, 0, 0.85)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(bg)

	var vbox := VBoxContainer.new()
	vbox.set_anchors_preset(Control.PRESET_CENTER)
	vbox.grow_horizontal = Control.GROW_DIRECTION_BOTH
	vbox.grow_vertical = Control.GROW_DIRECTION_BOTH
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 8)
	_root.add_child(vbox)

	var title := Label.new()
	title.text = "CONTROLES"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 36)
	title.add_theme_color_override("font_color", Color.GOLD)
	vbox.add_child(title)

	var controls: Array[Array] = [
		["W / RT", "Accélérer"],
		["S / LT", "Freiner / Marche arrière"],
		["A-D / Stick L", "Direction"],
		["E-Q / RB-LB", "Monter/Descendre rapport"],
		["N / Space / A", "Nitro boost"],
		["C / Y", "Changer caméra"],
		["U / I", "Orbiter / Reset caméra"],
		["X", "Remettre voiture sur piste"],
		["T / F3", "Telemetry"],
		["R", "Reset chrono"],
		["5 / F5", "Pluie on/off"],
		["P / ESC", "Pause"],
		["H / F1", "Ce menu"],
	]

	for c in controls:
		var hbox := HBoxContainer.new()
		hbox.add_theme_constant_override("separation", 30)
		vbox.add_child(hbox)

		var key := Label.new()
		key.text = c[0]
		key.add_theme_font_size_override("font_size", 18)
		key.add_theme_color_override("font_color", Color(0.5, 0.8, 1.0))
		key.custom_minimum_size = Vector2(200, 0)
		key.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		hbox.add_child(key)

		var desc := Label.new()
		desc.text = c[1]
		desc.add_theme_font_size_override("font_size", 18)
		hbox.add_child(desc)

	var hint := Label.new()
	hint.text = "\nAppuie H ou F1 pour fermer"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 14)
	hint.add_theme_color_override("font_color", Color(0.4, 0.4, 0.5))
	vbox.add_child(hint)

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and (event.keycode == KEY_H or event.keycode == KEY_F1):
		_visible_state = not _visible_state
		_root.visible = _visible_state
