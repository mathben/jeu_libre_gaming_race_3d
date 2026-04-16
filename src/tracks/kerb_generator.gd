class_name KerbGenerator
extends Node3D

## Generates red/white kerb strips along track edges.

const KERB_WIDTH := 1.0      # meters
const KERB_LENGTH := 1.0     # meters per stripe
const KERB_HEIGHT := 0.03    # slight bump
const TRACK_WIDTH := 12.0
const HALF_TRACK := 6.0

var mat_red: StandardMaterial3D
var mat_white: StandardMaterial3D

func _ready() -> void:
	mat_red = StandardMaterial3D.new()
	mat_red.albedo_color = Color(0.85, 0.1, 0.1)

	mat_white = StandardMaterial3D.new()
	mat_white.albedo_color = Color(0.95, 0.95, 0.95)

	_generate_straight_kerbs(Vector3(0, 0, 0), 300.0, true)     # Straight1 left side (x=0)
	_generate_straight_kerbs(Vector3(100, 0, 0), 300.0, true)    # Straight2 right side (x=100)
	_generate_turn_kerbs(Vector3(50, 0, 150), 50.0, true)        # Turn1 (top)
	_generate_turn_kerbs(Vector3(50, 0, -150), 50.0, false)      # Turn2 (bottom)
	_generate_start_line(Vector3(0, 0, -10))

func _generate_straight_kerbs(center: Vector3, length: float, is_left_track: bool) -> void:
	var num_stripes := int(length / KERB_LENGTH)
	var start_z := center.z - length / 2.0

	for side in [-1.0, 1.0]:
		var x_offset: float = center.x + side * (HALF_TRACK + KERB_WIDTH / 2.0)

		for i in range(num_stripes):
			var z: float = start_z + float(i) * KERB_LENGTH + KERB_LENGTH / 2.0
			var mat: StandardMaterial3D = mat_red if (i % 2 == 0) else mat_white
			_add_kerb_box(Vector3(x_offset, KERB_HEIGHT / 2.0, z), Vector3(KERB_WIDTH, KERB_HEIGHT, KERB_LENGTH), mat)

func _generate_turn_kerbs(center: Vector3, radius: float, is_top: bool) -> void:
	var inner_r := 44.0
	var outer_r := 56.0

	# Kerbs along inner and outer edge of turn
	var radii: Array[float] = [inner_r - KERB_WIDTH / 2.0, outer_r + KERB_WIDTH / 2.0]
	for r in radii:
		var circumference: float = PI * r  # semicircle
		var num_stripes := int(circumference / KERB_LENGTH)
		if num_stripes < 1:
			num_stripes = 1

		var start_angle := 0.0
		var end_angle := PI
		if not is_top:
			start_angle = PI
			end_angle = 2.0 * PI

		for i in range(num_stripes):
			var t := float(i) / float(num_stripes)
			var angle := start_angle + t * (end_angle - start_angle) + (end_angle - start_angle) / (2.0 * num_stripes)
			var x: float = center.x + r * cos(angle)
			var z: float = center.z + r * sin(angle)
			var mat: StandardMaterial3D = mat_red if (i % 2 == 0) else mat_white

			# Rotate kerb to follow curve tangent
			var tangent_angle := angle + PI / 2.0
			_add_kerb_box_rotated(Vector3(x, KERB_HEIGHT / 2.0, z), Vector3(KERB_WIDTH, KERB_HEIGHT, KERB_LENGTH), mat, tangent_angle)

func _add_kerb_box(pos: Vector3, size: Vector3, mat: StandardMaterial3D) -> void:
	var mesh := CSGBox3D.new()
	mesh.size = size
	mesh.material = mat
	mesh.transform.origin = pos
	add_child(mesh)

func _add_kerb_box_rotated(pos: Vector3, size: Vector3, mat: StandardMaterial3D, angle_y: float) -> void:
	var mesh := CSGBox3D.new()
	mesh.size = size
	mesh.material = mat
	mesh.transform.origin = pos
	mesh.rotate_y(angle_y)
	add_child(mesh)

func _generate_start_line(pos: Vector3) -> void:
	# White start/finish line across the track (raised above track to avoid z-fighting)
	_add_kerb_box(Vector3(pos.x, 0.02, pos.z), Vector3(TRACK_WIDTH, 0.01, 2.0), mat_white)
	# Checkerboard pattern
	var mat_black := StandardMaterial3D.new()
	mat_black.albedo_color = Color(0.1, 0.1, 0.1)
	for i in range(12):
		var xp: float = pos.x - HALF_TRACK + float(i) + 0.5
		var mat_sq: StandardMaterial3D = mat_black if (i % 2 == 0) else mat_white
		_add_kerb_box(Vector3(xp, 0.025, pos.z + 1.5), Vector3(1.0, 0.01, 0.5), mat_sq)
		var mat_sq2: StandardMaterial3D = mat_white if (i % 2 == 0) else mat_black
		_add_kerb_box(Vector3(xp, 0.025, pos.z + 2.0), Vector3(1.0, 0.01, 0.5), mat_sq2)
