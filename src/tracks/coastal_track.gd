extends Node3D

## Coastal circuit — long fast track with sweeping curves.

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

	# Ocean-side grass (blue-green)
	var grass := CSGBox3D.new()
	grass.size = Vector3(600, 0.02, 600)
	grass.transform.origin = Vector3(0, -0.01, 0)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.12, 0.35, 0.15)
	grass.material = mat
	add_child(grass)

	# Water plane (one side)
	var water := CSGBox3D.new()
	water.size = Vector3(300, 0.02, 600)
	water.transform.origin = Vector3(-200, -0.005, 0)
	var water_mat := StandardMaterial3D.new()
	water_mat.albedo_color = Color(0.1, 0.3, 0.5, 0.8)
	water_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	water.material = water_mat
	add_child(water)

func _build_track() -> void:
	var mat_road := StandardMaterial3D.new()
	mat_road.albedo_color = Color(0.2, 0.2, 0.22)
	var mat_kerb := StandardMaterial3D.new()
	mat_kerb.albedo_color = Color(0.85, 0.1, 0.1)
	var mat_white := StandardMaterial3D.new()
	mat_white.albedo_color = Color(0.95, 0.95, 0.95)

	# Long main straight (coastal road)
	_add_road(Vector3(0, 0, 0), Vector3(16, 0.02, 200), mat_road)

	# Fast right sweeper
	_add_road(Vector3(30, 0, 110), Vector3(70, 0.02, 16), mat_road)
	_add_road(Vector3(60, 0, 80), Vector3(16, 0.02, 50), mat_road)

	# Chicane
	_add_road(Vector3(40, 0, 48), Vector3(50, 0.02, 16), mat_road)
	_add_road(Vector3(20, 0, 20), Vector3(16, 0.02, 50), mat_road)
	_add_road(Vector3(40, 0, -10), Vector3(50, 0.02, 16), mat_road)
	_add_road(Vector3(60, 0, -40), Vector3(16, 0.02, 50), mat_road)

	# Back straight
	_add_road(Vector3(40, 0, -72), Vector3(50, 0.02, 16), mat_road)
	_add_road(Vector3(0, 0, -100), Vector3(16, 0.02, 50), mat_road)

	# Start line
	_add_road(Vector3(0, 0.015, -70), Vector3(16, 0.01, 1.5), mat_white)

	# Kerbs on main straight
	for i in range(40):
		var z_pos: float = -100.0 + float(i) * 5.0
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
	sun.rotate_x(deg_to_rad(-45))
	sun.rotate_y(deg_to_rad(-60))
	sun.shadow_enabled = true
	sun.light_energy = 1.3
	sun.light_color = Color(1.0, 0.92, 0.82)  # warm sunset
	add_child(sun)
