extends Node3D

## Race scene root. Wires up vehicle, track, HUD, camera, countdown.

const CountdownScene = preload("res://src/ui/countdown.gd")
const EngineSoundScene = preload("res://src/audio/engine_sound.gd")

@onready var vehicle: VehicleBody = $VehicleBody
@onready var hud: RaceHUD = $HUD
@onready var checkpoint_system: CheckpointSystem = $VehicleBody/CheckpointSystem
@onready var chase_cam: ChaseCamera = $ChaseCamera
@onready var hood_cam: HoodCamera = $HoodCamera

var _use_chase_cam: bool = true
var _race_active: bool = false
var _countdown: Node

func _ready() -> void:
	# Load selected track (replace default if different)
	if GameState.selected_track and GameState.selected_track != "res://src/tracks/test_track.tscn":
		var old_track := $TestTrack
		if old_track:
			old_track.queue_free()
		var track_scene: PackedScene = load(GameState.selected_track)
		if track_scene:
			var track := track_scene.instantiate()
			track.name = "Track"
			add_child(track)
			move_child(track, 0)

	# Apply selected car config if available
	if GameState.selected_car_config:
		var controller := vehicle.get_node("Controller") as VehicleController
		if controller:
			controller.config = GameState.selected_car_config
			controller._apply_config()

	hud.setup(vehicle, checkpoint_system)

	var telemetry := $Telemetry as TelemetryOverlay
	if telemetry:
		telemetry.vehicle_body = vehicle

	var engine_snd := $EngineSound
	if engine_snd:
		engine_snd.vehicle_body = vehicle

	var tire_snd := $TireScreech
	if tire_snd:
		tire_snd.vehicle_body = vehicle

	chase_cam.current = true
	hood_cam.current = false

	# Block input during countdown (don't freeze — suspension needs to settle)
	_race_active = false
	GameState.race_active = false
	var cd_node := CanvasLayer.new()
	cd_node.set_script(CountdownScene)
	_countdown = cd_node
	add_child(_countdown)
	_countdown.countdown_finished.connect(_on_go)
	_countdown.start()

func _on_go() -> void:
	_race_active = true
	GameState.race_active = true
	checkpoint_system.race_start()

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("camera_toggle"):
		_use_chase_cam = not _use_chase_cam
		chase_cam.current = _use_chase_cam
		hood_cam.current = not _use_chase_cam

	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		get_tree().change_scene_to_file("res://src/ui/main_menu.tscn")
