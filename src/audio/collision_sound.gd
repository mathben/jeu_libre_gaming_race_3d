extends AudioStreamPlayer

## Plays a metallic impact sound on collision.

var vehicle_body: VehicleBody
var _last_speed: float = 0.0
var _cooldown: float = 0.0

func _ready() -> void:
	var sample_rate: int = 22050
	var duration: float = 0.3
	var num_samples: int = int(sample_rate * duration)

	var audio := AudioStreamWAV.new()
	audio.format = AudioStreamWAV.FORMAT_16_BITS
	audio.mix_rate = sample_rate
	audio.loop_mode = AudioStreamWAV.LOOP_DISABLED

	var data := PackedByteArray()
	data.resize(num_samples * 2)

	for i in range(num_samples):
		var t: float = float(i) / float(sample_rate)
		var envelope: float = exp(-t * 15.0)
		var sample: float = 0.0
		sample += sin(t * TAU * 200.0) * 0.4 * envelope
		sample += sin(t * TAU * 450.0) * 0.3 * envelope
		sample += (randf() - 0.5) * 0.5 * envelope
		var val: int = clampi(int(sample * 20000.0), -32768, 32767)
		data[i * 2] = val & 0xFF
		data[i * 2 + 1] = (val >> 8) & 0xFF

	audio.data = data
	stream = audio
	volume_db = -10.0

func _physics_process(delta: float) -> void:
	if not vehicle_body or not vehicle_body.is_inside_tree():
		return

	_cooldown -= delta
	var speed: float = vehicle_body.get_linear_velocity().length()
	var speed_drop: float = _last_speed - speed
	_last_speed = speed

	if speed_drop > 3.0 and _last_speed > 5.0 and _cooldown <= 0.0:
		volume_db = clampf(-15.0 + speed_drop * 1.5, -15.0, 0.0)
		play()
		_cooldown = 0.3
