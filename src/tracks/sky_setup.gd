extends Node

## Creates a proper sky with ProceduralSkyMaterial.

func setup_sky(parent: Node) -> void:
	# Remove existing WorldEnvironment if any
	for child in parent.get_children():
		if child is WorldEnvironment:
			child.queue_free()

	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.25, 0.45, 0.85)
	sky_mat.sky_horizon_color = Color(0.6, 0.7, 0.9)
	sky_mat.ground_bottom_color = Color(0.15, 0.12, 0.1)
	sky_mat.ground_horizon_color = Color(0.5, 0.55, 0.6)
	sky_mat.sun_angle_max = 30.0
	sky_mat.sun_curve = 0.1

	var sky := Sky.new()
	sky.sky_material = sky_mat

	var env := Environment.new()
	env.background_mode = 2  # BG_SKY
	env.sky = sky
	env.ambient_light_source = 2  # AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.4
	env.tonemap_mode = 2  # ACES
	# SSAO and glow disabled — too expensive for integrated GPUs
	env.ssao_enabled = false
	env.glow_enabled = false

	var env_node := WorldEnvironment.new()
	env_node.environment = env
	parent.add_child(env_node)
