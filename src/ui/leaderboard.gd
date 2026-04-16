extends Control

## Live race leaderboard showing all car positions.

var player_body: VehicleBody
var _all_cars: Array = []
var _label: Label

var _waypoints: PackedVector3Array = PackedVector3Array([
	Vector3(0, 0, -50), Vector3(0, 0, 50), Vector3(0, 0, 120),
	Vector3(20, 0, 145), Vector3(50, 0, 155), Vector3(80, 0, 145),
	Vector3(100, 0, 120), Vector3(100, 0, 50), Vector3(100, 0, -50),
	Vector3(100, 0, -120), Vector3(80, 0, -145), Vector3(50, 0, -155),
	Vector3(20, 0, -145), Vector3(0, 0, -120),
])

func _ready() -> void:
	_label = Label.new()
	_label.add_theme_font_size_override("font_size", 14)
	add_child(_label)

func register_cars(cars: Array) -> void:
	_all_cars = cars

func _process(_delta: float) -> void:
	if _all_cars.is_empty():
		_label.text = ""
		return

	var entries: Array = []
	for car in _all_cars:
		if not is_instance_valid(car) or not car.is_inside_tree():
			continue
		var prog: float = _calc_progress(car.global_position)
		var spd: float = car.get_speed_kmh()
		var name: String = car.name
		var is_player: bool = (car == player_body)
		entries.append({"name": name, "progress": prog, "speed": spd, "player": is_player})

	entries.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["progress"] > b["progress"])

	var text: String = ""
	for i in range(entries.size()):
		var e: Dictionary = entries[i]
		var pos_str: String = "%d." % (i + 1)
		var spd_str: String = "%d km/h" % int(e["speed"])
		var name_str: String = e["name"]
		if name_str.length() > 12:
			name_str = name_str.substr(0, 12)

		if e["player"]:
			text += "[color=yellow]%s %-12s %s[/color]\n" % [pos_str, name_str, spd_str]
		else:
			text += "%s %-12s %s\n" % [pos_str, name_str, spd_str]

	# Use RichTextLabel would be better but Label is simpler
	_label.text = text

func _calc_progress(car_pos: Vector3) -> float:
	var best_dist: float = 999999.0
	var best_idx: int = 0
	for i in range(_waypoints.size()):
		var d: float = car_pos.distance_to(_waypoints[i])
		if d < best_dist:
			best_dist = d
			best_idx = i
	return float(best_idx)
