extends Control

## Championship mode — race all tracks in sequence, accumulate points.

const TRACKS: Array[Dictionary] = [
	{"name": "Ovale Test", "scene": "res://src/tracks/test_track.tscn"},
	{"name": "Circuit Serpent", "scene": "res://src/tracks/serpent_track.tscn"},
	{"name": "Circuit Colline", "scene": "res://src/tracks/colline_track.tscn"},
	{"name": "Circuit Côtier", "scene": "res://src/tracks/coastal_track.tscn"},
]

# Points: 1st=25, 2nd=18, 3rd=15, 4th=12
const POINTS: Array[int] = [25, 18, 15, 12, 10, 8, 6, 4]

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
	add_child(vbox)

	var title := Label.new()
	title.text = "CHAMPIONNAT"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 42)
	title.add_theme_color_override("font_color", Color.GOLD)
	vbox.add_child(title)

	var desc := Label.new()
	desc.text = "4 courses — Accumule des points à chaque course!\n1er: 25pts  2e: 18pts  3e: 15pts  4e: 12pts"
	desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc.add_theme_font_size_override("font_size", 16)
	desc.add_theme_color_override("font_color", Color(0.6, 0.6, 0.7))
	vbox.add_child(desc)

	var sep := HSeparator.new()
	vbox.add_child(sep)

	# Track list
	for i in range(TRACKS.size()):
		var lbl := Label.new()
		lbl.text = "Course %d: %s" % [i + 1, TRACKS[i]["name"]]
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.add_theme_font_size_override("font_size", 20)
		vbox.add_child(lbl)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 15)
	vbox.add_child(spacer)

	var hbox := HBoxContainer.new()
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox.add_theme_constant_override("separation", 20)
	vbox.add_child(hbox)

	var start_btn := Button.new()
	start_btn.text = "COMMENCER"
	start_btn.custom_minimum_size = Vector2(250, 55)
	start_btn.add_theme_font_size_override("font_size", 24)
	start_btn.pressed.connect(_on_start)
	hbox.add_child(start_btn)

	var back_btn := Button.new()
	back_btn.text = "RETOUR"
	back_btn.custom_minimum_size = Vector2(200, 55)
	back_btn.add_theme_font_size_override("font_size", 22)
	back_btn.pressed.connect(func(): get_tree().change_scene_to_file("res://src/ui/main_menu.tscn"))
	hbox.add_child(back_btn)

func _on_start() -> void:
	GameState.game_mode = 2  # championship
	GameState.championship_track_index = 0
	GameState.championship_points = {"player": 0, "AI Strada": 0, "AI Veloce": 0, "AI Furio": 0}
	GameState.selected_track = TRACKS[0]["scene"]
	GameState.num_laps = 3
	get_tree().change_scene_to_file("res://src/ui/car_select.tscn")
