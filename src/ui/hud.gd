class_name RaceHUD
extends CanvasLayer

## Displays speed, RPM, gear, lap time during race.

@onready var speed_label: Label = %SpeedLabel
@onready var rpm_label: Label = %RPMLabel
@onready var gear_label: Label = %GearLabel
@onready var lap_label: Label = %LapLabel
@onready var time_label: Label = %TimeLabel
@onready var best_time_label: Label = %BestTimeLabel
@onready var rpm_bar: ProgressBar = %RPMBar

var vehicle_body: VehicleBody
var checkpoint_system: CheckpointSystem

func setup(vehicle: VehicleBody, checkpoints: CheckpointSystem) -> void:
	vehicle_body = vehicle
	checkpoint_system = checkpoints

func _process(_delta: float) -> void:
	if not vehicle_body:
		return

	# Speed (km/h)
	var speed := vehicle_body.get_speed_kmh()
	speed_label.text = "%d" % int(speed)

	# RPM
	var rpm := vehicle_body.get_engine_rpm()
	rpm_label.text = "%d" % int(rpm)
	rpm_bar.value = rpm
	rpm_bar.max_value = 7000.0

	# Gear with RPM color
	var gear := vehicle_body.get_current_gear()
	match gear:
		0: gear_label.text = "R"
		_: gear_label.text = str(gear)

	# Color: green → yellow → red based on RPM
	var rpm_ratio: float = rpm / 8000.0
	if rpm_ratio > 0.85:
		gear_label.add_theme_color_override("font_color", Color.RED)
		rpm_bar.modulate = Color.RED
	elif rpm_ratio > 0.6:
		gear_label.add_theme_color_override("font_color", Color.YELLOW)
		rpm_bar.modulate = Color.YELLOW
	else:
		gear_label.add_theme_color_override("font_color", Color.WHITE)
		rpm_bar.modulate = Color.GREEN

	# Timing
	if checkpoint_system:
		if checkpoint_system.is_finished:
			lap_label.text = "FINISHED!"
			time_label.text = _format_time(checkpoint_system.best_lap_time)
			best_time_label.text = "BEST: %s  [ESC] Menu" % _format_time(checkpoint_system.best_lap_time)
		else:
			var mode_prefix: String = "TT " if GameState.game_mode == 1 else ""
			lap_label.text = "%sLAP %d/%d" % [mode_prefix, checkpoint_system.current_lap + 1, checkpoint_system.total_laps]
			time_label.text = _format_time(checkpoint_system.get_current_time())
			if checkpoint_system.best_lap_time > 0:
				best_time_label.text = "BEST: %s" % _format_time(checkpoint_system.best_lap_time)
				# Delta time indicator
				var current: float = checkpoint_system.get_current_time()
				var delta_t: float = current - checkpoint_system.best_lap_time
				if checkpoint_system.current_lap > 0:
					if delta_t < 0:
						best_time_label.add_theme_color_override("font_color", Color.GREEN)
					else:
						best_time_label.add_theme_color_override("font_color", Color.RED)
			else:
				best_time_label.text = "BEST: --:--.---"
				best_time_label.add_theme_color_override("font_color", Color.WHITE)

func _format_time(seconds: float) -> String:
	var mins := int(seconds) / 60
	var secs := fmod(seconds, 60.0)
	return "%d:%06.3f" % [mins, secs]
