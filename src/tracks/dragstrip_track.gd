extends Node3D

## 80km straight drag strip — top speed challenge.

const TRACK_LENGTH := 80000.0  # 80 km in meters
const TRACK_WIDTH := 20.0
const SEGMENT_SIZE := 4000.0   # 4km segments (20 total for perf)

func _ready() -> void:
	_build_ground()
	_build_track()
	_build_markers()
	_build_lighting()

func _build_ground() -> void:
	var ground := StaticBody3D.new()
	add_child(ground)
	var col := CollisionShape3D.new()
	col.shape = WorldBoundaryShape3D.new()
	ground.add_child(col)

func _build_track() -> void:
	var mat_road := StandardMaterial3D.new()
	mat_road.albedo_color = Color(0.18, 0.18, 0.2)

	var mat_grass := StandardMaterial3D.new()
	mat_grass.albedo_color = Color(0.12, 0.38, 0.1)

	var mat_line := StandardMaterial3D.new()
	mat_line.albedo_color = Color(0.9, 0.9, 0.9)

	# Build road in segments (can't have one 80km CSG)
	var num_segments: int = int(TRACK_LENGTH / SEGMENT_SIZE)
	for i in range(num_segments):
		var z: float = float(i) * SEGMENT_SIZE + SEGMENT_SIZE / 2.0

		# Road surface
		var road := CSGBox3D.new()
		road.size = Vector3(TRACK_WIDTH, 0.02, SEGMENT_SIZE)
		road.transform.origin = Vector3(0, 0.001, z)
		road.material = mat_road
		add_child(road)

		# Grass left
		var grass_l := CSGBox3D.new()
		grass_l.size = Vector3(40, 0.02, SEGMENT_SIZE)
		grass_l.transform.origin = Vector3(-30, -0.005, z)
		grass_l.material = mat_grass
		add_child(grass_l)

		# Grass right
		var grass_r := CSGBox3D.new()
		grass_r.size = Vector3(40, 0.02, SEGMENT_SIZE)
		grass_r.transform.origin = Vector3(30, -0.005, z)
		grass_r.material = mat_grass
		add_child(grass_r)

		# Center dashed line (one per segment)
		var line := CSGBox3D.new()
		line.size = Vector3(0.2, 0.015, SEGMENT_SIZE * 0.8)
		line.transform.origin = Vector3(0, 0.015, z)
		line.material = mat_line
		add_child(line)

func _build_markers() -> void:
	var mat_marker := StandardMaterial3D.new()
	mat_marker.albedo_color = Color(0.9, 0.9, 0.9)

	var mat_red := StandardMaterial3D.new()
	mat_red.albedo_color = Color(0.85, 0.1, 0.1)

	# Start line
	var start := CSGBox3D.new()
	start.size = Vector3(TRACK_WIDTH, 0.02, 2.0)
	start.transform.origin = Vector3(0, 0.02, 0)
	start.material = mat_marker
	add_child(start)

	# Distance markers every 1km
	for km in range(1, 81):
		var z: float = float(km) * 1000.0

		# Marker line across track
		var marker := CSGBox3D.new()
		marker.size = Vector3(TRACK_WIDTH, 0.02, 0.5)
		marker.transform.origin = Vector3(0, 0.015, z)
		if km % 10 == 0:
			marker.material = mat_red  # red every 10km
			marker.size.z = 1.5
		else:
			marker.material = mat_marker
		add_child(marker)

		# 3D distance label
		var label := Label3D.new()
		label.text = "%d km" % km
		label.font_size = 60 if km % 10 == 0 else 36
		label.transform.origin = Vector3(-12, 1.5, z)
		label.rotation.y = PI / 2.0
		if km % 10 == 0:
			label.modulate = Color.RED
		add_child(label)

	# Finish line at 80km
	var finish := CSGBox3D.new()
	finish.size = Vector3(TRACK_WIDTH, 0.02, 3.0)
	finish.transform.origin = Vector3(0, 0.025, TRACK_LENGTH)
	finish.material = mat_red
	add_child(finish)

	var finish_label := Label3D.new()
	finish_label.text = "ARRIVÉE"
	finish_label.font_size = 100
	finish_label.transform.origin = Vector3(0, 3.0, TRACK_LENGTH)
	finish_label.modulate = Color.RED
	add_child(finish_label)

func _build_lighting() -> void:
	var sun := DirectionalLight3D.new()
	sun.position = Vector3(0, 50, 0)
	sun.rotate_x(deg_to_rad(-50))
	sun.rotate_y(deg_to_rad(-30))
	sun.shadow_enabled = true
	sun.light_energy = 1.2
	add_child(sun)
