extends Control

## Shows top speed achieved on current straight and session top speed.

var vehicle_body: VehicleBody
var _session_top: float = 0.0
var _current_straight_top: float = 0.0
var _was_on_straight: bool = false
var _label: Label
var _display_timer: float = 0.0

func _ready() -> void:
	_label = Label.new()
	_label.add_theme_font_size_override("font_size", 16)
	_label.add_theme_color_override("font_color", Color(0.8, 0.8, 0.9))
	add_child(_label)

func _process(_delta: float) -> void:
	if not vehicle_body or not vehicle_body.is_inside_tree():
		return

	var speed: float = vehicle_body.get_speed_kmh()

	if speed > _session_top:
		_session_top = speed

	# Detect if on a straight (simple: high speed + low lateral force)
	var vel: Vector3 = vehicle_body.get_linear_velocity()
	var right: Vector3 = vehicle_body.global_transform.basis.x
	var lateral: float = abs(vel.dot(right))
	var on_straight: bool = speed > 30.0 and lateral < 2.0

	if on_straight:
		if speed > _current_straight_top:
			_current_straight_top = speed
		_was_on_straight = true
	elif _was_on_straight:
		# Just left straight — show speed trap result
		if _current_straight_top > 50.0:
			_display_timer = 3.0
		_current_straight_top = 0.0
		_was_on_straight = false

	# Display
	if _display_timer > 0:
		_display_timer -= _delta
		_label.text = "Vitesse max: %d km/h\nRecord: %d km/h" % [int(_current_straight_top), int(_session_top)]
	else:
		_label.text = "Top: %d km/h" % int(_session_top)
