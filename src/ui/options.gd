extends Control

## Options screen — graphics, audio, controls.

const RESOLUTIONS: Array[Vector2i] = [
	Vector2i(1280, 720),
	Vector2i(1600, 900),
	Vector2i(1920, 1080),
	Vector2i(2560, 1440),
]

var _master_vol_slider: HSlider
var _engine_vol_slider: HSlider
var _fullscreen_check: CheckBox
var _resolution_option: OptionButton

func _ready() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.05, 0.05, 0.1)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	var vbox := VBoxContainer.new()
	vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	vbox.add_theme_constant_override("separation", 15)
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 500)
	margin.add_theme_constant_override("margin_right", 500)
	margin.add_theme_constant_override("margin_top", 100)
	margin.add_theme_constant_override("margin_bottom", 100)
	add_child(margin)
	margin.add_child(vbox)

	var title := Label.new()
	title.text = "OPTIONS"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 42)
	vbox.add_child(title)

	var sep := HSeparator.new()
	vbox.add_child(sep)

	# Graphics section
	_add_section_title(vbox, "GRAPHISMES")

	# Fullscreen
	var fs_hbox := HBoxContainer.new()
	fs_hbox.add_theme_constant_override("separation", 15)
	vbox.add_child(fs_hbox)
	var fs_lbl := Label.new()
	fs_lbl.text = "Plein écran"
	fs_lbl.add_theme_font_size_override("font_size", 18)
	fs_lbl.custom_minimum_size = Vector2(200, 0)
	fs_hbox.add_child(fs_lbl)
	_fullscreen_check = CheckBox.new()
	_fullscreen_check.button_pressed = DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	_fullscreen_check.toggled.connect(_on_fullscreen)
	fs_hbox.add_child(_fullscreen_check)

	# Resolution
	var res_hbox := HBoxContainer.new()
	res_hbox.add_theme_constant_override("separation", 15)
	vbox.add_child(res_hbox)
	var res_lbl := Label.new()
	res_lbl.text = "Résolution"
	res_lbl.add_theme_font_size_override("font_size", 18)
	res_lbl.custom_minimum_size = Vector2(200, 0)
	res_hbox.add_child(res_lbl)
	_resolution_option = OptionButton.new()
	_resolution_option.custom_minimum_size = Vector2(200, 0)
	var current_size: Vector2i = DisplayServer.window_get_size()
	for i in range(RESOLUTIONS.size()):
		var r: Vector2i = RESOLUTIONS[i]
		_resolution_option.add_item("%dx%d" % [r.x, r.y], i)
		if r == current_size:
			_resolution_option.selected = i
	_resolution_option.item_selected.connect(_on_resolution)
	res_hbox.add_child(_resolution_option)

	var sep2 := HSeparator.new()
	vbox.add_child(sep2)

	# Audio section
	_add_section_title(vbox, "AUDIO")

	# Master volume
	var mvol_hbox := HBoxContainer.new()
	mvol_hbox.add_theme_constant_override("separation", 15)
	vbox.add_child(mvol_hbox)
	var mvol_lbl := Label.new()
	mvol_lbl.text = "Volume principal"
	mvol_lbl.add_theme_font_size_override("font_size", 18)
	mvol_lbl.custom_minimum_size = Vector2(200, 0)
	mvol_hbox.add_child(mvol_lbl)
	_master_vol_slider = HSlider.new()
	_master_vol_slider.min_value = 0.0
	_master_vol_slider.max_value = 1.0
	_master_vol_slider.step = 0.05
	_master_vol_slider.value = db_to_linear(AudioServer.get_bus_volume_db(0))
	_master_vol_slider.custom_minimum_size = Vector2(250, 0)
	_master_vol_slider.value_changed.connect(_on_master_volume)
	mvol_hbox.add_child(_master_vol_slider)

	var sep3 := HSeparator.new()
	vbox.add_child(sep3)

	# Interface section
	_add_section_title(vbox, "INTERFACE")

	# Font size
	var font_hbox := HBoxContainer.new()
	font_hbox.add_theme_constant_override("separation", 15)
	vbox.add_child(font_hbox)
	var font_lbl := Label.new()
	font_lbl.text = "Taille texte"
	font_lbl.add_theme_font_size_override("font_size", 18)
	font_lbl.custom_minimum_size = Vector2(200, 0)
	font_hbox.add_child(font_lbl)
	var font_sizes: Array[String] = ["Très petit", "Petit", "Normal", "Grand", "Très grand"]
	var _font_option := OptionButton.new()
	_font_option.custom_minimum_size = Vector2(200, 0)
	for i in range(font_sizes.size()):
		_font_option.add_item(font_sizes[i], i)
	_font_option.selected = GameState.font_size_index
	_font_option.item_selected.connect(_on_font_size)
	font_hbox.add_child(_font_option)

	# Theme
	var theme_hbox := HBoxContainer.new()
	theme_hbox.add_theme_constant_override("separation", 15)
	vbox.add_child(theme_hbox)
	var theme_lbl := Label.new()
	theme_lbl.text = "Thème couleur"
	theme_lbl.add_theme_font_size_override("font_size", 18)
	theme_lbl.custom_minimum_size = Vector2(200, 0)
	theme_hbox.add_child(theme_lbl)

	var themes: Array[String] = ["Sombre", "Nuit bleue", "Clair", "Sépia"]
	var _theme_option := OptionButton.new()
	_theme_option.custom_minimum_size = Vector2(200, 0)
	for i in range(themes.size()):
		_theme_option.add_item(themes[i], i)
	_theme_option.selected = GameState.theme_index
	_theme_option.item_selected.connect(_on_theme)
	theme_hbox.add_child(_theme_option)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 30)
	vbox.add_child(spacer)

	# Back button
	var back_btn := Button.new()
	back_btn.text = "RETOUR"
	back_btn.custom_minimum_size = Vector2(250, 50)
	back_btn.add_theme_font_size_override("font_size", 22)
	back_btn.pressed.connect(func(): get_tree().change_scene_to_file("res://src/ui/main_menu.tscn"))
	var center := CenterContainer.new()
	center.add_child(back_btn)
	vbox.add_child(center)

func _add_section_title(parent: VBoxContainer, text: String) -> void:
	var lbl := Label.new()
	lbl.text = text
	lbl.add_theme_font_size_override("font_size", 22)
	lbl.add_theme_color_override("font_color", Color(0.5, 0.7, 1.0))
	parent.add_child(lbl)

func _on_fullscreen(enabled: bool) -> void:
	if enabled:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	GameState.fullscreen = enabled
	GameState.save_options()

func _on_resolution(idx: int) -> void:
	if idx >= 0 and idx < RESOLUTIONS.size():
		var r: Vector2i = RESOLUTIONS[idx]
		DisplayServer.window_set_size(r)
		# Center window
		var screen: Vector2i = DisplayServer.screen_get_size()
		DisplayServer.window_set_position((screen - r) / 2)

func _on_master_volume(val: float) -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(val))
	GameState.master_volume = val
	GameState.save_options()

func _on_font_size(idx: int) -> void:
	GameState.font_size_index = idx
	GameState.apply_font_size()
	GameState.save_options()

func _on_theme(idx: int) -> void:
	GameState.theme_index = idx
	GameState.apply_theme()
	GameState.save_options()
