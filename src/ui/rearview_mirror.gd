extends Control

## Rearview mirror using a SubViewport looking behind the car.

var vehicle_body: VehicleBody
var _viewport: SubViewport
var _camera: Camera3D
var _texture_rect: TextureRect

func _ready() -> void:
	custom_minimum_size = Vector2(320, 100)
	size = Vector2(320, 100)

	_viewport = SubViewport.new()
	_viewport.size = Vector2i(320, 100)
	_viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	_viewport.transparent_bg = false
	add_child(_viewport)

	_camera = Camera3D.new()
	_camera.fov = 60.0
	_viewport.add_child(_camera)

	_texture_rect = TextureRect.new()
	_texture_rect.texture = _viewport.get_texture()
	_texture_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_texture_rect.stretch_mode = TextureRect.STRETCH_SCALE
	add_child(_texture_rect)

	# Border
	var border := ReferenceRect.new()
	border.set_anchors_preset(Control.PRESET_FULL_RECT)
	border.border_color = Color(0.3, 0.3, 0.3)
	border.border_width = 2.0
	border.editor_only = false
	add_child(border)

func _physics_process(_delta: float) -> void:
	if not vehicle_body or not vehicle_body.is_inside_tree():
		return

	var t: Transform3D = vehicle_body.global_transform
	var back: Vector3 = t.basis.z.normalized()
	var up: Vector3 = Vector3.UP

	_camera.global_position = t.origin + back * 1.0 + up * 1.5
	_camera.look_at(t.origin + back * 20.0 + up * 1.0, up)
