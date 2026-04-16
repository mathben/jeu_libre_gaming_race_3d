extends Control

## Shows race position (1st, 2nd, 3rd, 4th) based on distance along track.

var player_body: VehicleBody
var _all_cars: Array = []
var _label: Label

# Oval track waypoints for position calculation
var _waypoints: PackedVector3Array = PackedVector3Array([
	Vector3(0, 0, -50), Vector3(0, 0, 50), Vector3(0, 0, 120),
	Vector3(20, 0, 145), Vector3(50, 0, 155), Vector3(80, 0, 145),
	Vector3(100, 0, 120), Vector3(100, 0, 50), Vector3(100, 0, -50),
	Vector3(100, 0, -120), Vector3(80, 0, -145), Vector3(50, 0, -155),
	Vector3(20, 0, -145), Vector3(0, 0, -120),
])

func _ready() -> void:
	_label = Label.new()
	_label.add_theme_font_size_override("font_size", 48)
	_label.add_theme_color_override("font_color", Color.WHITE)
	_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	_label.add_theme_constant_override("shadow_offset_x", 2)
	_label.add_theme_constant_override("shadow_offset_y", 2)
	add_child(_label)

func register_cars(cars: Array) -> void:
	_all_cars = cars

func _process(_delta: float) -> void:
	if _all_cars.is_empty() or not player_body:
		return

	# Calculate progress for each car
	var progress_list: Array = []
	for car in _all_cars:
		if car and is_instance_valid(car) and car.is_inside_tree():
			var prog: float = _calc_progress(car.global_position)
			progress_list.append({"car": car, "progress": prog})

	# Sort by progress (higher = further ahead)
	progress_list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["progress"] > b["progress"])

	# Find player position
	var pos: int = 1
	for i in range(progress_list.size()):
		if progress_list[i]["car"] == player_body:
			pos = i + 1
			break

	var suffix: String = "er" if pos == 1 else "e"
	_label.text = "%d%s/%d" % [pos, suffix, progress_list.size()]

func _calc_progress(car_pos: Vector3) -> float:
	# Find closest waypoint and interpolate
	var best_dist: float = 999999.0
	var best_idx: int = 0
	for i in range(_waypoints.size()):
		var d: float = car_pos.distance_to(_waypoints[i])
		if d < best_dist:
			best_dist = d
			best_idx = i
	return float(best_idx)
