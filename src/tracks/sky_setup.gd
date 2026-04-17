extends Node

## Creates a simple sky environment (no ProceduralSky to avoid Vulkan crashes on iGPU).

func setup_sky(parent: Node) -> void:
	# Remove existing WorldEnvironment if any
	for child in parent.get_children():
		if child is WorldEnvironment:
			child.queue_free()

	var env := Environment.new()
	env.background_mode = 1  # BG_COLOR
	env.background_color = Color(0.4, 0.55, 0.8)
	env.ambient_light_source = 1  # AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.6, 0.7)
	env.ambient_light_energy = 0.5
	env.tonemap_mode = 2  # ACES

	var env_node := WorldEnvironment.new()
	env_node.environment = env
	parent.add_child(env_node)
