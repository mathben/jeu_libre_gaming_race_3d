extends Node

## Tracks vehicle damage from collisions. Reduces performance.

var vehicle_body: VehicleBody
var damage: float = 0.0          # 0-100%
var _last_speed: float = 0.0
var _cooldown: float = 0.0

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

func get_damage_percent() -> float:
	return damage

func repair(amount: float) -> void:
	damage = maxf(damage - amount, 0.0)
	_update_penalties()
