extends Control

## Shows championship standings between races.

const TRACKS: Array[Dictionary] = [
	{"name": "Ovale Test", "scene": "res://src/tracks/test_track.tscn"},
	{"name": "Circuit Serpent", "scene": "res://src/tracks/serpent_track.tscn"},
	{"name": "Circuit Colline", "scene": "res://src/tracks/colline_track.tscn"},
	{"name": "Circuit Côtier", "scene": "res://src/tracks/coastal_track.tscn"},
]

func _ready() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.05, 0.05, 0.1)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	var vbox := VBoxContainer.new()
	vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	vbox.add_theme_constant_override("separation", 12)
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(vbox)

	var track_idx: int = GameState.championship_track_index
	var is_final: bool = track_idx >= TRACKS.size()

	var title := Label.new()
	title.text = "CHAMPIONNAT TERMINÉ!" if is_final else "CLASSEMENT — Course %d/%d" % [track_idx, TRACKS.size()]
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 36)
	title.add_theme_color_override("font_color", Color.GOLD)
	vbox.add_child(title)

	var sep := HSeparator.new()
	vbox.add_child(sep)

	# Sort by points
	var standings: Array = []
	for name in GameState.championship_points:
		standings.append({"name": name, "points": GameState.championship_points[name]})
	standings.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["points"] > b["points"])

	for i in range(standings.size()):
		var entry := HBoxContainer.new()
		entry.alignment = BoxContainer.ALIGNMENT_CENTER
		entry.add_theme_constant_override("separation", 30)
		vbox.add_child(entry)

		var pos := Label.new()
		pos.text = "%d." % (i + 1)
		pos.add_theme_font_size_override("font_size", 28)
		pos.custom_minimum_size = Vector2(40, 0)
		entry.add_child(pos)

		var name_lbl := Label.new()
		name_lbl.text = standings[i]["name"]
		name_lbl.add_theme_font_size_override("font_size", 24)
		name_lbl.custom_minimum_size = Vector2(200, 0)
		if standings[i]["name"] == "player":
			name_lbl.text = "JOUEUR"
			name_lbl.add_theme_color_override("font_color", Color.YELLOW)
		entry.add_child(name_lbl)

		var pts := Label.new()
		pts.text = "%d pts" % standings[i]["points"]
		pts.add_theme_font_size_override("font_size", 24)
		pts.custom_minimum_size = Vector2(100, 0)
		pts.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		entry.add_child(pts)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 20)
	vbox.add_child(spacer)

	if is_final:
		# Champion!
		if standings[0]["name"] == "player":
			var champ := Label.new()
			champ.text = "TU ES LE CHAMPION!"
			champ.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			champ.add_theme_font_size_override("font_size", 32)
			champ.add_theme_color_override("font_color", Color.GOLD)
			vbox.add_child(champ)

		var menu_btn := Button.new()
		menu_btn.text = "MENU PRINCIPAL"
		menu_btn.custom_minimum_size = Vector2(250, 50)
		menu_btn.add_theme_font_size_override("font_size", 22)
		menu_btn.pressed.connect(func(): get_tree().change_scene_to_file("res://src/ui/main_menu.tscn"))
		var center := CenterContainer.new()
		center.add_child(menu_btn)
		vbox.add_child(center)
	else:
		var next_lbl := Label.new()
		next_lbl.text = "Prochaine course: %s" % TRACKS[track_idx]["name"]
		next_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		next_lbl.add_theme_font_size_override("font_size", 18)
		next_lbl.add_theme_color_override("font_color", Color(0.5, 0.7, 1.0))
		vbox.add_child(next_lbl)

		var next_btn := Button.new()
		next_btn.text = "COURSE SUIVANTE"
		next_btn.custom_minimum_size = Vector2(250, 50)
		next_btn.add_theme_font_size_override("font_size", 22)
		next_btn.pressed.connect(_next_race)
		var center := CenterContainer.new()
		center.add_child(next_btn)
		vbox.add_child(center)

func _next_race() -> void:
	var idx: int = GameState.championship_track_index
	GameState.selected_track = TRACKS[idx]["scene"]
	get_tree().change_scene_to_file("res://scenes/race.tscn")
