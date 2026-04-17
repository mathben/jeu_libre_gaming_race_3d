extends Node

## Replaces CSG placeholder with imported .glb model if available.

var vehicle_body: VehicleBody

func _ready() -> void:
	# Try to load matching .glb model
	call_deferred("_try_load_model")

func _try_load_model() -> void:
	if not vehicle_body or not vehicle_body.is_inside_tree():
		print("[ModelLoader] No vehicle_body or not in tree")
		return

	var car_name: String = ""
	if GameState.selected_car_config and "display_name" in GameState.selected_car_config:
		car_name = _display_name_to_filename(GameState.selected_car_config.display_name)

	if car_name.is_empty():
		print("[ModelLoader] No car name found")
		return

	var model_path: String = "res://assets/models/%s.glb" % car_name
	print("[ModelLoader] Looking for: ", model_path)

	if not ResourceLoader.exists(model_path):
		print("[ModelLoader] File not found: ", model_path)
		return

	var model_scene: PackedScene = load(model_path)
	if not model_scene:
		return

	print("Loading 3D model: ", model_path)

	# Remove CSG placeholders
	for part_name in ["BodyMesh", "Cabin", "Hood", "Spoiler", "SpoilerStandL", "SpoilerStandR"]:
		var part := vehicle_body.get_node_or_null(part_name)
		if part:
			part.queue_free()

	# Remove CSG wheel meshes
	for wheel_name in ["WheelFL", "WheelFR", "WheelRL", "WheelRR"]:
		var wheel := vehicle_body.get_node_or_null(wheel_name)
		if wheel:
			for child in wheel.get_children():
				if child is CSGShape3D:
					child.queue_free()

	# Instance the .glb model (Blender Z-up → Godot Y-up: rotate -90° on X)
	var model := model_scene.instantiate()
	model.name = "CarModel"
	model.rotation.x = PI / 2.0
	model.position.y = 0.15  # adjust height
	vehicle_body.add_child(model)

func _display_name_to_filename(display_name: String) -> String:
	# "Turismo EV" -> "turismo_ev"
	return display_name.to_lower().replace(" ", "_")
