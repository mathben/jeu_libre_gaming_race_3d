extends AudioStreamPlayer

## Wind rushing sound that increases with speed.

var vehicle_body: VehicleBody

func _ready() -> void:
	var sample_rate: int = 22050
	var duration: float = 1.0
	var num_samples: int = int(sample_rate * duration)

	var audio := AudioStreamWAV.new()
	audio.format = AudioStreamWAV.FORMAT_16_BITS
	audio.mix_rate = sample_rate
	audio.loop_mode = AudioStreamWAV.LOOP_FORWARD
	audio.loop_begin = 0
	audio.loop_end = num_samples

	var data := PackedByteArray()
	data.resize(num_samples * 2)

	for i in range(num_samples):
		# Low-pass filtered noise for wind
		var sample: float = (randf() - 0.5)
		var t: float = float(i) / float(sample_rate)
		sample *= 0.5 + 0.5 * sin(t * TAU * 20.0)  # slow modulation
		var val: int = clampi(int(sample * 6000.0), -32768, 32767)
		data[i * 2] = val & 0xFF
		data[i * 2 + 1] = (val >> 8) & 0xFF

	audio.data = data
	stream = audio
	volume_db = -60.0
	autoplay = true

func _process(_delta: float) -> void:
	if not vehicle_body or not vehicle_body.is_inside_tree():
		return

	var speed: float = vehicle_body.get_speed_kmh()
	var intensity: float = clampf((speed - 30.0) / 170.0, 0.0, 1.0)

	if intensity > 0.01:
		volume_db = -30.0 + intensity * 15.0
		pitch_scale = 0.6 + intensity * 0.8
	else:
		volume_db = -60.0
