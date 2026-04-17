extends Control

func _ready() -> void:
	# Dark background
	var bg := ColorRect.new()
	bg.color = Color(0.05, 0.05, 0.1)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	move_child(bg, 0)  # behind everything

	%QuickStartButton.pressed.connect(_on_quick_start)
	%PlayButton.pressed.connect(_on_play)
	%ChampionshipButton.pressed.connect(_on_championship)
	%TimeTrialButton.pressed.connect(_on_time_trial)
	%RecordsButton.pressed.connect(_on_records)
	%OptionsButton.pressed.connect(_on_options)
	%CreditsButton.pressed.connect(_on_credits)
	%QuitButton.pressed.connect(_on_quit)

	# Add best time display if available
	if GameState.best_overall_time > 0:
		var record := Label.new()
		record.text = "Record: %s" % _format_time(GameState.best_overall_time)
		record.add_theme_font_size_override("font_size", 18)
		record.add_theme_color_override("font_color", Color.GOLD)
		record.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		%PlayButton.get_parent().add_child(record)
		%PlayButton.get_parent().move_child(record, 2)

	# Version
	var ver := Label.new()
	ver.text = "v0.3.1-beta — AGPLv3"
	ver.add_theme_font_size_override("font_size", 12)
	ver.add_theme_color_override("font_color", Color(0.3, 0.3, 0.4))
	ver.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	ver.position = Vector2(-200, -30)
	add_child(ver)

func _on_quick_start() -> void:
	# Load fastest car and go straight to race
	GameState.game_mode = 0
	GameState.selected_car_config = load("res://src/vehicles/turismo_ev.tres")
	GameState.selected_track = "res://src/tracks/test_track.tscn"
	GameState.num_laps = 3
	get_tree().change_scene_to_file("res://scenes/race.tscn")

func _on_play() -> void:
	GameState.game_mode = 0  # race
	get_tree().change_scene_to_file("res://src/ui/car_select.tscn")

func _on_championship() -> void:
	get_tree().change_scene_to_file("res://src/ui/championship.tscn")

func _on_time_trial() -> void:
	GameState.game_mode = 1  # time trial
	get_tree().change_scene_to_file("res://src/ui/car_select.tscn")

func _on_records() -> void:
	get_tree().change_scene_to_file("res://src/ui/records_screen.tscn")

func _on_options() -> void:
	get_tree().change_scene_to_file("res://src/ui/options.tscn")

func _on_credits() -> void:
	get_tree().change_scene_to_file("res://src/ui/credits.tscn")

func _on_quit() -> void:
	get_tree().quit()

func _format_time(seconds: float) -> String:
	var mins: int = int(seconds) / 60
	var secs: float = fmod(seconds, 60.0)
	return "%d:%06.3f" % [mins, secs]
