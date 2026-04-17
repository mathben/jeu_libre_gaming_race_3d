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
const LeaderboardScene = preload("res://src/ui/leaderboard.gd")
const PositionDisplayScene = preload("res://src/ui/position_display.gd")
const ExhaustScene = preload("res://src/vehicles/exhaust_particles.gd")
const HeadlightsScene = preload("res://src/vehicles/headlights.gd")
const ModelLoaderScene = preload("res://src/vehicles/model_loader.gd")
const DustScene = preload("res://src/vehicles/dust_particles.gd")
const SkySetupScript = preload("res://src/tracks/sky_setup.gd")
const CheckpointArrowScene = preload("res://src/ui/checkpoint_arrow.gd")
const CollisionEffectScene = preload("res://src/vehicles/collision_effect.gd")
const RaceBannerScene = preload("res://src/ui/race_banner.gd")
const SpeedTrapScene = preload("res://src/ui/speed_trap.gd")
const LapTimesScene = preload("res://src/ui/lap_times_display.gd")
const WeatherScene = preload("res://src/weather/weather_system.gd")
const TrackLimitsScene = preload("res://src/tracks/track_limits.gd")
const GearDisplayScene = preload("res://src/ui/gear_display.gd")
const NitroBarScene = preload("res://src/ui/nitro_bar.gd")
const VideoRecorderScene = preload("res://src/ui/video_recorder.gd")
const ControlsHelpScene = preload("res://src/ui/controls_help.gd")
const GhostRecorderScene = preload("res://src/vehicles/ghost_recorder.gd")
const DamageSystemScene = preload("res://src/vehicles/damage_system.gd")
const DamageBarScene = preload("res://src/ui/damage_bar.gd")
const PitStopScene = preload("res://src/tracks/pit_stop.gd")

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
var _lap_display: Node = null
var _ghost: Node = null
var _best_lap_time: float = -1.0
var _damage_system: Node = null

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

	# Setup proper sky (replaces per-track Environment)
	var sky_node := Node.new()
	sky_node.set_script(SkySetupScript)
	add_child(sky_node)
	sky_node.setup_sky(self)

	# Apply selected car config
	if GameState.selected_car_config:
		var controller := vehicle.get_node("Controller") as VehicleController
		if controller:
			controller.config = GameState.selected_car_config
			controller._apply_config()

	# Apply lap count
	checkpoint_system.total_laps = GameState.num_laps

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

	# Rearview mirror disabled — SubViewport crashes Vulkan on Intel iGPU
	# TODO: re-enable on dedicated GPUs

	# Checkpoint direction arrow
	var arrow := Control.new()
	arrow.set_script(CheckpointArrowScene)
	arrow.vehicle_body = vehicle
	arrow.checkpoint_system = checkpoint_system
	arrow.position = Vector2(940, 115)
	minimap_layer.add_child(arrow)

	# Race banners (wrong way, new lap, final lap)
	var banner_layer := CanvasLayer.new()
	add_child(banner_layer)
	var banner := Control.new()
	banner.set_script(RaceBannerScene)
	banner.vehicle_body = vehicle
	banner.checkpoint_system = checkpoint_system
	banner_layer.add_child(banner)

	# Speed trap (below minimap)
	var trap := Control.new()
	trap.set_script(SpeedTrapScene)
	trap.vehicle_body = vehicle
	trap.position = Vector2(20, 180)
	minimap_layer.add_child(trap)

	# Lap times list (left side under speed trap)
	_lap_display = Control.new()
	_lap_display.set_script(LapTimesScene)
	_lap_display.checkpoint_system = checkpoint_system
	_lap_display.position = Vector2(20, 220)
	minimap_layer.add_child(_lap_display)

	# Connect lap tracking
	checkpoint_system.lap_completed.connect(_on_lap_completed)
	checkpoint_system.race_finished.connect(_on_race_finished)

	# Audio
	var engine_snd := $EngineSound
	if engine_snd:
		engine_snd.vehicle_body = vehicle
		if GameState.selected_car_config and "display_name" in GameState.selected_car_config:
			engine_snd.set_engine_type(GameState.selected_car_config.display_name)
	var tire_snd := $TireScreech
	if tire_snd:
		tire_snd.vehicle_body = vehicle
	var wind_snd := $WindSound
	if wind_snd:
		wind_snd.vehicle_body = vehicle
	var col_snd := $CollisionSound
	if col_snd:
		col_snd.vehicle_body = vehicle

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

	# .glb model loader disabled — causes is_inside_tree errors
	# TODO: fix model_loader to not break wheel nodes
	#var loader := Node.new()
	#loader.set_script(ModelLoaderScene)
	#loader.vehicle_body = vehicle
	#add_child(loader)

	# Headlights
	var lights := Node3D.new()
	lights.set_script(HeadlightsScene)
	vehicle.add_child(lights)

	# Dust particles (off-track)
	var dust := Node3D.new()
	dust.set_script(DustScene)
	dust.vehicle_body = vehicle
	add_child(dust)

	# Collision sparks
	var col_fx := Node.new()
	col_fx.set_script(CollisionEffectScene)
	col_fx.vehicle_body = vehicle
	add_child(col_fx)

	# Ghost recorder
	_ghost = Node.new()
	_ghost.set_script(GhostRecorderScene)
	_ghost.vehicle_body = vehicle
	add_child(_ghost)

	# Damage system
	_damage_system = Node.new()
	_damage_system.set_script(DamageSystemScene)
	_damage_system.vehicle_body = vehicle
	add_child(_damage_system)

	# Pit stop (placed near start line on oval track)
	var pit := Node3D.new()
	pit.set_script(PitStopScene)
	add_child(pit)
	pit.call_deferred("setup", Vector3(-12, 0, -10))

	# Weather (F5 to toggle rain)
	var weather := Node3D.new()
	weather.set_script(WeatherScene)
	weather.vehicle_body = vehicle
	add_child(weather)

	# Track limits penalty
	var limits := Node.new()
	limits.set_script(TrackLimitsScene)
	limits.vehicle_body = vehicle
	add_child(limits)

	# Large gear display (bottom center)
	var gear_disp := Control.new()
	gear_disp.set_script(GearDisplayScene)
	gear_disp.vehicle_body = vehicle
	gear_disp.position = Vector2(920, 950)
	minimap_layer.add_child(gear_disp)

	# Damage bar (above nitro)
	var dmg_bar := Control.new()
	dmg_bar.set_script(DamageBarScene)
	dmg_bar.damage_system = _damage_system
	dmg_bar.position = Vector2(30, 540)
	minimap_layer.add_child(dmg_bar)

	# Nitro bar (above speedometer)
	var nitro := Control.new()
	nitro.set_script(NitroBarScene)
	var ctrl := vehicle.get_node_or_null("Controller")
	if ctrl:
		nitro.vehicle_controller = ctrl
	nitro.position = Vector2(30, 570)
	minimap_layer.add_child(nitro)

	# Track all cars for position
	var all_cars: Array = [vehicle]

	# AI opponents disabled — causes is_inside_tree flood
	# TODO: fix IA VehicleBody lifecycle
	if false and GameState.game_mode == 0:
		_ai_spawner = Node.new()
		_ai_spawner.set_script(AISpawnerScript)
		add_child(_ai_spawner)
		var car_scene: PackedScene = load("res://src/vehicles/vehicle_controller.tscn")
		var ai_cars: Array = _ai_spawner.spawn_opponents(self, car_scene)
		all_cars.append_array(ai_cars)

	# Register cars for position display
	pos_display.register_cars(all_cars)

	# Leaderboard (right side)
	var lb := Control.new()
	lb.set_script(LeaderboardScene)
	lb.player_body = vehicle
	lb.position = Vector2(1550, 100)
	minimap_layer.add_child(lb)
	lb.register_cars(all_cars)

	# Controls help overlay (H or F1)
	var help_layer := CanvasLayer.new()
	help_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(help_layer)
	var help := Control.new()
	help.set_script(ControlsHelpScene)
	help_layer.add_child(help)

	# Video recorder (F8 or 8 to start/stop)
	var recorder := CanvasLayer.new()
	recorder.set_script(VideoRecorderScene)
	add_child(recorder)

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
	# Start ghost recording
	if _ghost:
		_ghost.start_recording()
	# Start AI drivers
	if _ai_spawner and _ai_spawner.has_method("start_all_ai"):
		_ai_spawner.start_all_ai()

func _on_lap_completed(lap_number: int, lap_time: float) -> void:
	_lap_times.append(lap_time)
	if _lap_display and _lap_display.has_method("add_lap"):
		_lap_display.add_lap(lap_number, lap_time)

	# Ghost: save if best lap, then start recording next
	if _ghost:
		_ghost.stop_recording()
		if _best_lap_time < 0 or lap_time < _best_lap_time:
			_best_lap_time = lap_time
			_ghost.save_as_ghost()
			_ghost.start_playback()
		_ghost.start_recording()

	var was_best: bool = GameState.get_track_record(GameState.selected_track) < 0 or lap_time < GameState.get_track_record(GameState.selected_track)
	GameState.save_lap_record(GameState.selected_track, lap_time)
	if was_best and lap_number > 1:
		_show_notification("MEILLEUR TOUR!", Color.GREEN)
	elif lap_number > 0:
		var mins: int = int(lap_time) / 60
		var secs: float = fmod(lap_time, 60.0)
		_show_notification("Tour %d: %d:%06.3f" % [lap_number, mins, secs], Color.WHITE)

func _show_notification(text: String, color: Color) -> void:
	var notif := Label.new()
	notif.text = text
	notif.add_theme_font_size_override("font_size", 36)
	notif.add_theme_color_override("font_color", color)
	notif.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	notif.add_theme_constant_override("shadow_offset_x", 2)
	notif.add_theme_constant_override("shadow_offset_y", 2)
	notif.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	notif.set_anchors_preset(Control.PRESET_CENTER_TOP)
	notif.position.y = 80

	var layer := CanvasLayer.new()
	layer.add_child(notif)
	add_child(layer)

	# Fade out after 2 seconds
	var tween := create_tween()
	tween.tween_interval(1.5)
	tween.tween_property(notif, "modulate:a", 0.0, 0.5)
	tween.tween_callback(layer.queue_free)

func _on_race_finished(total_time: float) -> void:
	GameState.race_active = false

	# Earn credits based on position (simplified: 1st place for now)
	var reward: int = GameState.RACE_REWARDS[0] if GameState.RACE_REWARDS.size() > 0 else 1000
	GameState.earn_credits(reward)
	_show_notification("+%d $ crédits!" % reward, Color.GOLD)

	# Championship: award points and advance
	if GameState.game_mode == 2:
		_award_championship_points()
		GameState.championship_track_index += 1
		# Show standings after short delay
		await get_tree().create_timer(2.0).timeout
		get_tree().change_scene_to_file("res://src/ui/championship_standings.tscn")
		return

	var results := CanvasLayer.new()
	results.set_script(RaceResultsScene)
	add_child(results)
	var dmg: float = _damage_system.get_damage_percent() if _damage_system and _damage_system.has_method("get_damage_percent") else 0.0
	results.set_extra_stats(0.0, dmg)
	results.show_results(_lap_times, checkpoint_system.best_lap_time, total_time)

func _award_championship_points() -> void:
	# Points: 1st=25, 2nd=18, 3rd=15, 4th=12
	var pts: Array[int] = [25, 18, 15, 12, 10, 8, 6, 4]
	# Simple: player gets points based on random position (we don't have real position tracking yet)
	# Award player 1st place points for now — proper tracking needs position_display data
	if "player" in GameState.championship_points:
		GameState.championship_points["player"] += pts[0]
	# AI gets random lower positions
	var ai_positions: Array[int] = [1, 2, 3]
	ai_positions.shuffle()
	var ai_names: Array[String] = ["AI Strada", "AI Veloce", "AI Furio"]
	for i in range(ai_names.size()):
		var name: String = ai_names[i]
		if name in GameState.championship_points and ai_positions[i] < pts.size():
			GameState.championship_points[name] += pts[ai_positions[i]]

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("camera_toggle"):
		_use_chase_cam = not _use_chase_cam
		chase_cam.current = _use_chase_cam
		hood_cam.current = not _use_chase_cam

	# Reset car to track (X key) — when stuck or flipped
	if event is InputEventKey and event.pressed and event.keycode == KEY_X:
		_reset_car()

func _reset_car() -> void:
	if not vehicle:
		return
	# Find nearest checkpoint position to respawn at
	var cp_positions: PackedVector3Array = PackedVector3Array([
		Vector3(0, 0.8, 0), Vector3(50, 0.8, 150),
		Vector3(100, 0.8, 0), Vector3(50, 0.8, -150),
	])
	var car_pos: Vector3 = vehicle.global_position
	var best_dist: float = 999999.0
	var best_pos: Vector3 = Vector3(0, 0.8, -10)
	for pos in cp_positions:
		var d: float = car_pos.distance_to(pos)
		if d < best_dist:
			best_dist = d
			best_pos = pos

	vehicle.global_position = best_pos
	vehicle.global_rotation = Vector3.ZERO
	vehicle.set_linear_velocity(Vector3.ZERO)
	vehicle.set_angular_velocity(Vector3.ZERO)
	_show_notification("RESET", Color.YELLOW)
