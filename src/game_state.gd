extends Node

## Global game state. Autoload registered as "GameState".

var selected_car_config: Resource  # VehicleConfig
var selected_track: String = "res://src/tracks/test_track.tscn"
var race_active: bool = false
var num_laps: int = 3
var ai_difficulty: int = 1  # 0=easy, 1=normal, 2=hard
var best_overall_time: float = -1.0
var best_lap_records: Dictionary = {}  # track_path -> best_lap_time

const SAVE_PATH := "user://records.json"

func _ready() -> void:
	_load_records()

func save_lap_record(track: String, lap_time: float) -> void:
	if track not in best_lap_records or lap_time < best_lap_records[track]:
		best_lap_records[track] = lap_time
		_save_records()

	if best_overall_time < 0 or lap_time < best_overall_time:
		best_overall_time = lap_time

func get_track_record(track: String) -> float:
	if track in best_lap_records:
		return best_lap_records[track]
	return -1.0

func _save_records() -> void:
	var data := {"best_overall": best_overall_time, "tracks": best_lap_records}
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(data))

func _load_records() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if not file:
		return
	var json := JSON.new()
	if json.parse(file.get_as_text()) == OK:
		var data: Dictionary = json.data
		best_overall_time = data.get("best_overall", -1.0)
		best_lap_records = data.get("tracks", {})
