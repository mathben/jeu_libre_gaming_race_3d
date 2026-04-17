class_name RaceResults
extends CanvasLayer

## Shows race results after finishing all laps.

var _root: Control

var _top_speed: float = 0.0
var _damage: float = 0.0
var _final_position: int = 0
var _total_racers: int = 0

func set_extra_stats(top_speed: float, damage: float) -> void:
	_top_speed = top_speed
	_damage = damage

func set_position(pos: int, total: int) -> void:
	_final_position = pos
	_total_racers = total

func show_results(lap_times: Array, best_time: float, total_time: float) -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root)

	var bg := ColorRect.new()
	bg.color = Color(0, 0, 0, 0.75)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(bg)

	var vbox := VBoxContainer.new()
	vbox.set_anchors_preset(Control.PRESET_CENTER)
	vbox.grow_horizontal = Control.GROW_DIRECTION_BOTH
	vbox.grow_vertical = Control.GROW_DIRECTION_BOTH
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 12)
	_root.add_child(vbox)

	var title := Label.new()
	if _final_position == 1:
		title.text = "VICTOIRE!"
		title.add_theme_color_override("font_color", Color.GOLD)
	elif _final_position > 0:
		title.text = "%de PLACE" % _final_position
		title.add_theme_color_override("font_color", Color.WHITE)
	else:
		title.text = "COURSE TERMINÉE"
		title.add_theme_color_override("font_color", Color.GOLD)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 48)
	vbox.add_child(title)

	if _final_position > 0:
		var pos_lbl := Label.new()
		pos_lbl.text = "Position: %d/%d" % [_final_position, _total_racers]
		pos_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		pos_lbl.add_theme_font_size_override("font_size", 22)
		vbox.add_child(pos_lbl)

	var sep := HSeparator.new()
	vbox.add_child(sep)

	# Lap times
	for i in range(lap_times.size()):
		var lbl := Label.new()
		var time_str: String = _format_time(lap_times[i])
		var prefix: String = "  "
		if lap_times[i] == best_time:
			prefix = "★ "
			lbl.add_theme_color_override("font_color", Color.GREEN)
		lbl.text = "%sTour %d: %s" % [prefix, i + 1, time_str]
		lbl.add_theme_font_size_override("font_size", 24)
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vbox.add_child(lbl)

	var sep2 := HSeparator.new()
	vbox.add_child(sep2)

	var total_lbl := Label.new()
	total_lbl.text = "Total: %s" % _format_time(total_time)
	total_lbl.add_theme_font_size_override("font_size", 28)
	total_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(total_lbl)

	var best_lbl := Label.new()
	best_lbl.text = "Meilleur tour: %s" % _format_time(best_time)
	best_lbl.add_theme_font_size_override("font_size", 22)
	best_lbl.add_theme_color_override("font_color", Color.GREEN)
	best_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(best_lbl)

	# Extra stats
	if _top_speed > 0:
		var speed_lbl := Label.new()
		speed_lbl.text = "Vitesse max: %d km/h" % int(_top_speed)
		speed_lbl.add_theme_font_size_override("font_size", 18)
		speed_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		speed_lbl.add_theme_color_override("font_color", Color(0.6, 0.7, 0.9))
		vbox.add_child(speed_lbl)

	if _damage > 0:
		var dmg_lbl := Label.new()
		dmg_lbl.text = "Dégâts: %.0f%%" % _damage
		dmg_lbl.add_theme_font_size_override("font_size", 18)
		dmg_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		if _damage > 50:
			dmg_lbl.add_theme_color_override("font_color", Color.RED)
		else:
			dmg_lbl.add_theme_color_override("font_color", Color.YELLOW)
		vbox.add_child(dmg_lbl)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 20)
	vbox.add_child(spacer)

	var hbox := HBoxContainer.new()
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox.add_theme_constant_override("separation", 20)
	vbox.add_child(hbox)

	var restart_btn := Button.new()
	restart_btn.text = "RECOMMENCER"
	restart_btn.custom_minimum_size = Vector2(220, 50)
	restart_btn.add_theme_font_size_override("font_size", 20)
	restart_btn.pressed.connect(func(): get_tree().reload_current_scene())
	hbox.add_child(restart_btn)

	var menu_btn := Button.new()
	menu_btn.text = "MENU"
	menu_btn.custom_minimum_size = Vector2(220, 50)
	menu_btn.add_theme_font_size_override("font_size", 20)
	menu_btn.pressed.connect(func(): get_tree().change_scene_to_file("res://src/ui/main_menu.tscn"))
	hbox.add_child(menu_btn)

func _format_time(seconds: float) -> String:
	var mins: int = int(seconds) / 60
	var secs: float = fmod(seconds, 60.0)
	return "%d:%06.3f" % [mins, secs]
