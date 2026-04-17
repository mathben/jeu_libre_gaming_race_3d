extends Node3D

## Pit stop zone — slows car and repairs damage over time.

var _pit_zone: Area3D
var _repairing: Dictionary = {}  # vehicle_body -> repair_timer
var _pit_label: Label
var _pit_layer: CanvasLayer

func setup(pos: Vector3) -> void:
	# Visual — orange box marking pit lane
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.5, 0.0, 0.6)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	var box := CSGBox3D.new()
	box.size = Vector3(8, 0.02, 20)
	box.transform.origin = pos + Vector3(0, 0.02, 0)
	box.material = mat
	add_child(box)

	# "PIT" text marker
	var label_3d := Label3D.new()
	label_3d.text = "PIT"
	label_3d.font_size = 80
	label_3d.transform.origin = pos + Vector3(0, 0.1, -12)
	label_3d.rotation.x = -PI / 2.0
	label_3d.modulate = Color(1.0, 0.5, 0.0)
	add_child(label_3d)

	# Detection area
	_pit_zone = Area3D.new()
	_pit_zone.transform.origin = pos
	add_child(_pit_zone)

	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(8, 3, 20)
	col.shape = shape
	col.transform.origin = Vector3(0, 1.5, 0)
	_pit_zone.add_child(col)

	_pit_zone.body_entered.connect(_on_enter)
	_pit_zone.body_exited.connect(_on_exit)

	# HUD notification
	_pit_layer = CanvasLayer.new()
	add_child(_pit_layer)
	_pit_label = Label.new()
	_pit_label.text = "PIT STOP — Réparation en cours..."
	_pit_label.add_theme_font_size_override("font_size", 24)
	_pit_label.add_theme_color_override("font_color", Color.ORANGE)
	_pit_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.7))
	_pit_label.add_theme_constant_override("shadow_offset_x", 2)
	_pit_label.add_theme_constant_override("shadow_offset_y", 2)
	_pit_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pit_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_pit_label.position.y = -120
	_pit_label.visible = false
	_pit_layer.add_child(_pit_label)

func _on_enter(body: Node3D) -> void:
	_repairing[body] = 0.0
	# Show label only for player
	if body.name == "VehicleBody":
		_pit_label.visible = true

func _on_exit(body: Node3D) -> void:
	_repairing.erase(body)
	if body.name == "VehicleBody":
		_pit_label.visible = false

func _physics_process(delta: float) -> void:
	for body in _repairing:
		if not is_instance_valid(body):
			continue
		# Slow down in pit
		var speed: float = body.get_linear_velocity().length() * 3.6
		if speed > 40.0:
			body.apply_central_force(-body.get_linear_velocity().normalized() * 500.0)

		# Repair damage over time
		var dmg_node := body.get_parent().get_node_or_null("DamageSystem")
		if not dmg_node:
			# Try finding in scene root children
			for child in get_tree().current_scene.get_children():
				if child.has_method("get_damage_percent") and child.get("vehicle_body") == body:
					dmg_node = child
					break
		if dmg_node and dmg_node.has_method("repair"):
			dmg_node.repair(delta * 15.0)  # ~7 seconds for full repair
