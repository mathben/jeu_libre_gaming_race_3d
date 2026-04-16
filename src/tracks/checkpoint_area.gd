class_name CheckpointArea
extends Area3D

## Place on track as invisible trigger. Connect to CheckpointSystem.

@export var checkpoint_index: int = 0

func _ready() -> void:
	body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node3D) -> void:
	# Find CheckpointSystem on the vehicle or race manager
	var system := body.find_child("CheckpointSystem") as CheckpointSystem
	if system:
		system.on_checkpoint_entered(checkpoint_index)
