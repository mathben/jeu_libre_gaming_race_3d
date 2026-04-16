extends Node3D

## Procedural scenery around track — trees and barriers.

func _ready() -> void:
	var tree_mat := StandardMaterial3D.new()
	tree_mat.albedo_color = Color(0.1, 0.4, 0.1)
	var trunk_mat := StandardMaterial3D.new()
	trunk_mat.albedo_color = Color(0.35, 0.2, 0.1)
	var barrier_mat := StandardMaterial3D.new()
	barrier_mat.albedo_color = Color(0.7, 0.7, 0.7)

	# Trees along straights
	for side in [-15.0, 15.0, 115.0]:
		for i in range(20):
			var z_pos: float = -140.0 + float(i) * 15.0
			_add_tree(Vector3(side, 0, z_pos), tree_mat, trunk_mat)

	# Trees around turns
	for turn_z in [150.0, -150.0]:
		for i in range(12):
			var angle: float = float(i) / 12.0 * PI
			if turn_z < 0:
				angle += PI
			var r: float = 70.0
			var x: float = 50.0 + r * cos(angle)
			var z: float = turn_z + r * sin(angle)
			_add_tree(Vector3(x, 0, z), tree_mat, trunk_mat)

	# Barriers along track edges (concrete blocks)
	for side_x in [-8.0, 8.0]:
		for i in range(30):
			var z_pos: float = -145.0 + float(i) * 10.0
			_add_barrier(Vector3(side_x, 0, z_pos), barrier_mat)
	for side_x in [92.0, 108.0]:
		for i in range(30):
			var z_pos: float = -145.0 + float(i) * 10.0
			_add_barrier(Vector3(side_x, 0, z_pos), barrier_mat)

func _add_tree(pos: Vector3, leaf_mat: StandardMaterial3D, trunk_mat: StandardMaterial3D) -> void:
	# Trunk
	var trunk := CSGCylinder3D.new()
	trunk.radius = 0.15
	trunk.height = 2.5
	trunk.transform.origin = Vector3(pos.x, 1.25, pos.z)
	trunk.material = trunk_mat
	add_child(trunk)

	# Canopy
	var canopy := CSGSphere3D.new()
	canopy.radius = 1.5
	canopy.transform.origin = Vector3(pos.x, 3.2, pos.z)
	canopy.material = leaf_mat
	add_child(canopy)

func _add_barrier(pos: Vector3, mat: StandardMaterial3D) -> void:
	var block := CSGBox3D.new()
	block.size = Vector3(0.5, 0.8, 3.0)
	block.transform.origin = Vector3(pos.x, 0.4, pos.z)
	block.material = mat
	add_child(block)
