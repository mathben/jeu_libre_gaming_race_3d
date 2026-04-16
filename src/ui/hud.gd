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

	# Gear
	var gear := vehicle_body.get_current_gear()
	match gear:
		0: gear_label.text = "R"
		_: gear_label.text = str(gear)

	# Timing
	if checkpoint_system:
		if checkpoint_system.is_finished:
			lap_label.text = "FINISHED!"
			time_label.text = _format_time(checkpoint_system.best_lap_time)
			best_time_label.text = "BEST: %s  [ESC] Menu" % _format_time(checkpoint_system.best_lap_time)
		else:
			lap_label.text = "LAP %d/%d" % [checkpoint_system.current_lap + 1, checkpoint_system.total_laps]
			time_label.text = _format_time(checkpoint_system.get_current_time())
			if checkpoint_system.best_lap_time > 0:
				best_time_label.text = "BEST: %s" % _format_time(checkpoint_system.best_lap_time)
			else:
				best_time_label.text = "BEST: --:--.---"

func _format_time(seconds: float) -> String:
	var mins := int(seconds) / 60
	var secs := fmod(seconds, 60.0)
	return "%d:%06.3f" % [mins, secs]
