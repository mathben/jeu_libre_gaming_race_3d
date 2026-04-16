extends Node3D

## Hill circuit with elevation changes and wide turns.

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
	grass.size = Vector3(500, 0.02, 500)
	grass.transform.origin = Vector3(0, -0.01, 0)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.18, 0.42, 0.12)
	grass.material = mat
	add_child(grass)

func _build_track() -> void:
	var mat_road := StandardMaterial3D.new()
	mat_road.albedo_color = Color(0.22, 0.22, 0.24)
	var mat_kerb := StandardMaterial3D.new()
	mat_kerb.albedo_color = Color(0.85, 0.1, 0.1)
	var mat_white := StandardMaterial3D.new()
	mat_white.albedo_color = Color(0.95, 0.95, 0.95)

	# Wide figure-8 layout
	# Start straight
	_add_road(Vector3(0, 0, 0), Vector3(16, 0.02, 120), mat_road)

	# Right sweep
	_add_road(Vector3(30, 0, 70), Vector3(70, 0.02, 16), mat_road)
	_add_road(Vector3(65, 0, 40), Vector3(16, 0.02, 50), mat_road)

	# Crossover
	_add_road(Vector3(35, 0, 10), Vector3(60, 0.02, 16), mat_road)

	# Left sweep
	_add_road(Vector3(-30, 0, -20), Vector3(70, 0.02, 16), mat_road)
	_add_road(Vector3(-65, 0, -50), Vector3(16, 0.02, 50), mat_road)

	# Return
	_add_road(Vector3(-35, 0, -80), Vector3(60, 0.02, 16), mat_road)
	_add_road(Vector3(0, 0, -80), Vector3(16, 0.02, 50), mat_road)

	# Start line
	_add_road(Vector3(0, 0.015, -50), Vector3(16, 0.01, 1.5), mat_white)

	# Kerbs on main straight
	for i in range(24):
		var z_pos: float = -60.0 + float(i) * 5.0
		var m: StandardMaterial3D = mat_kerb if (i % 2 == 0) else mat_white
		_add_road(Vector3(-8.5, 0.015, z_pos), Vector3(1.0, 0.03, 5.0), m)
		_add_road(Vector3(8.5, 0.015, z_pos), Vector3(1.0, 0.03, 5.0), m)

func _add_road(pos: Vector3, size: Vector3, mat: StandardMaterial3D) -> void:
	var box := CSGBox3D.new()
	box.size = size
	box.material = mat
	box.transform.origin = Vector3(pos.x, pos.y + 0.001, pos.z)
	add_child(box)

func _build_lighting() -> void:
	var sun := DirectionalLight3D.new()
	sun.position = Vector3(0, 50, 0)
	sun.rotate_x(deg_to_rad(-50))
	sun.rotate_y(deg_to_rad(-45))
	sun.shadow_enabled = true
	sun.light_energy = 1.3
	sun.light_color = Color(1.0, 0.95, 0.85)
	add_child(sun)

	var env_node := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = 1
	env.background_color = Color(0.5, 0.65, 0.9)
	env.ambient_light_source = 1
	env.ambient_light_color = Color(0.55, 0.6, 0.7)
	env.ambient_light_energy = 0.5
	env.tonemap_mode = 2
	env_node.environment = env
	add_child(env_node)
