extends Node3D

## Dust/dirt particles when car goes off-track (grass/gravel).

var vehicle_body: VehicleBody
var _particles: GPUParticles3D

func _ready() -> void:
	_particles = GPUParticles3D.new()
	_particles.amount = 30
	_particles.lifetime = 1.2
	_particles.emitting = false
	_particles.transform.origin = Vector3(0, -0.2, -1.5)

	var mat := ParticleProcessMaterial.new()
	mat.direction = Vector3(0, 1, 0)
	mat.spread = 45.0
	mat.initial_velocity_min = 2.0
	mat.initial_velocity_max = 5.0
	mat.gravity = Vector3(0, -3.0, 0)
	mat.scale_min = 0.1
	mat.scale_max = 0.3
	mat.color = Color(0.5, 0.4, 0.25, 0.5)
	_particles.process_material = mat

	var mesh := SphereMesh.new()
	mesh.radius = 0.08
	mesh.height = 0.16
	_particles.draw_pass_1 = mesh
	add_child(_particles)

func _physics_process(_delta: float) -> void:
	if not vehicle_body or not vehicle_body.is_inside_tree():
		_particles.emitting = false
		return

	var speed: float = vehicle_body.get_speed_kmh()
	var pos: Vector3 = vehicle_body.global_position

	# Check if car is off the track (simple check: on grass)
	# Oval track: on-track if near x=0 or x=100 straights, or in turn radius
	var on_track: bool = _is_on_track(pos)

	if not on_track and speed > 10.0:
		_particles.emitting = true
		_particles.global_position = pos + Vector3(0, 0.1, 0)
		# More particles at higher speed
		var intensity: float = clampf(speed / 100.0, 0.2, 1.0)
		_particles.amount = int(15.0 + intensity * 30.0)
	else:
		_particles.emitting = false

func _is_on_track(pos: Vector3) -> bool:
	# Straight 1 (x=0, z=-150 to 150, width 12)
	if abs(pos.x) < 7.0 and pos.z > -150.0 and pos.z < 150.0:
		return true
	# Straight 2 (x=100, z=-150 to 150, width 12)
	if abs(pos.x - 100.0) < 7.0 and pos.z > -150.0 and pos.z < 150.0:
		return true
	# Turn 1 (center 50, 150, radius 44-56)
	var d1: float = Vector2(pos.x - 50.0, pos.z - 150.0).length()
	if d1 > 42.0 and d1 < 58.0:
		return true
	# Turn 2 (center 50, -150, radius 44-56)
	var d2: float = Vector2(pos.x - 50.0, pos.z + 150.0).length()
	if d2 > 42.0 and d2 < 58.0:
		return true
	return false
