extends Control

## Scrolling list of completed lap times.

var checkpoint_system: CheckpointSystem
var _label: Label
var _lap_times: Array = []
var _best_time: float = -1.0

func _ready() -> void:
	_label = Label.new()
	_label.add_theme_font_size_override("font_size", 13)
	_label.add_theme_color_override("font_color", Color(0.7, 0.7, 0.8))
	add_child(_label)

func add_lap(lap_num: int, lap_time: float) -> void:
	_lap_times.append({"lap": lap_num, "time": lap_time})
	if _best_time < 0 or lap_time < _best_time:
		_best_time = lap_time

func _process(_delta: float) -> void:
	if _lap_times.is_empty():
		_label.text = ""
		return

	var text: String = "--- Tours ---\n"
	for entry in _lap_times:
		var mins: int = int(entry["time"]) / 60
		var secs: float = fmod(entry["time"], 60.0)
		var time_str: String = "%d:%06.3f" % [mins, secs]
		if entry["time"] == _best_time:
			text += "T%d  %s *\n" % [entry["lap"], time_str]
		else:
			text += "T%d  %s\n" % [entry["lap"], time_str]
	_label.text = text
