extends Node

## Tracks vehicle damage from collisions. Reduces performance.

var vehicle_body: VehicleBody
var damage: float = 0.0          # 0-100%
var _last_speed: float = 0.0
var _cooldown: float = 0.0
var _original_color: Color = Color.WHITE
var _color_saved: bool = false

# Damage effects
var engine_penalty: float = 1.0   # multiplied to throttle
var grip_penalty: float = 1.0     # multiplied to tire grip
var steering_penalty: float = 1.0 # multiplied to max steer

func _physics_process(delta: float) -> void:
	if not vehicle_body or not vehicle_body.is_inside_tree():
		return

	_cooldown -= delta
	var speed: float = vehicle_body.get_linear_velocity().length()
	var speed_drop: float = _last_speed - speed
	_last_speed = speed

	# Detect collision by sudden speed loss
	if speed_drop > 4.0 and _last_speed > 6.0 and _cooldown <= 0.0:
		var impact: float = speed_drop * 1.5
		damage = minf(damage + impact, 100.0)
		_update_penalties()
		_cooldown = 0.5

func _update_penalties() -> void:
	var d: float = damage / 100.0
	engine_penalty = 1.0 - d * 0.4       # up to 40% power loss
	grip_penalty = 1.0 - d * 0.2         # up to 20% grip loss
	steering_penalty = 1.0 - d * 0.15    # up to 15% steering loss
	_update_visual(d)

func _update_visual(d: float) -> void:
	if not vehicle_body:
		return
	var body_mesh := vehicle_body.get_node_or_null("BodyMesh")
	if not body_mesh or not body_mesh is CSGShape3D or not body_mesh.material:
		return
	if not _color_saved:
		_original_color = body_mesh.material.albedo_color
		_color_saved = true
	body_mesh.material.albedo_color = _original_color.lerp(Color(0.1, 0.1, 0.1), d * 0.5)

func get_damage_percent() -> float:
	return damage

func repair(amount: float) -> void:
	damage = maxf(damage - amount, 0.0)
	_update_penalties()
