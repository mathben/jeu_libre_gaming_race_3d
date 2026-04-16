extends Node3D

## Race scene root. Wires up vehicle, track, HUD, camera.

@onready var vehicle: VehicleBody = $VehicleBody
@onready var hud: RaceHUD = $HUD
@onready var checkpoint_system: CheckpointSystem = $VehicleBody/CheckpointSystem
@onready var chase_cam: ChaseCamera = $ChaseCamera
@onready var hood_cam: HoodCamera = $HoodCamera

var _use_chase_cam: bool = true

func _ready() -> void:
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

	chase_cam.current = true
	hood_cam.current = false
	checkpoint_system.race_start()

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("camera_toggle"):
		_use_chase_cam = not _use_chase_cam
		chase_cam.current = _use_chase_cam
		hood_cam.current = not _use_chase_cam
