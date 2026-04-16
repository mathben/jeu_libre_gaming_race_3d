extends Node3D

## Front headlights for the car.

func _ready() -> void:
	for side in [-0.6, 0.6]:
		var light := SpotLight3D.new()
		light.position = Vector3(side, 0.2, 2.1)
		light.rotation.x = deg_to_rad(-10)
		light.spot_range = 40.0
		light.spot_angle = 25.0
		light.light_energy = 2.0
		light.light_color = Color(1.0, 0.95, 0.85)
		light.shadow_enabled = false
		add_child(light)

		# Red tail lights
		var tail := OmniLight3D.new()
		tail.position = Vector3(side, 0.2, -2.0)
		tail.omni_range = 3.0
		tail.light_energy = 0.5
		tail.light_color = Color(1.0, 0.0, 0.0)
		add_child(tail)
