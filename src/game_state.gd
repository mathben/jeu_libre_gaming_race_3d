extends Node

## Global game state. Autoload registered as "GameState".

var selected_car_config: Resource  # VehicleConfig
var selected_track: String = "res://src/tracks/test_track.tscn"
var race_active: bool = false
var num_laps: int = 3
var ai_difficulty: int = 1  # 0=easy, 1=normal, 2=hard
var game_mode: int = 0      # 0=race, 1=time_trial, 2=championship
var championship_track_index: int = 0
var championship_points: Dictionary = {}
var best_overall_time: float = -1.0
var best_lap_records: Dictionary = {}  # track_path -> best_lap_time

var garage_setups: Dictionary = {}  # car_name -> {prop: value}

var master_volume: float = 1.0
var fullscreen: bool = false
var font_size_index: int = 2    # 0=très petit, 1=petit, 2=normal, 3=grand, 4=très grand
var theme_index: int = 0        # 0=sombre, 1=nuit bleue, 2=clair, 3=sépia
var credits: int = 25000

const FONT_SCALES: Array[float] = [0.6, 0.8, 1.0, 1.3, 1.6]
const THEMES: Array[Dictionary] = [
	{"name": "Sombre", "bg": Color(0.05, 0.05, 0.1, 1), "text": Color(0.9, 0.9, 0.95, 1), "accent": Color(0.3, 0.5, 1.0, 1), "panel": Color(0.12, 0.12, 0.16, 1)},
	{"name": "Nuit bleue", "bg": Color(0.02, 0.05, 0.15, 1), "text": Color(0.7, 0.8, 1.0, 1), "accent": Color(0.2, 0.6, 1.0, 1), "panel": Color(0.06, 0.1, 0.22, 1)},
	{"name": "Clair", "bg": Color(0.9, 0.9, 0.92, 1), "text": Color(0.1, 0.1, 0.15, 1), "accent": Color(0.1, 0.3, 0.7, 1), "panel": Color(0.82, 0.82, 0.85, 1)},
	{"name": "Sépia", "bg": Color(0.25, 0.2, 0.15, 1), "text": Color(0.9, 0.85, 0.75, 1), "accent": Color(0.8, 0.6, 0.2, 1), "panel": Color(0.2, 0.16, 0.12, 1)},
]
var unlocked_cars: Array = ["urbana_110", "strada_rs", "veloce_gt"]  # 3 starter cars

const SAVE_PATH := "user://records.json"
const SETUP_PATH := "user://setups.json"
const OPTIONS_PATH := "user://options.json"
const PROGRESS_PATH := "user://progress.json"

# Car unlock prices
const CAR_PRICES: Dictionary = {
	"urbana_110": 0,       # free starter
	"strada_rs": 0,        # free starter
	"veloce_gt": 0,        # free starter
	"furio_500": 5000,
	"apex_proto": 12000,
	"nemesis_gt3": 8000,
	"vortex_rs": 15000,
	"turismo_ev": 25000,
}

# Credits earned per position
const RACE_REWARDS: Array[int] = [3000, 2000, 1500, 1000, 800, 600, 400, 200]

func _ready() -> void:
	_load_records()
	_load_setups()
	_load_options()
	_load_progress()
	apply_theme()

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

func save_car_setup(car_name: String, setup: Dictionary) -> void:
	garage_setups[car_name] = setup
	_save_setups()

func get_car_setup(car_name: String) -> Dictionary:
	return garage_setups.get(car_name, {})

func _save_setups() -> void:
	var file := FileAccess.open(SETUP_PATH, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(garage_setups))

func _load_setups() -> void:
	if not FileAccess.file_exists(SETUP_PATH):
		return
	var file := FileAccess.open(SETUP_PATH, FileAccess.READ)
	if not file:
		return
	var json := JSON.new()
	if json.parse(file.get_as_text()) == OK:
		garage_setups = json.data

func earn_credits(amount: int) -> void:
	credits += amount
	_save_progress()

func try_unlock_car(car_name: String) -> bool:
	var filename: String = car_name.to_lower().replace(" ", "_")
	if filename in unlocked_cars:
		return true  # already unlocked
	var price: int = CAR_PRICES.get(filename, 99999)
	if credits >= price:
		credits -= price
		unlocked_cars.append(filename)
		_save_progress()
		return true
	return false

func is_car_unlocked(car_name: String) -> bool:
	var filename: String = car_name.to_lower().replace(" ", "_")
	return filename in unlocked_cars

func get_car_price(car_name: String) -> int:
	var filename: String = car_name.to_lower().replace(" ", "_")
	return CAR_PRICES.get(filename, 0)

func _save_progress() -> void:
	var data := {"credits": credits, "unlocked": unlocked_cars}
	var file := FileAccess.open(PROGRESS_PATH, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(data))

func _load_progress() -> void:
	if not FileAccess.file_exists(PROGRESS_PATH):
		return
	var file := FileAccess.open(PROGRESS_PATH, FileAccess.READ)
	if not file:
		return
	var json := JSON.new()
	if json.parse(file.get_as_text()) == OK:
		var data: Dictionary = json.data
		credits = int(data.get("credits", 0))
		var loaded: Array = data.get("unlocked", [])
		for car in loaded:
			if car not in unlocked_cars:
				unlocked_cars.append(car)

func apply_font_size() -> void:
	var scale: float = FONT_SCALES[clampi(font_size_index, 0, FONT_SCALES.size() - 1)]
	# Set default font size on the root viewport
	var base: int = int(16 * scale)
	get_tree().root.add_theme_font_size_override("font_size", base)

func apply_theme() -> void:
	var t: Dictionary = THEMES[clampi(theme_index, 0, THEMES.size() - 1)]
	# Store for scripts to read
	set_meta("theme_bg", t["bg"])
	set_meta("theme_text", t["text"])
	set_meta("theme_accent", t["accent"])
	set_meta("theme_panel", t["panel"])

func get_theme_color(key: String) -> Color:
	if has_meta("theme_" + key):
		return get_meta("theme_" + key)
	return Color.WHITE if key == "text" else Color(0.1, 0.1, 0.1, 1)

func save_options() -> void:
	var data := {
		"volume": master_volume, "fullscreen": fullscreen,
		"font_size": font_size_index, "theme": theme_index
	}
	var file := FileAccess.open(OPTIONS_PATH, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(data))

func _load_options() -> void:
	if not FileAccess.file_exists(OPTIONS_PATH):
		return
	var file := FileAccess.open(OPTIONS_PATH, FileAccess.READ)
	if not file:
		return
	var json := JSON.new()
	if json.parse(file.get_as_text()) == OK:
		var data: Dictionary = json.data
		master_volume = data.get("volume", 1.0)
		fullscreen = data.get("fullscreen", false)
		font_size_index = int(data.get("font_size", 2))
		theme_index = int(data.get("theme", 0))
		# Apply
		AudioServer.set_bus_volume_db(0, linear_to_db(master_volume))
		if fullscreen:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)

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
