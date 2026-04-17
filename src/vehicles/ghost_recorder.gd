extends Node

## Records player position each frame, replays as ghost car.

var vehicle_body: VehicleBody
var _recording: bool = false
var _playing: bool = false

# Current lap recording
var _current_frames: Array = []  # [{pos: Vector3, rot: Vector3, time: float}]
var _record_timer: float = 0.0

# Best lap ghost data
var _ghost_frames: Array = []
var _ghost_car: CSGBox3D
var _ghost_cabin: CSGBox3D
var _playback_time: float = 0.0
var _ghost_visible: bool = false

func _ready() -> void:
	# Create ghost car mesh (transparent)
	_ghost_car = CSGBox3D.new()
	_ghost_car.size = Vector3(1.8, 0.35, 4.2)
	var ghost_mat := StandardMaterial3D.new()
	ghost_mat.albedo_color = Color(0.3, 0.8, 1.0, 0.3)
	ghost_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ghost_car.material = ghost_mat
	_ghost_car.visible = false
	get_tree().current_scene.call_deferred("add_child", _ghost_car)

	_ghost_cabin = CSGBox3D.new()
	_ghost_cabin.size = Vector3(1.5, 0.35, 1.8)
	var cabin_mat := StandardMaterial3D.new()
	cabin_mat.albedo_color = Color(0.2, 0.5, 0.8, 0.2)
	cabin_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ghost_cabin.material = cabin_mat
	_ghost_cabin.visible = false
	get_tree().current_scene.call_deferred("add_child", _ghost_cabin)

func start_recording() -> void:
	_current_frames.clear()
	_record_timer = 0.0
	_recording = true

func stop_recording() -> void:
	_recording = false

func save_as_ghost() -> void:
	# Only save if better than current ghost (or no ghost yet)
	if _current_frames.size() > 10:
		_ghost_frames = _current_frames.duplicate()
		_ghost_visible = true

func start_playback() -> void:
	if _ghost_frames.is_empty():
		return
	_playback_time = 0.0
	_playing = true
	_ghost_car.visible = true
	_ghost_cabin.visible = true

func _physics_process(delta: float) -> void:
	if not vehicle_body or not vehicle_body.is_inside_tree():
		return

	# Record
	if _recording:
		_record_timer += delta
		# Record every 2nd frame to save memory
		if Engine.get_physics_frames() % 2 == 0:
			_current_frames.append({
				"pos": vehicle_body.global_position,
				"rot": vehicle_body.global_rotation,
				"time": _record_timer
			})

	# Playback
	if _playing and not _ghost_frames.is_empty():
		_playback_time += delta

		# Loop ghost
		var last_time: float = _ghost_frames[-1]["time"]
		if _playback_time > last_time:
			_playback_time = 0.0

		# Find frame by time
		var frame: Dictionary = _ghost_frames[0]
		for f in _ghost_frames:
			if f["time"] <= _playback_time:
				frame = f
			else:
				break

		if _ghost_car.is_inside_tree():
			_ghost_car.global_position = frame["pos"] + Vector3(0, 0.15, 0)
			_ghost_car.global_rotation = frame["rot"]
		if _ghost_cabin.is_inside_tree():
			_ghost_cabin.global_position = frame["pos"] + Vector3(0, 0.45, -0.3)
			_ghost_cabin.global_rotation = frame["rot"]
