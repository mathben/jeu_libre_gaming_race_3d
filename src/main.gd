extends Node3D

## Race scene root. Wires up vehicle, track, HUD, camera, countdown, pause.

const CountdownScene = preload("res://src/ui/countdown.gd")
const PauseMenuScene = preload("res://src/ui/pause_menu.gd")
const RaceResultsScene = preload("res://src/ui/race_results.gd")
const MinimapScene = preload("res://src/ui/minimap.gd")
const SkidMarksScene = preload("res://src/vehicles/skid_marks.gd")
const AISpawnerScript = preload("res://src/ai/ai_spawner.gd")
const SpeedometerScene = preload("res://src/ui/speedometer.gd")
const RearviewScene = preload("res://src/ui/rearview_mirror.gd")
const PositionDisplayScene = preload("res://src/ui/position_display.gd")
const ExhaustScene = preload("res://src/vehicles/exhaust_particles.gd")
const HeadlightsScene = preload("res://src/vehicles/headlights.gd")

@onready var vehicle: VehicleBody = $VehicleBody
@onready var hud: RaceHUD = $HUD
@onready var checkpoint_system: CheckpointSystem = $VehicleBody/CheckpointSystem
@onready var chase_cam: ChaseCamera = $ChaseCamera
@onready var hood_cam: HoodCamera = $HoodCamera

var _use_chase_cam: bool = true
var _race_active: bool = false
var _countdown: Node
var _lap_times: Array = []
var _ai_spawner: Node = null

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

	# Apply selected car config
	if GameState.selected_car_config:
		var controller := vehicle.get_node("Controller") as VehicleController
		if controller:
			controller.config = GameState.selected_car_config
			controller._apply_config()

	hud.setup(vehicle, checkpoint_system)

	# Minimap (top-left)
	var minimap_layer := CanvasLayer.new()
	add_child(minimap_layer)
	var minimap := Control.new()
	minimap.set_script(MinimapScene)
	minimap.vehicle_body = vehicle
	minimap.position = Vector2(20, 20)
	minimap_layer.add_child(minimap)

	# Speedometer (bottom-left)
	var speedo := Control.new()
	speedo.set_script(SpeedometerScene)
	speedo.vehicle_body = vehicle
	speedo.position = Vector2(30, 600)
	minimap_layer.add_child(speedo)

	# Position display (top-right)
	var pos_display := Control.new()
	pos_display.set_script(PositionDisplayScene)
	pos_display.player_body = vehicle
	pos_display.position = Vector2(1750, 20)
	minimap_layer.add_child(pos_display)

	# Rearview mirror (top-center)
	var rearview := Control.new()
	rearview.set_script(RearviewScene)
	rearview.vehicle_body = vehicle
	rearview.position = Vector2(800, 10)
	minimap_layer.add_child(rearview)

	# Connect lap tracking
	checkpoint_system.lap_completed.connect(_on_lap_completed)
	checkpoint_system.race_finished.connect(_on_race_finished)

	# Audio
	var engine_snd := $EngineSound
	if engine_snd:
		engine_snd.vehicle_body = vehicle
	var tire_snd := $TireScreech
	if tire_snd:
		tire_snd.vehicle_body = vehicle

	# Telemetry
	var telemetry := $Telemetry as TelemetryOverlay
	if telemetry:
		telemetry.vehicle_body = vehicle

	# Pause menu
	var pause := CanvasLayer.new()
	pause.set_script(PauseMenuScene)
	pause.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(pause)

	# Skid marks
	var skids := Node3D.new()
	skids.set_script(SkidMarksScene)
	skids.vehicle_body = vehicle
	add_child(skids)

	# Exhaust particles
	var exhaust := GPUParticles3D.new()
	exhaust.set_script(ExhaustScene)
	vehicle.add_child(exhaust)

	# Headlights
	var lights := Node3D.new()
	lights.set_script(HeadlightsScene)
	vehicle.add_child(lights)

	# Track all cars for position
	var all_cars: Array = [vehicle]

	# AI opponents (oval track only)
	if not GameState.selected_track or GameState.selected_track == "res://src/tracks/test_track.tscn":
		_ai_spawner = Node.new()
		_ai_spawner.set_script(AISpawnerScript)
		add_child(_ai_spawner)
		var car_scene: PackedScene = load("res://src/vehicles/vehicle_controller.tscn")
		var ai_cars: Array = _ai_spawner.spawn_opponents(self, car_scene)
		all_cars.append_array(ai_cars)

	# Register cars for position display
	pos_display.register_cars(all_cars)

	chase_cam.current = true
	hood_cam.current = false

	# Countdown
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
	# Start AI drivers
	if _ai_spawner and _ai_spawner.has_method("start_all_ai"):
		_ai_spawner.start_all_ai()

func _on_lap_completed(lap_number: int, lap_time: float) -> void:
	_lap_times.append(lap_time)
	GameState.save_lap_record(GameState.selected_track, lap_time)

func _on_race_finished(total_time: float) -> void:
	GameState.race_active = false
	var results := CanvasLayer.new()
	results.set_script(RaceResultsScene)
	add_child(results)
	results.show_results(_lap_times, checkpoint_system.best_lap_time, total_time)

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("camera_toggle"):
		_use_chase_cam = not _use_chase_cam
		chase_cam.current = _use_chase_cam
		hood_cam.current = not _use_chase_cam
