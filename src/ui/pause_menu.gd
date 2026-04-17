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

	var controls_btn := Button.new()
	controls_btn.text = "CONTRÔLES"
	controls_btn.custom_minimum_size = Vector2(250, 50)
	controls_btn.add_theme_font_size_override("font_size", 22)
	controls_btn.pressed.connect(_show_controls)
	vbox.add_child(controls_btn)

	var rec_btn := Button.new()
	rec_btn.text = "● ENREGISTRER VIDÉO"
	rec_btn.custom_minimum_size = Vector2(250, 50)
	rec_btn.add_theme_font_size_override("font_size", 22)
	rec_btn.add_theme_color_override("font_color", Color.RED)
	rec_btn.pressed.connect(_toggle_recording)
	vbox.add_child(rec_btn)
	set_meta("rec_btn", rec_btn)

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

func _toggle_recording() -> void:
	# Find video recorder in scene
	var scene := get_tree().current_scene
	for child in scene.get_children():
		if child.has_method("_start_recording"):
			if child._recording:
				child._stop_recording()
				get_meta("rec_btn").text = "● ENREGISTRER VIDÉO"
				get_meta("rec_btn").add_theme_color_override("font_color", Color.RED)
			else:
				child._start_recording()
				get_meta("rec_btn").text = "■ ARRÊTER ENREGISTREMENT"
				get_meta("rec_btn").add_theme_color_override("font_color", Color.GREEN)
			_resume()
			return
	# Recorder not found — try CanvasLayer children
	for child in scene.get_children():
		if child is CanvasLayer and child.has_method("_start_recording"):
			if child._recording:
				child._stop_recording()
			else:
				child._start_recording()
			_resume()
			return

func _show_controls() -> void:
	# Hide pause menu, show controls overlay
	_root.visible = false

	var overlay := Control.new()
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.process_mode = Node.PROCESS_MODE_ALWAYS
	_root.add_child(overlay)

	var bg := ColorRect.new()
	bg.color = Color(0, 0, 0, 0.9)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(bg)

	var scroll := ScrollContainer.new()
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 300)
	margin.add_theme_constant_override("margin_right", 300)
	margin.add_theme_constant_override("margin_top", 40)
	margin.add_theme_constant_override("margin_bottom", 40)
	overlay.add_child(margin)
	margin.add_child(scroll)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	scroll.add_child(vb)

	var title := Label.new()
	title.text = "CONTRÔLES"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 36)
	title.add_theme_color_override("font_color", Color.GOLD)
	vb.add_child(title)

	var controls: Array[Array] = [
		["", "--- CONDUITE ---"],
		["W / RT", "Accélérer (gaz)"],
		["S / LT", "Freiner / Marche arrière"],
		["A / Stick L ←", "Tourner à droite"],
		["D / Stick L →", "Tourner à gauche"],
		["E / RB", "Monter un rapport"],
		["Q / LB", "Descendre un rapport"],
		["N / Space / A", "Nitro boost"],
		["X", "Remettre voiture sur piste"],
		["", "--- CAMÉRA ---"],
		["C / Y", "Changer de caméra (chase/hood)"],
		["U", "Orbiter caméra vers la gauche"],
		["I", "Remettre caméra derrière"],
		["", "--- INTERFACE ---"],
		["T / F3", "Afficher/masquer télémétrie"],
		["R", "Reset chrono et graphique"],
		["H / F1", "Aide contrôles (overlay)"],
		["", "--- FONCTIONS ---"],
		["5 / F5", "Activer/désactiver la pluie"],
		["8 / F8", "Démarrer/arrêter enregistrement vidéo"],
		["P / ESC", "Menu pause"],
		["", "--- MANETTE ---"],
		["RT", "Gaz"],
		["LT", "Frein"],
		["Stick gauche", "Direction"],
		["RB / LB", "Shift up / down"],
		["A (manette)", "Nitro"],
		["Y (manette)", "Caméra"],
	]

	for c in controls:
		if c[0] == "":
			# Section header
			var header := Label.new()
			header.text = c[1]
			header.add_theme_font_size_override("font_size", 20)
			header.add_theme_color_override("font_color", Color(0.5, 0.8, 1.0))
			header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			vb.add_child(header)
		else:
			var hbox := HBoxContainer.new()
			hbox.add_theme_constant_override("separation", 20)
			vb.add_child(hbox)

			var key := Label.new()
			key.text = c[0]
			key.add_theme_font_size_override("font_size", 16)
			key.add_theme_color_override("font_color", Color(0.4, 0.7, 1.0))
			key.custom_minimum_size = Vector2(220, 0)
			key.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			hbox.add_child(key)

			var desc := Label.new()
			desc.text = c[1]
			desc.add_theme_font_size_override("font_size", 16)
			hbox.add_child(desc)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 20)
	vb.add_child(spacer)

	var back_btn := Button.new()
	back_btn.text = "RETOUR"
	back_btn.custom_minimum_size = Vector2(200, 45)
	back_btn.add_theme_font_size_override("font_size", 20)
	back_btn.pressed.connect(func():
		overlay.queue_free()
		_root.visible = true
	)
	var center := CenterContainer.new()
	center.add_child(back_btn)
	vb.add_child(center)

func _to_menu() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file("res://src/ui/main_menu.tscn")
