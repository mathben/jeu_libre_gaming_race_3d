extends Node

## Detects collisions and shows spark particles.

var vehicle_body: VehicleBody
var _last_speed: float = 0.0

func _physics_process(_delta: float) -> void:
	if not vehicle_body or not vehicle_body.is_inside_tree():
		return

	var speed: float = vehicle_body.get_linear_velocity().length()

	# Detect sudden speed drop (collision)
	var speed_drop: float = _last_speed - speed
	_last_speed = speed

	if speed_drop > 3.0 and _last_speed > 5.0:
		_spawn_sparks()

func _spawn_sparks() -> void:
	var sparks := GPUParticles3D.new()
	sparks.amount = 15
	sparks.lifetime = 0.4
	sparks.one_shot = true
	sparks.emitting = true
	sparks.global_position = vehicle_body.global_position + Vector3(0, 0.3, 0)

	var mat := ParticleProcessMaterial.new()
	mat.direction = Vector3(0, 1, 0)
	mat.spread = 90.0
	mat.initial_velocity_min = 5.0
	mat.initial_velocity_max = 10.0
	mat.gravity = Vector3(0, -10.0, 0)
	mat.scale_min = 0.02
	mat.scale_max = 0.05
	mat.color = Color(1.0, 0.8, 0.2)
	sparks.process_material = mat

	var mesh := SphereMesh.new()
	mesh.radius = 0.03
	mesh.height = 0.06
	sparks.draw_pass_1 = mesh

	get_tree().current_scene.add_child(sparks)

	# Auto-cleanup
	var timer := get_tree().create_timer(1.0)
	timer.timeout.connect(sparks.queue_free)
