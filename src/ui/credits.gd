extends Control

## Scrolling credits screen.

var _scroll_container: ScrollContainer
var _vbox: VBoxContainer
var _scroll_speed: float = 30.0
var _auto_scroll: bool = true

func _ready() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.03, 0.03, 0.08)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	_scroll_container = ScrollContainer.new()
	_scroll_container.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_scroll_container)

	_vbox = VBoxContainer.new()
	_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_vbox.add_theme_constant_override("separation", 8)
	_scroll_container.add_child(_vbox)

	# Spacer top
	_add_spacer(300)

	_add_title("LIBRE RACING 3D", 52, Color.GOLD)
	_add_spacer(30)
	_add_text("Un jeu de course simulation 3D open-source", 20, Color(0.7, 0.7, 0.8))
	_add_text("Licence AGPLv3", 16, Color(0.5, 0.5, 0.6))
	_add_spacer(50)

	_add_title("DÉVELOPPEMENT", 28, Color(0.5, 0.8, 1.0))
	_add_text("Développé avec Claude Code (Anthropic)", 18)
	_add_text("Mathieu Benoit — Direction du projet", 18)
	_add_spacer(30)

	_add_title("TECHNOLOGIES", 28, Color(0.5, 0.8, 1.0))
	_add_text("Godot Engine 4.4 — Moteur de jeu (MIT)", 16)
	_add_text("GDExtension C++17 — Physique véhicule", 16)
	_add_text("Speed Dreams simuv5 — Modèle physique (GPL)", 16)
	_add_text("Pacejka Magic Formula — Modèle de pneu", 16)
	_add_text("doctest — Tests unitaires C++", 16)
	_add_spacer(30)

	_add_title("PHYSIQUE", 28, Color(0.5, 0.8, 1.0))
	_add_text("Pacejka tire model avec load sensitivity", 16)
	_add_text("Suspension 2-stage damper (bump/rebound)", 16)
	_add_text("Anti-roll bar par essieu", 16)
	_add_text("Différentiel à glissement limité (LSD)", 16)
	_add_text("Self-aligning torque, traction control", 16)
	_add_spacer(30)

	_add_title("CONTENU", 28, Color(0.5, 0.8, 1.0))
	_add_text("8 voitures — Urbana 110 à Turismo EV 1000ch", 16)
	_add_text("4 circuits — Ovale, Serpent, Colline, Côtier", 16)
	_add_text("3 adversaires IA avec personnalités", 16)
	_add_text("Mode Championnat, Time Trial, Course Rapide", 16)
	_add_spacer(30)

	_add_title("REMERCIEMENTS", 28, Color(0.5, 0.8, 1.0))
	_add_text("La communauté Godot Engine", 16)
	_add_text("L'équipe Speed Dreams / TORCS", 16)
	_add_text("La communauté du logiciel libre", 16)
	_add_spacer(50)

	_add_title("Merci d'avoir joué!", 36, Color.GOLD)
	_add_spacer(200)

	_add_text("Appuie ESC ou ESPACE pour revenir au menu", 14, Color(0.3, 0.3, 0.4))
	_add_spacer(400)

func _add_title(text: String, size: int, color: Color = Color.WHITE) -> void:
	var lbl := Label.new()
	lbl.text = text
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", size)
	lbl.add_theme_color_override("font_color", color)
	_vbox.add_child(lbl)

func _add_text(text: String, size: int, color: Color = Color(0.8, 0.8, 0.85)) -> void:
	var lbl := Label.new()
	lbl.text = text
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", size)
	lbl.add_theme_color_override("font_color", color)
	_vbox.add_child(lbl)

func _add_spacer(height: float) -> void:
	var sp := Control.new()
	sp.custom_minimum_size = Vector2(0, height)
	_vbox.add_child(sp)

func _process(delta: float) -> void:
	if _auto_scroll:
		_scroll_container.scroll_vertical += int(_scroll_speed * delta)

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed:
		if event.keycode == KEY_ESCAPE or event.keycode == KEY_SPACE:
			get_tree().change_scene_to_file("res://src/ui/main_menu.tscn")
