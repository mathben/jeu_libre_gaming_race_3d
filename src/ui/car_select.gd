extends Control

## Car selection screen. Displays 8 cars with stats, player picks one.

const CAR_CONFIGS: Array[String] = [
	"res://src/vehicles/urbana_110.tres",
	"res://src/vehicles/strada_rs.tres",
	"res://src/vehicles/veloce_gt.tres",
	"res://src/vehicles/furio_500.tres",
	"res://src/vehicles/apex_proto.tres",
	"res://src/vehicles/nemesis_gt3.tres",
	"res://src/vehicles/vortex_rs.tres",
	"res://src/vehicles/turismo_ev.tres",
]

var _configs: Array[VehicleConfig] = []
var _selected: int = 2  # Default to Veloce GT
var _cards: Array[PanelContainer] = []

func _ready() -> void:
	for path in CAR_CONFIGS:
		_configs.append(load(path) as VehicleConfig)
	_build_ui()
	_highlight_selected()

func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.08, 0.08, 0.12, 1.0)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var vbox := VBoxContainer.new()
	vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	vbox.add_theme_constant_override("separation", 20)
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(vbox)

	# Title
	var title := Label.new()
	title.text = "CHOISIR UNE VOITURE"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 42)
	vbox.add_child(title)

	# Credits display
	var credits_lbl := Label.new()
	credits_lbl.text = "Crédits: %d $" % GameState.credits
	credits_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	credits_lbl.add_theme_font_size_override("font_size", 20)
	credits_lbl.add_theme_color_override("font_color", Color.GOLD)
	vbox.add_child(credits_lbl)
	set_meta("credits_label", credits_lbl)

	# Cards row
	var hbox := HBoxContainer.new()
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox.add_theme_constant_override("separation", 15)
	vbox.add_child(hbox)

	for i in range(_configs.size()):
		var card := _create_card(i, _configs[i])
		hbox.add_child(card)
		_cards.append(card)

	# Buttons row
	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 20)
	vbox.add_child(btn_row)

	var garage_btn := Button.new()
	garage_btn.text = "GARAGE"
	garage_btn.custom_minimum_size = Vector2(200, 60)
	garage_btn.add_theme_font_size_override("font_size", 24)
	garage_btn.pressed.connect(_on_garage)
	btn_row.add_child(garage_btn)

	var btn := Button.new()
	btn.text = "DÉMARRER"
	btn.custom_minimum_size = Vector2(300, 60)
	btn.add_theme_font_size_override("font_size", 28)
	btn.pressed.connect(_on_start)
	var center := CenterContainer.new()
	center.add_child(btn)
	vbox.add_child(center)

func _create_card(index: int, config: VehicleConfig) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(180, 320)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 12)
	margin.add_theme_constant_override("margin_right", 12)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_bottom", 12)
	panel.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	margin.add_child(vbox)

	# Name
	var name_label := Label.new()
	name_label.text = config.display_name
	name_label.add_theme_font_size_override("font_size", 22)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(name_label)

	# Category
	var cat_label := Label.new()
	cat_label.text = config.category
	cat_label.add_theme_font_size_override("font_size", 14)
	cat_label.add_theme_color_override("font_color", Color(0.6, 0.6, 0.7))
	cat_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(cat_label)

	# Separator
	var sep := HSeparator.new()
	vbox.add_child(sep)

	# Stats
	_add_stat(vbox, "Puissance", "%d ch" % config.horsepower)
	_add_stat(vbox, "Couple", "%d Nm" % int(config.engine_max_torque))
	_add_stat(vbox, "Masse", "%d kg" % int(config.mass))
	_add_stat(vbox, "Pneus", config.tire_type)
	_add_stat(vbox, "Steering", "%.0f°" % rad_to_deg(config.max_steer_angle))

	# Locked/price indicator
	var unlocked: bool = GameState.is_car_unlocked(config.display_name)
	var price: int = GameState.get_car_price(config.display_name)
	if not unlocked:
		var lock_lbl := Label.new()
		lock_lbl.text = "VERROUILLÉ — %d $" % price
		lock_lbl.add_theme_font_size_override("font_size", 13)
		lock_lbl.add_theme_color_override("font_color", Color(1.0, 0.3, 0.3))
		lock_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vbox.add_child(lock_lbl)

	# Click handler
	panel.gui_input.connect(_on_card_input.bind(index))
	panel.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	return panel

func _add_stat(parent: VBoxContainer, label_text: String, value_text: String) -> void:
	var hbox := HBoxContainer.new()
	var lbl := Label.new()
	lbl.text = label_text
	lbl.add_theme_font_size_override("font_size", 14)
	lbl.add_theme_color_override("font_color", Color(0.5, 0.5, 0.6))
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox.add_child(lbl)

	var val := Label.new()
	val.text = value_text
	val.add_theme_font_size_override("font_size", 14)
	val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hbox.add_child(val)

	parent.add_child(hbox)

func _on_card_input(event: InputEvent, index: int) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_selected = index
		_highlight_selected()

func _highlight_selected() -> void:
	for i in range(_cards.size()):
		var style := StyleBoxFlat.new()
		if i == _selected:
			style.bg_color = Color(0.15, 0.25, 0.45, 1.0)
			style.border_color = Color(0.3, 0.5, 1.0)
			style.set_border_width_all(3)
		else:
			style.bg_color = Color(0.12, 0.12, 0.16, 1.0)
			style.border_color = Color(0.2, 0.2, 0.25)
			style.set_border_width_all(1)
		style.set_corner_radius_all(8)
		_cards[i].add_theme_stylebox_override("panel", style)

func _on_garage() -> void:
	var config: Resource = _configs[_selected]
	if not GameState.is_car_unlocked(config.display_name):
		_try_buy(config)
		return
	GameState.selected_car_config = config
	get_tree().change_scene_to_file("res://src/ui/garage.tscn")

func _on_start() -> void:
	var config: Resource = _configs[_selected]
	if not GameState.is_car_unlocked(config.display_name):
		_try_buy(config)
		return
	GameState.selected_car_config = config
	if GameState.game_mode == 2:
		get_tree().change_scene_to_file("res://scenes/race.tscn")
	else:
		get_tree().change_scene_to_file("res://src/ui/track_select.tscn")

func _try_buy(config: Resource) -> void:
	if GameState.try_unlock_car(config.display_name):
		get_tree().change_scene_to_file("res://src/ui/car_select.tscn")  # refresh
