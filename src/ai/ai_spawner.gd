extends Node

## Spawns AI opponent cars on the track.

const AIDriverScript = preload("res://src/ai/ai_driver.gd")

# Oval track waypoints (centerline)
var oval_waypoints: PackedVector3Array = PackedVector3Array([
	Vector3(0, 0.5, -50),
	Vector3(0, 0.5, 50),
	Vector3(0, 0.5, 120),
	Vector3(20, 0.5, 145),
	Vector3(50, 0.5, 155),
	Vector3(80, 0.5, 145),
	Vector3(100, 0.5, 120),
	Vector3(100, 0.5, 50),
	Vector3(100, 0.5, -50),
	Vector3(100, 0.5, -120),
	Vector3(80, 0.5, -145),
	Vector3(50, 0.5, -155),
	Vector3(20, 0.5, -145),
	Vector3(0, 0.5, -120),
])

var _ai_configs: Array[Dictionary] = [
	{"name": "AI Strada", "config": "res://src/vehicles/strada_rs.tres", "speed": 50.0, "offset": Vector3(3, 0, -20)},
	{"name": "AI Veloce", "config": "res://src/vehicles/veloce_gt.tres", "speed": 60.0, "offset": Vector3(-3, 0, -25)},
	{"name": "AI Furio", "config": "res://src/vehicles/furio_500.tres", "speed": 70.0, "offset": Vector3(3, 0, -30)},
]

func spawn_opponents(parent: Node, vehicle_scene: PackedScene) -> Array:
	var spawned: Array = []
	for ai_data in _ai_configs:
		var car_instance: Node = vehicle_scene.instantiate()
		car_instance.name = ai_data["name"]

		# Position behind player
		var start_pos: Vector3 = Vector3(0, 0.8, -10) + ai_data["offset"]
		car_instance.transform.origin = start_pos

		# Set collision layer 2 (car-car)
		car_instance.collision_layer = 2
		car_instance.collision_mask = 2

		parent.add_child(car_instance)

		# Apply car config
		var config: VehicleConfig = load(ai_data["config"])
		var controller := car_instance.get_node_or_null("Controller")
		if controller:
			controller.config = config
			controller._apply_config()

		# Disable player input on AI controller
		controller.set_physics_process(false)

		# Add AI driver
		var ai := Node3D.new()
		ai.set_script(AIDriverScript)
		ai.name = "AIDriver"
		car_instance.add_child(ai)
		ai.setup(car_instance, oval_waypoints, ai_data["speed"])

		# Different color tint for AI
		var body_mesh := car_instance.get_node_or_null("BodyMesh")
		if body_mesh and body_mesh is CSGShape3D:
			var mat := StandardMaterial3D.new()
			mat.albedo_color = config.body_color
			mat.metallic = 0.4
			mat.roughness = 0.5
			body_mesh.material = mat
		spawned.append(car_instance)
	return spawned
