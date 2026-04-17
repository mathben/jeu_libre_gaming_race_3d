extends Control

## Displays all saved track records.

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
	title.text = "RECORDS"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 48)
	title.add_theme_color_override("font_color", Color.GOLD)
	vbox.add_child(title)

	var sep := HSeparator.new()
	vbox.add_child(sep)

	# Track names
	var track_names: Dictionary = {
		"res://src/tracks/test_track.tscn": "Ovale Test",
		"res://src/tracks/serpent_track.tscn": "Circuit Serpent",
		"res://src/tracks/colline_track.tscn": "Circuit Colline",
		"res://src/tracks/coastal_track.tscn": "Circuit Côtier",
		"res://src/tracks/dragstrip_track.tscn": "Dragstrip 80km",
	}

	var has_records: bool = false
	for track_path in track_names:
		var record: float = GameState.get_track_record(track_path)
		var entry := HBoxContainer.new()
		entry.alignment = BoxContainer.ALIGNMENT_CENTER
		entry.add_theme_constant_override("separation", 40)
		vbox.add_child(entry)

		var name_lbl := Label.new()
		name_lbl.text = track_names[track_path]
		name_lbl.add_theme_font_size_override("font_size", 24)
		name_lbl.custom_minimum_size = Vector2(250, 0)
		entry.add_child(name_lbl)

		var time_lbl := Label.new()
		if record > 0:
			var mins: int = int(record) / 60
			var secs: float = fmod(record, 60.0)
			time_lbl.text = "%d:%06.3f" % [mins, secs]
			time_lbl.add_theme_color_override("font_color", Color.GREEN)
			has_records = true
		else:
			time_lbl.text = "--:--.---"
			time_lbl.add_theme_color_override("font_color", Color(0.4, 0.4, 0.5))
		time_lbl.add_theme_font_size_override("font_size", 24)
		entry.add_child(time_lbl)

	if not has_records:
		var no_rec := Label.new()
		no_rec.text = "Aucun record — fais une course!"
		no_rec.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		no_rec.add_theme_font_size_override("font_size", 18)
		no_rec.add_theme_color_override("font_color", Color(0.4, 0.4, 0.5))
		vbox.add_child(no_rec)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 20)
	vbox.add_child(spacer)

	var back_btn := Button.new()
	back_btn.text = "RETOUR"
	back_btn.custom_minimum_size = Vector2(250, 50)
	back_btn.add_theme_font_size_override("font_size", 22)
	back_btn.pressed.connect(func(): get_tree().change_scene_to_file("res://src/ui/main_menu.tscn"))
	var center := CenterContainer.new()
	center.add_child(back_btn)
	vbox.add_child(center)
