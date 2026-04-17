extends CanvasLayer

## Screen recorder — captures frames and saves as video.
## Toggle with F8 or 8.

var _recording: bool = false
var _frames: Array[Image] = []
var _fps: int = 30
var _frame_timer: float = 0.0
var _frame_interval: float = 1.0 / 30.0
var _label: Label
var _dot_timer: float = 0.0

func _ready() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	_label = Label.new()
	_label.position = Vector2(1700, 950)
	_label.add_theme_font_size_override("font_size", 18)
	_label.add_theme_color_override("font_color", Color.RED)
	_label.visible = false
	root.add_child(_label)

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed:
		if event.keycode == KEY_F8 or event.keycode == KEY_8:
			if _recording:
				_stop_recording()
			else:
				_start_recording()

func _process(delta: float) -> void:
	if not _recording:
		return

	# Blink indicator
	_dot_timer += delta
	_label.text = "● REC (%d frames)" % _frames.size() if fmod(_dot_timer, 1.0) < 0.7 else ""

	# Capture at target FPS
	_frame_timer += delta
	if _frame_timer >= _frame_interval:
		_frame_timer -= _frame_interval
		_capture_frame()

func _start_recording() -> void:
	_recording = true
	_frames.clear()
	_frame_timer = 0.0
	_dot_timer = 0.0
	_label.visible = true
	_label.text = "● REC"
	print("[VideoRecorder] Recording started at %d FPS" % _fps)

func _stop_recording() -> void:
	_recording = false
	_label.visible = false
	print("[VideoRecorder] Recording stopped — %d frames captured" % _frames.size())

	if _frames.is_empty():
		return

	_save_frames()

func _capture_frame() -> void:
	var img: Image = get_viewport().get_texture().get_image()
	if img:
		# Downscale for smaller file size
		img.resize(960, 540)
		_frames.append(img)

func _save_frames() -> void:
	# Save directory
	var save_dir: String = "user://save"
	if not DirAccess.dir_exists_absolute(save_dir):
		DirAccess.make_dir_absolute(save_dir)

	# Save as numbered PNG sequence (universal, no codec needed)
	var timestamp: String = Time.get_datetime_string_from_system().replace(":", "-").replace("T", "_")
	var folder: String = save_dir + "/recording_" + timestamp

	DirAccess.make_dir_absolute(folder)

	print("[VideoRecorder] Saving %d frames to %s..." % [_frames.size(), folder])

	for i in range(_frames.size()):
		var path: String = folder + "/frame_%05d.png" % i
		_frames[i].save_png(path)

	# Save metadata
	var meta := FileAccess.open(folder + "/info.txt", FileAccess.WRITE)
	if meta:
		meta.store_string("FPS: %d\n" % _fps)
		meta.store_string("Frames: %d\n" % _frames.size())
		meta.store_string("Duration: %.1f seconds\n" % (_frames.size() / float(_fps)))
		meta.store_string("Resolution: 960x540\n")
		meta.store_string("Date: %s\n" % timestamp)
		meta.store_string("\nTo convert to video:\n")
		meta.store_string("ffmpeg -framerate %d -i frame_%%05d.png -c:v libx264 -pix_fmt yuv420p recording.mp4\n" % _fps)

	print("[VideoRecorder] Saved! Convert with: ffmpeg -framerate %d -i %s/frame_%%05d.png -c:v libx264 output.mp4" % [_fps, folder])

	_frames.clear()
