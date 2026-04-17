extends Control

## Track selection screen.

const TRACKS: Array[Dictionary] = [
	{"name": "Ovale Test", "scene": "res://src/tracks/test_track.tscn", "desc": "Circuit ovale simple — 2 lignes droites, 2 virages"},
	{"name": "Circuit Serpent", "scene": "res://src/tracks/serpent_track.tscn", "desc": "S-curves et épingle — virages techniques"},
	{"name": "Circuit Colline", "scene": "res://src/tracks/colline_track.tscn", "desc": "Figure-8 avec virages larges — rapide et fluide"},
	{"name": "Circuit Côtier", "scene": "res://src/tracks/coastal_track.tscn", "desc": "Long circuit rapide avec chicane et vue mer"},
	{"name": "Dragstrip 80km", "scene": "res://src/tracks/dragstrip_track.tscn", "desc": "Ligne droite 80 km — test de vitesse max!"},
]

var _selected: int = 0
var _cards: Array[PanelContainer] = []
var _num_laps: int = 3

func _ready() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.08, 0.08, 0.12)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var vbox := VBoxContainer.new()
	vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	vbox.add_theme_constant_override("separation", 30)
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(vbox)

	var title := Label.new()
	title.text = "CHOISIR UN CIRCUIT"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 42)
	vbox.add_child(title)

	var hbox := HBoxContainer.new()
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox.add_theme_constant_override("separation", 30)
	vbox.add_child(hbox)

	for i in range(TRACKS.size()):
		var card := _create_card(i)
		hbox.add_child(card)
		_cards.append(card)

	_highlight()

	# Lap selector
	var lap_hbox := HBoxContainer.new()
	lap_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	lap_hbox.add_theme_constant_override("separation", 15)
	vbox.add_child(lap_hbox)

	var lap_label := Label.new()
	lap_label.text = "Nombre de tours:"
	lap_label.add_theme_font_size_override("font_size", 20)
	lap_hbox.add_child(lap_label)

	var lap_display := Label.new()
	lap_display.text = str(_num_laps)
	lap_display.add_theme_font_size_override("font_size", 28)
	lap_display.custom_minimum_size = Vector2(40, 0)
	lap_display.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	set_meta("lap_display", lap_display)

	var minus_btn := Button.new()
	minus_btn.text = " - "
	minus_btn.add_theme_font_size_override("font_size", 22)
	minus_btn.pressed.connect(_on_minus_lap)
	lap_hbox.add_child(minus_btn)
	lap_hbox.add_child(lap_display)

	var plus_btn := Button.new()
	plus_btn.text = " + "
	plus_btn.add_theme_font_size_override("font_size", 22)
	plus_btn.pressed.connect(_on_plus_lap)
	lap_hbox.add_child(plus_btn)

	# Difficulty selector
	var diff_hbox := HBoxContainer.new()
	diff_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	diff_hbox.add_theme_constant_override("separation", 10)
	vbox.add_child(diff_hbox)

	var diff_label := Label.new()
	diff_label.text = "Difficulté IA:"
	diff_label.add_theme_font_size_override("font_size", 20)
	diff_hbox.add_child(diff_label)

	var difficulties: Array[String] = ["Facile", "Normal", "Difficile"]
	for i in range(3):
		var dbtn := Button.new()
		dbtn.text = difficulties[i]
		dbtn.custom_minimum_size = Vector2(100, 35)
		dbtn.add_theme_font_size_override("font_size", 16)
		dbtn.pressed.connect(_on_difficulty.bind(i))
		diff_hbox.add_child(dbtn)

	# Start button
	var btn := Button.new()
	btn.text = "DÉMARRER"
	btn.custom_minimum_size = Vector2(300, 60)
	btn.add_theme_font_size_override("font_size", 28)
	btn.pressed.connect(_on_start)
	var center := CenterContainer.new()
	center.add_child(btn)
	vbox.add_child(center)

func _create_card(index: int) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(350, 200)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 20)
	margin.add_theme_constant_override("margin_right", 20)
	margin.add_theme_constant_override("margin_top", 20)
	margin.add_theme_constant_override("margin_bottom", 20)
	panel.add_child(margin)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	margin.add_child(vb)

	var name_lbl := Label.new()
	name_lbl.text = TRACKS[index]["name"]
	name_lbl.add_theme_font_size_override("font_size", 28)
	name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(name_lbl)

	var desc_lbl := Label.new()
	desc_lbl.text = TRACKS[index]["desc"]
	desc_lbl.add_theme_font_size_override("font_size", 14)
	desc_lbl.add_theme_color_override("font_color", Color(0.6, 0.6, 0.7))
	desc_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
	vb.add_child(desc_lbl)

	# Show track record if exists
	var record: float = GameState.get_track_record(TRACKS[index]["scene"])
	var rec_lbl := Label.new()
	if record > 0:
		var mins: int = int(record) / 60
		var secs: float = fmod(record, 60.0)
		rec_lbl.text = "Record: %d:%06.3f" % [mins, secs]
		rec_lbl.add_theme_color_override("font_color", Color.GOLD)
	else:
		rec_lbl.text = "Record: --:--.---"
		rec_lbl.add_theme_color_override("font_color", Color(0.4, 0.4, 0.5))
	rec_lbl.add_theme_font_size_override("font_size", 16)
	rec_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(rec_lbl)

	panel.gui_input.connect(_on_card_input.bind(index))
	panel.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	return panel

func _on_card_input(event: InputEvent, index: int) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_selected = index
		_highlight()

func _highlight() -> void:
	for i in range(_cards.size()):
		var style := StyleBoxFlat.new()
		if i == _selected:
			style.bg_color = Color(0.15, 0.25, 0.45)
			style.border_color = Color(0.3, 0.5, 1.0)
			style.set_border_width_all(3)
		else:
			style.bg_color = Color(0.12, 0.12, 0.16)
			style.border_color = Color(0.2, 0.2, 0.25)
			style.set_border_width_all(1)
		style.set_corner_radius_all(8)
		_cards[i].add_theme_stylebox_override("panel", style)

func _on_difficulty(level: int) -> void:
	GameState.ai_difficulty = level

func _on_minus_lap() -> void:
	_num_laps = max(1, _num_laps - 1)
	get_meta("lap_display").text = str(_num_laps)

func _on_plus_lap() -> void:
	_num_laps = min(20, _num_laps + 1)
	get_meta("lap_display").text = str(_num_laps)

func _on_start() -> void:
	GameState.selected_track = TRACKS[_selected]["scene"]
	GameState.num_laps = _num_laps
	get_tree().change_scene_to_file("res://scenes/race.tscn")
