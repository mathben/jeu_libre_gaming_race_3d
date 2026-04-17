extends Node

## Spawns AI opponent cars on the track in a racing grid formation.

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

# Grid positions: 2 cars per row, staggered, behind pole position
# Player is at row 0 (pole). AI starts at rows 1, 2, 3.
# Each row is 8m behind, cars offset left/right by 3m
var _ai_configs_base: Array[Dictionary] = [
	{"name": "AI Strada", "config": "res://src/vehicles/strada_rs.tres", "speed": 50.0, "row": 1, "side": 1},
	{"name": "AI Veloce", "config": "res://src/vehicles/veloce_gt.tres", "speed": 60.0, "row": 2, "side": -1},
	{"name": "AI Furio", "config": "res://src/vehicles/furio_500.tres", "speed": 70.0, "row": 2, "side": 1},
]

# Speed multiplier per difficulty: 0=easy, 1=normal, 2=hard
var _difficulty_mult: Array[float] = [0.6, 1.0, 1.4]

var _ai_drivers: Array = []

var serpent_waypoints: PackedVector3Array = PackedVector3Array([
	Vector3(0, 0.5, -40), Vector3(0, 0.5, 0), Vector3(0, 0.5, 40),
	Vector3(15, 0.5, 65), Vector3(35, 0.5, 65),
	Vector3(35, 0.5, 30), Vector3(35, 0.5, 0),
	Vector3(15, 0.5, -5), Vector3(0, 0.5, -5),
	Vector3(0, 0.5, -40), Vector3(0, 0.5, -60),
	Vector3(-15, 0.5, -80), Vector3(-30, 0.5, -80),
	Vector3(-30, 0.5, -50), Vector3(-30, 0.5, -30),
	Vector3(-15, 0.5, -18), Vector3(0, 0.5, -18),
])

var colline_waypoints: PackedVector3Array = PackedVector3Array([
	Vector3(0, 0.5, -50), Vector3(0, 0.5, 0), Vector3(0, 0.5, 50),
	Vector3(30, 0.5, 70), Vector3(65, 0.5, 70),
	Vector3(65, 0.5, 40), Vector3(65, 0.5, 20),
	Vector3(35, 0.5, 10), Vector3(0, 0.5, 10),
	Vector3(-30, 0.5, -20), Vector3(-65, 0.5, -20),
	Vector3(-65, 0.5, -50), Vector3(-65, 0.5, -70),
	Vector3(-35, 0.5, -80), Vector3(0, 0.5, -80),
])

var coastal_waypoints: PackedVector3Array = PackedVector3Array([
	Vector3(0, 0.5, -70), Vector3(0, 0.5, 0), Vector3(0, 0.5, 80),
	Vector3(30, 0.5, 110), Vector3(60, 0.5, 110),
	Vector3(60, 0.5, 80), Vector3(60, 0.5, 50),
	Vector3(40, 0.5, 48), Vector3(20, 0.5, 40),
	Vector3(20, 0.5, 20), Vector3(20, 0.5, 0),
	Vector3(40, 0.5, -10), Vector3(60, 0.5, -10),
	Vector3(60, 0.5, -40), Vector3(60, 0.5, -65),
	Vector3(40, 0.5, -72), Vector3(0, 0.5, -72),
	Vector3(0, 0.5, -100),
])

var dragstrip_waypoints: PackedVector3Array = PackedVector3Array([
	Vector3(0, 0.5, 0), Vector3(0, 0.5, 5000), Vector3(0, 0.5, 10000),
	Vector3(0, 0.5, 20000), Vector3(0, 0.5, 40000), Vector3(0, 0.5, 60000),
	Vector3(0, 0.5, 80000),
])

func get_waypoints_for_track(track_path: String) -> PackedVector3Array:
	if "serpent" in track_path:
		return serpent_waypoints
	elif "colline" in track_path:
		return colline_waypoints
	elif "coastal" in track_path:
		return coastal_waypoints
	elif "dragstrip" in track_path:
		return dragstrip_waypoints
	return oval_waypoints

func spawn_opponents(parent: Node, vehicle_scene: PackedScene) -> Array:
	var spawned: Array = []
	var diff: int = clampi(GameState.ai_difficulty, 0, 2)
	var speed_mult: float = _difficulty_mult[diff]
	for ai_data in _ai_configs_base:
		var car_instance: Node = vehicle_scene.instantiate()
		car_instance.name = ai_data["name"]

		# Grid position: row behind player, staggered left/right
		var row: int = ai_data["row"]
		var side: int = ai_data["side"]
		var grid_pos := Vector3(
			float(side) * 3.0,          # left/right offset
			0.8,                         # spawn height
			-10.0 - float(row) * 8.0    # each row 8m behind
		)
		car_instance.transform.origin = grid_pos

		car_instance.collision_layer = 2
		car_instance.collision_mask = 2

		parent.add_child(car_instance)

		# Apply car config
		var config: Resource = load(ai_data["config"])
		var controller := car_instance.get_node_or_null("Controller")
		if controller:
			controller.config = config
			controller._apply_config()

		# Disable player input on AI controller
		controller.set_physics_process(false)

		# Add AI driver (starts disabled, enabled after countdown)
		var ai := Node3D.new()
		ai.set_script(AIDriverScript)
		ai.name = "AIDriver"
		car_instance.add_child(ai)
		var wps: PackedVector3Array = get_waypoints_for_track(GameState.selected_track)
		ai.setup(car_instance, wps, ai_data["speed"] * speed_mult)
		ai.set_physics_process(false)  # Wait for GO
		_ai_drivers.append(ai)

		# Color body + cabin
		for part_name in ["BodyMesh", "Hood", "Spoiler", "SpoilerStandL", "SpoilerStandR"]:
			var part := car_instance.get_node_or_null(part_name)
			if part and part is CSGShape3D:
				var mat := StandardMaterial3D.new()
				mat.albedo_color = config.body_color
				mat.metallic = 0.4
				mat.roughness = 0.5
				part.material = mat
		var cabin := car_instance.get_node_or_null("Cabin")
		if cabin and cabin is CSGShape3D:
			var cmat := StandardMaterial3D.new()
			cmat.albedo_color = Color(0.1, 0.1, 0.15, 1)
			cmat.metallic = 0.3
			cmat.roughness = 0.1
			cabin.material = cmat

		spawned.append(car_instance)
	return spawned

## Called by main.gd when countdown finishes
func start_all_ai() -> void:
	for ai in _ai_drivers:
		if is_instance_valid(ai):
			ai.set_physics_process(true)
