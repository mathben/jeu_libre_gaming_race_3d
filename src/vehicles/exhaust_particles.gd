extends GPUParticles3D

## Exhaust smoke particles behind the car.

func _ready() -> void:
	amount = 20
	lifetime = 0.8
	emitting = true
	transform.origin = Vector3(0, 0.05, -2.2)

	var mat := ParticleProcessMaterial.new()
	mat.direction = Vector3(0, 0.5, -1)
	mat.spread = 15.0
	mat.initial_velocity_min = 1.0
	mat.initial_velocity_max = 2.0
	mat.gravity = Vector3(0, 0.5, 0)
	mat.scale_min = 0.05
	mat.scale_max = 0.15
	mat.color = Color(0.4, 0.4, 0.45, 0.3)
	process_material = mat

	var mesh := SphereMesh.new()
	mesh.radius = 0.1
	mesh.height = 0.2
	draw_pass_1 = mesh
