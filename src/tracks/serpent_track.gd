class_name SerpentTrack
extends Node3D

## Procedural S-curve track with varied corners.

func _ready() -> void:
	_build_ground()
	_build_track()
	_build_lighting()

func _build_ground() -> void:
	var ground := StaticBody3D.new()
	add_child(ground)
	var col := CollisionShape3D.new()
	col.shape = WorldBoundaryShape3D.new()
	ground.add_child(col)

	var grass := CSGBox3D.new()
	grass.size = Vector3(600, 0.02, 600)
	grass.transform.origin = Vector3(0, -0.01, 0)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.15, 0.45, 0.1)
	grass.material = mat
	add_child(grass)

func _build_track() -> void:
	var mat_road := StandardMaterial3D.new()
	mat_road.albedo_color = Color(0.2, 0.2, 0.22)

	var mat_kerb_r := StandardMaterial3D.new()
	mat_kerb_r.albedo_color = Color(0.85, 0.1, 0.1)
	var mat_kerb_w := StandardMaterial3D.new()
	mat_kerb_w.albedo_color = Color(0.95, 0.95, 0.95)

	# Track segments: straight + curve pairs
	# Start/finish straight
	_add_road(Vector3(0, 0, 0), Vector3(14, 0.02, 100), mat_road)

	# S-curve section 1 (right then left)
	_add_road(Vector3(15, 0, 65), Vector3(40, 0.02, 14), mat_road)
	_add_road(Vector3(35, 0, 30), Vector3(14, 0.02, 60), mat_road)
	_add_road(Vector3(15, 0, -5), Vector3(40, 0.02, 14), mat_road)

	# Long back straight
	_add_road(Vector3(0, 0, -40), Vector3(14, 0.02, 60), mat_road)

	# Hairpin
	_add_road(Vector3(-15, 0, -80), Vector3(40, 0.02, 14), mat_road)
	_add_road(Vector3(-30, 0, -50), Vector3(14, 0.02, 50), mat_road)
	_add_road(Vector3(-15, 0, -18), Vector3(40, 0.02, 14), mat_road)

	# Return straight to start
	_add_road(Vector3(0, 0, -18), Vector3(14, 0.02, 10), mat_road)

	# Start line
	var mat_white := StandardMaterial3D.new()
	mat_white.albedo_color = Color(0.95, 0.95, 0.95)
	_add_road(Vector3(0, 0.005, -45), Vector3(14, 0.01, 1.5), mat_white)

	# Kerbs on straights
	for i in range(20):
		var z_pos: float = -50.0 + float(i) * 5.0
		var m: StandardMaterial3D = mat_kerb_r if (i % 2 == 0) else mat_kerb_w
		_add_road(Vector3(-7.5, 0.015, z_pos), Vector3(1.0, 0.03, 5.0), m)
		_add_road(Vector3(7.5, 0.015, z_pos), Vector3(1.0, 0.03, 5.0), m)

func _add_road(pos: Vector3, size: Vector3, mat: StandardMaterial3D) -> void:
	var box := CSGBox3D.new()
	box.size = size
	box.material = mat
	box.transform.origin = Vector3(pos.x, pos.y + 0.001, pos.z)
	add_child(box)

func _build_lighting() -> void:
	var sun := DirectionalLight3D.new()
	sun.transform = Transform3D(
		Basis(Vector3(0.866, -0.25, 0.433), Vector3(0, 0.866, 0.5), Vector3(-0.5, -0.433, 0.75)),
		Vector3(0, 50, 0)
	)
	sun.shadow_enabled = true
	add_child(sun)

	var env_node := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.4, 0.55, 0.8)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.5, 0.55, 0.65)
	env.ambient_light_energy = 0.4
	env.tonemap_mode = Environment.TONE_MAP_ACES
	env_node.environment = env
	add_child(env_node)
