extends Control

## Garage setup screen — modify all vehicle parameters with sliders.

const GarageSliderScript = preload("res://src/ui/garage_slider.gd")
const GarageStatsScript = preload("res://src/ui/garage_stats.gd")

var _config: Resource  # VehicleConfig
var _original_values: Dictionary = {}
var _stats: VBoxContainer
var _tab_container: VBoxContainer
var _current_tab: String = "Suspension"
var _tabs: Dictionary = {}  # tab_name -> VBoxContainer of sliders
var _return_scene: String = ""

func _ready() -> void:
	# Auto-setup if launched as scene (from car_select)
	if GameState.selected_car_config and _config == null:
		setup(GameState.selected_car_config, "res://src/ui/track_select.tscn")

func setup(config: Resource, return_to: String) -> void:
	_config = config
	_return_scene = return_to
	_save_original()
	_load_saved_setup()
	_build_ui()

func _load_saved_setup() -> void:
	var car_name: String = _config.display_name if "display_name" in _config else ""
	if car_name.is_empty():
		return
	var setup: Dictionary = GameState.get_car_setup(car_name)
	for prop in setup:
		if prop in _config:
			_config.set(prop, setup[prop])

func _save_original() -> void:
	for prop in ["suspension_stiffness", "suspension_damping", "suspension_rest_length",
		"arb_front", "arb_rear", "tire_D", "downforce_coefficient", "frontal_area",
		"final_drive_ratio", "max_brake_torque", "brake_bias",
		"diff_slip_max", "diff_lock_tq", "mass", "cg_height", "front_weight_ratio"]:
		if prop in _config:
			_original_values[prop] = _config.get(prop)
	# Save gear ratios
	if "gear_ratios" in _config:
		_original_values["gear_ratios"] = _config.gear_ratios.duplicate()

func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.06, 0.06, 0.1)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	var main_vbox := VBoxContainer.new()
	main_vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	main_vbox.add_theme_constant_override("separation", 10)
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 40)
	margin.add_theme_constant_override("margin_right", 40)
	margin.add_theme_constant_override("margin_top", 20)
	margin.add_theme_constant_override("margin_bottom", 20)
	add_child(margin)
	margin.add_child(main_vbox)

	# Title
	var title := Label.new()
	title.text = "GARAGE — %s" % (_config.display_name if "display_name" in _config else "Voiture")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 32)
	main_vbox.add_child(title)

	# Stats bars
	_stats = VBoxContainer.new()
	_stats.set_script(GarageStatsScript)
	main_vbox.add_child(_stats)
	_stats.setup(_config)

	var sep := HSeparator.new()
	main_vbox.add_child(sep)

	# Tab buttons
	var tab_hbox := HBoxContainer.new()
	tab_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	tab_hbox.add_theme_constant_override("separation", 5)
	main_vbox.add_child(tab_hbox)

	for tab_name in ["Suspension", "Pneus", "Aéro", "Transmission", "Freins", "Diff", "Châssis"]:
		var btn := Button.new()
		btn.text = tab_name
		btn.custom_minimum_size = Vector2(110, 35)
		btn.add_theme_font_size_override("font_size", 13)
		btn.pressed.connect(_switch_tab.bind(tab_name))
		tab_hbox.add_child(btn)

	# Tab content area
	_tab_container = VBoxContainer.new()
	_tab_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	main_vbox.add_child(_tab_container)

	# Build all tabs
	_build_suspension_tab()
	_build_pneus_tab()
	_build_aero_tab()
	_build_transmission_tab()
	_build_freins_tab()
	_build_diff_tab()
	_build_chassis_tab()

	_switch_tab("Suspension")

	# Bottom buttons
	var btn_hbox := HBoxContainer.new()
	btn_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_hbox.add_theme_constant_override("separation", 20)
	main_vbox.add_child(btn_hbox)

	var reset_btn := Button.new()
	reset_btn.text = "RESET DÉFAUT"
	reset_btn.custom_minimum_size = Vector2(200, 45)
	reset_btn.add_theme_font_size_override("font_size", 18)
	reset_btn.pressed.connect(_reset_defaults)
	btn_hbox.add_child(reset_btn)

	var apply_btn := Button.new()
	apply_btn.text = "APPLIQUER"
	apply_btn.custom_minimum_size = Vector2(200, 45)
	apply_btn.add_theme_font_size_override("font_size", 18)
	apply_btn.pressed.connect(_apply_and_return)
	btn_hbox.add_child(apply_btn)

func _switch_tab(tab_name: String) -> void:
	_current_tab = tab_name
	for name in _tabs:
		_tabs[name].visible = (name == tab_name)

func _add_slider(tab: VBoxContainer, label: String, prop: String, min_v: float, max_v: float, step: float, fmt: String = "%.0f") -> void:
	var slider := HBoxContainer.new()
	slider.set_script(GarageSliderScript)
	tab.add_child(slider)
	var current: float = _config.get(prop) if prop in _config else min_v
	slider.setup(label, min_v, max_v, current, step, fmt)
	slider.value_changed.connect(_on_value_changed.bind(prop))

func _on_value_changed(new_val: float, prop: String) -> void:
	if prop in _config:
		_config.set(prop, new_val)
	_stats.update_bars()

func _build_suspension_tab() -> void:
	var tab := VBoxContainer.new()
	tab.add_theme_constant_override("separation", 5)
	_tab_container.add_child(tab)
	_tabs["Suspension"] = tab
	_add_slider(tab, "Raideur (N/m)", "suspension_stiffness", 20000, 120000, 1000)
	_add_slider(tab, "Amortissement (N/m/s)", "suspension_damping", 2000, 12000, 500)
	_add_slider(tab, "Hauteur caisse (m)", "suspension_rest_length", 0.20, 0.50, 0.01, "%.2f")
	_add_slider(tab, "ARB Avant (N/m)", "arb_front", 1000, 15000, 500)
	_add_slider(tab, "ARB Arrière (N/m)", "arb_rear", 1000, 15000, 500)

func _build_pneus_tab() -> void:
	var tab := VBoxContainer.new()
	tab.add_theme_constant_override("separation", 5)
	_tab_container.add_child(tab)
	_tabs["Pneus"] = tab
	_add_slider(tab, "Grip (μ)", "tire_D", 0.8, 5.0, 0.1, "%.1f")
	_add_slider(tab, "Stiffness (B)", "tire_B", 6.0, 18.0, 0.5, "%.1f")

func _build_aero_tab() -> void:
	var tab := VBoxContainer.new()
	tab.add_theme_constant_override("separation", 5)
	_tab_container.add_child(tab)
	_tabs["Aéro"] = tab
	_add_slider(tab, "Appui (Downforce)", "downforce_coefficient", 0.0, 2.0, 0.05, "%.2f")
	_add_slider(tab, "Surface frontale (m²)", "frontal_area", 1.5, 2.5, 0.05, "%.2f")
	_add_slider(tab, "Traînée (Cd)", "drag_coefficient", 0.20, 0.50, 0.01, "%.2f")

func _build_transmission_tab() -> void:
	var tab := VBoxContainer.new()
	tab.add_theme_constant_override("separation", 5)
	_tab_container.add_child(tab)
	_tabs["Transmission"] = tab
	_add_slider(tab, "Final drive", "final_drive_ratio", 2.0, 5.0, 0.1, "%.1f")
	# Individual gear ratios
	if "gear_ratios" in _config:
		var ratios: PackedFloat64Array = _config.gear_ratios
		for i in range(1, ratios.size()):
			if abs(ratios[i]) < 0.01:
				break
			var slider := HBoxContainer.new()
			slider.set_script(GarageSliderScript)
			tab.add_child(slider)
			slider.setup("Gear %d" % i, 0.4, 4.0, ratios[i], 0.05, "%.2f")
			slider.value_changed.connect(_on_gear_changed.bind(i))

func _on_gear_changed(new_val: float, gear_idx: int) -> void:
	if "gear_ratios" in _config:
		var ratios: PackedFloat64Array = _config.gear_ratios
		ratios[gear_idx] = new_val
		_config.gear_ratios = ratios
	_stats.update_bars()

func _build_freins_tab() -> void:
	var tab := VBoxContainer.new()
	tab.add_theme_constant_override("separation", 5)
	_tab_container.add_child(tab)
	_tabs["Freins"] = tab
	_add_slider(tab, "Force max (Nm)", "max_brake_torque", 1000, 6000, 100)
	_add_slider(tab, "Répartition F/R", "brake_bias", 0.40, 0.70, 0.01, "%.2f")

func _build_diff_tab() -> void:
	var tab := VBoxContainer.new()
	tab.add_theme_constant_override("separation", 5)
	_tab_container.add_child(tab)
	_tabs["Diff"] = tab
	_add_slider(tab, "Slip max (0=open)", "diff_slip_max", 0.0, 1.00, 0.05, "%.2f")
	_add_slider(tab, "Lock torque (Nm)", "diff_lock_tq", 0, 800, 25)

func _build_chassis_tab() -> void:
	var tab := VBoxContainer.new()
	tab.add_theme_constant_override("separation", 5)
	_tab_container.add_child(tab)
	_tabs["Châssis"] = tab
	_add_slider(tab, "Masse (kg)", "mass", 800, 2000, 10)
	_add_slider(tab, "CG hauteur (m)", "cg_height", 0.15, 0.50, 0.01, "%.2f")
	_add_slider(tab, "Poids F/R", "front_weight_ratio", 0.35, 0.55, 0.01, "%.2f")

	# Color picker
	var color_hbox := HBoxContainer.new()
	color_hbox.add_theme_constant_override("separation", 10)
	tab.add_child(color_hbox)
	var color_lbl := Label.new()
	color_lbl.text = "Couleur carrosserie"
	color_lbl.add_theme_font_size_override("font_size", 14)
	color_hbox.add_child(color_lbl)

	var colors: Array[Color] = [
		Color(0.85, 0.0, 0.0, 1), Color(0.0, 0.2, 0.7, 1), Color(0.1, 0.1, 0.1, 1),
		Color(0.95, 0.95, 0.95, 1), Color(0.9, 0.7, 0.0, 1), Color(0.0, 0.6, 0.3, 1),
		Color(0.6, 0.0, 0.6, 1), Color(0.2, 0.5, 0.8, 1), Color(1.0, 0.4, 0.0, 1),
		Color(0.0, 0.8, 0.8, 1),
	]
	for c in colors:
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(30, 30)
		var style := StyleBoxFlat.new()
		style.bg_color = c
		style.set_corner_radius_all(4)
		btn.add_theme_stylebox_override("normal", style)
		btn.add_theme_stylebox_override("hover", style)
		btn.add_theme_stylebox_override("pressed", style)
		btn.pressed.connect(_on_color_picked.bind(c))
		color_hbox.add_child(btn)

func _on_color_picked(color: Color) -> void:
	if "body_color" in _config:
		_config.body_color = color

func _reset_defaults() -> void:
	for prop in _original_values:
		if prop == "gear_ratios":
			_config.gear_ratios = _original_values["gear_ratios"].duplicate()
		else:
			_config.set(prop, _original_values[prop])
	# Rebuild tabs (easier than updating each slider)
	for child in _tab_container.get_children():
		child.queue_free()
	_tabs.clear()
	_build_suspension_tab()
	_build_pneus_tab()
	_build_aero_tab()
	_build_transmission_tab()
	_build_freins_tab()
	_build_diff_tab()
	_build_chassis_tab()
	_switch_tab(_current_tab)
	_stats.update_bars()

func _apply_and_return() -> void:
	# Save setup to disk
	_save_setup()

	if _return_scene == "pause":
		# Return to game — re-apply config to vehicle
		var scene := get_tree().current_scene
		var vehicle := scene.get_node_or_null("VehicleBody")
		if vehicle:
			var ctrl := vehicle.get_node_or_null("Controller")
			if ctrl and ctrl.has_method("_apply_config"):
				ctrl.config = _config
				ctrl._apply_config()
		get_parent().queue_free()
	else:
		get_tree().change_scene_to_file(_return_scene)

func _save_setup() -> void:
	var car_name: String = _config.display_name if "display_name" in _config else "unknown"
	var setup: Dictionary = {}
	for prop in ["suspension_stiffness", "suspension_damping", "suspension_rest_length",
		"arb_front", "arb_rear", "tire_D", "tire_B", "downforce_coefficient",
		"frontal_area", "drag_coefficient", "final_drive_ratio",
		"max_brake_torque", "brake_bias", "diff_slip_max", "diff_lock_tq",
		"mass", "cg_height", "front_weight_ratio"]:
		if prop in _config:
			setup[prop] = _config.get(prop)
	GameState.save_car_setup(car_name, setup)
