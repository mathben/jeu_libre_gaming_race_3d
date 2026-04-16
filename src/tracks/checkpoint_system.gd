class_name CheckpointSystem
extends Node

## Tracks lap progress and timing for one vehicle.

signal lap_completed(lap_number: int, lap_time: float)
signal checkpoint_hit(index: int)
signal race_finished(total_time: float)

@export var total_checkpoints: int = 0
@export var total_laps: int = 3

var current_lap: int = 0
var is_finished: bool = false
var next_checkpoint_index: int = 0
var best_lap_time: float = -1.0
var last_lap_time: float = -1.0
var current_lap_start_time: float = 0.0
var _elapsed_time: float = 0.0
var _race_started: bool = false

func _process(delta: float) -> void:
	if _race_started:
		_elapsed_time += delta

func race_start() -> void:
	current_lap = 0
	next_checkpoint_index = 0
	best_lap_time = -1.0
	last_lap_time = -1.0
	_elapsed_time = 0.0
	current_lap_start_time = 0.0
	_race_started = true

func on_checkpoint_entered(checkpoint_index: int) -> void:
	if checkpoint_index != next_checkpoint_index:
		return

	checkpoint_hit.emit(checkpoint_index)
	next_checkpoint_index += 1

	# Completed all checkpoints = finished a lap
	if next_checkpoint_index >= total_checkpoints:
		next_checkpoint_index = 0
		last_lap_time = _elapsed_time - current_lap_start_time
		current_lap_start_time = _elapsed_time

		if best_lap_time < 0 or last_lap_time < best_lap_time:
			best_lap_time = last_lap_time

		current_lap += 1
		lap_completed.emit(current_lap, last_lap_time)

		if current_lap >= total_laps:
			is_finished = true
			_race_started = false
			race_finished.emit(_elapsed_time)

func get_current_time() -> float:
	return _elapsed_time - current_lap_start_time
