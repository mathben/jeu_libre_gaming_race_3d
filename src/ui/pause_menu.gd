class_name PauseMenu
extends CanvasLayer

## Pause menu overlay. Freezes game tree.

var _root: Control
var _active: bool = false

func _ready() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.visible = false
	add_child(_root)

	var bg := ColorRect.new()
	bg.color = Color(0, 0, 0, 0.6)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(bg)

	var vbox := VBoxContainer.new()
	vbox.set_anchors_preset(Control.PRESET_CENTER)
	vbox.grow_horizontal = Control.GROW_DIRECTION_BOTH
	vbox.grow_vertical = Control.GROW_DIRECTION_BOTH
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 15)
	_root.add_child(vbox)

	var title := Label.new()
	title.text = "PAUSE"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 52)
	vbox.add_child(title)

	var resume_btn := Button.new()
	resume_btn.text = "REPRENDRE"
	resume_btn.custom_minimum_size = Vector2(250, 50)
	resume_btn.add_theme_font_size_override("font_size", 22)
	resume_btn.pressed.connect(_resume)
	vbox.add_child(resume_btn)

	var garage_btn := Button.new()
	garage_btn.text = "GARAGE"
	garage_btn.custom_minimum_size = Vector2(250, 50)
	garage_btn.add_theme_font_size_override("font_size", 22)
	garage_btn.pressed.connect(_open_garage)
	vbox.add_child(garage_btn)

	var restart_btn := Button.new()
	restart_btn.text = "RECOMMENCER"
	restart_btn.custom_minimum_size = Vector2(250, 50)
	restart_btn.add_theme_font_size_override("font_size", 22)
	restart_btn.pressed.connect(_restart)
	vbox.add_child(restart_btn)

	var menu_btn := Button.new()
	menu_btn.text = "MENU PRINCIPAL"
	menu_btn.custom_minimum_size = Vector2(250, 50)
	menu_btn.add_theme_font_size_override("font_size", 22)
	menu_btn.pressed.connect(_to_menu)
	vbox.add_child(menu_btn)

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_P:
		toggle()
	elif event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		if _active:
			_resume()
		else:
			toggle()

func toggle() -> void:
	_active = not _active
	_root.visible = _active
	get_tree().paused = _active

func _resume() -> void:
	_active = false
	_root.visible = false
	get_tree().paused = false

func _restart() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()

func _open_garage() -> void:
	get_tree().paused = false
	_active = false
	_root.visible = false
	# Open garage as overlay
	var GarageScript: GDScript = load("res://src/ui/garage.gd")
	var garage_layer := CanvasLayer.new()
	garage_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().current_scene.add_child(garage_layer)
	var garage := Control.new()
	garage.set_anchors_preset(Control.PRESET_FULL_RECT)
	garage.set_script(GarageScript)
	garage_layer.add_child(garage)
	if GameState.selected_car_config:
		garage.setup(GameState.selected_car_config, "pause")

func _to_menu() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file("res://src/ui/main_menu.tscn")
