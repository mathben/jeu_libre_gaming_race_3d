extends Node3D

## Dynamic weather system. Toggle rain with F5.

var _raining: bool = false
var _rain_particles: GPUParticles3D
var _rain_intensity: float = 0.0  # 0.0 = dry, 1.0 = heavy rain
var _target_intensity: float = 0.0
var _grip_modifier: float = 1.0  # applied to surface friction

var vehicle_body: VehicleBody

func _ready() -> void:
	_rain_particles = GPUParticles3D.new()
	_rain_particles.amount = 2000
	_rain_particles.lifetime = 1.5
	_rain_particles.emitting = false
	_rain_particles.visibility_aabb = AABB(Vector3(-30, -5, -30), Vector3(60, 20, 60))

	var mat := ParticleProcessMaterial.new()
	mat.direction = Vector3(0, -1, 0)
	mat.spread = 5.0
	mat.initial_velocity_min = 15.0
	mat.initial_velocity_max = 20.0
	mat.gravity = Vector3(0, -15, 0)
	mat.scale_min = 0.02
	mat.scale_max = 0.04
	mat.color = Color(0.6, 0.65, 0.8, 0.4)
	mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	mat.emission_box_extents = Vector3(25, 0.5, 25)
	_rain_particles.process_material = mat

	var mesh := SphereMesh.new()
	mesh.radius = 0.02
	mesh.height = 0.15
	_rain_particles.draw_pass_1 = mesh
	add_child(_rain_particles)

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and (event.keycode == KEY_F5 or event.keycode == KEY_5):
		_raining = not _raining
		_target_intensity = 1.0 if _raining else 0.0

func _process(delta: float) -> void:
	# Smooth transition
	_rain_intensity = lerp(_rain_intensity, _target_intensity, delta * 0.5)

	_rain_particles.emitting = _rain_intensity > 0.05

	# Follow player
	if vehicle_body and vehicle_body.is_inside_tree():
		_rain_particles.global_position = vehicle_body.global_position + Vector3(0, 15, 0)

	# Grip reduction: dry=1.0, wet=0.55
	_grip_modifier = 1.0 - _rain_intensity * 0.45

func get_grip_modifier() -> float:
	return _grip_modifier

func is_raining() -> bool:
	return _rain_intensity > 0.1
