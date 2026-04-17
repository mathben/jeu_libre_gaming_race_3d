extends VBoxContainer

## Displays 4 performance stat bars that update from config.

var _bars: Dictionary = {}  # name -> {fill: ColorRect, label: Label}
var _config: Resource  # VehicleConfig

func setup(config: Resource) -> void:
	_config = config
	_create_bar("Vitesse max", Color(0.2, 0.5, 1.0))
	_create_bar("Accélération", Color(1.0, 0.5, 0.1))
	_create_bar("Grip", Color(0.2, 0.8, 0.3))
	_create_bar("Stabilité", Color(0.8, 0.2, 0.8))
	update_bars()

func _create_bar(stat_name: String, color: Color) -> void:
	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 10)
	add_child(hbox)

	var lbl := Label.new()
	lbl.text = stat_name
	lbl.custom_minimum_size = Vector2(120, 0)
	lbl.add_theme_font_size_override("font_size", 13)
	hbox.add_child(lbl)

	var bg := ColorRect.new()
	bg.color = Color(0.15, 0.15, 0.2)
	bg.custom_minimum_size = Vector2(250, 16)
	hbox.add_child(bg)

	var fill := ColorRect.new()
	fill.color = color
	fill.custom_minimum_size = Vector2(0, 16)
	fill.size = Vector2(0, 16)
	fill.position = bg.position
	bg.add_child(fill)

	var val_lbl := Label.new()
	val_lbl.add_theme_font_size_override("font_size", 12)
	val_lbl.custom_minimum_size = Vector2(40, 0)
	hbox.add_child(val_lbl)

	_bars[stat_name] = {"fill": fill, "label": val_lbl, "bg": bg}

func update_bars() -> void:
	if not _config:
		return

	var c: Resource = _config
	var mass: float = c.mass if "mass" in c else 1300.0
	var torque: float = c.engine_max_torque if "engine_max_torque" in c else 350.0
	var tire_d: float = c.tire_D if "tire_D" in c else 1.5
	var drag: float = c.drag_coefficient if "drag_coefficient" in c else 0.35
	var downforce: float = c.downforce_coefficient if "downforce_coefficient" in c else 0.3
	var susp_k: float = c.suspension_stiffness if "suspension_stiffness" in c else 50000.0
	var arb_f: float = c.arb_front if "arb_front" in c else 5000.0
	var cg_h: float = c.cg_height if "cg_height" in c else 0.35
	var hp: float = c.horsepower if "horsepower" in c else 200.0

	# Normalize to 0-100 scale
	var speed_score: float = clampf((hp / mass * 100.0 - 5.0) / 70.0 * 100.0, 0, 100)
	var accel_score: float = clampf((torque / mass * tire_d * 10.0) / 30.0 * 100.0, 0, 100)
	var grip_score: float = clampf((tire_d * 20.0 + downforce * 10.0) / 100.0 * 100.0, 0, 100)
	var stab_score: float = clampf(((arb_f + susp_k * 0.1) / 1000.0 - cg_h * 50.0 + 20.0) / 40.0 * 100.0, 0, 100)

	_set_bar("Vitesse max", speed_score)
	_set_bar("Accélération", accel_score)
	_set_bar("Grip", grip_score)
	_set_bar("Stabilité", stab_score)

func _set_bar(stat_name: String, value: float) -> void:
	if stat_name not in _bars:
		return
	var bar: Dictionary = _bars[stat_name]
	var max_width: float = 250.0
	bar["fill"].custom_minimum_size.x = value / 100.0 * max_width
	bar["label"].text = "%d" % int(value)
