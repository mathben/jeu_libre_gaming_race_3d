class_name EngineSound
extends AudioStreamPlayer

## Procedural engine sound using pitch-shifted tone based on RPM.

var vehicle_body: VehicleBody
var _base_pitch: float = 0.5

func _ready() -> void:
	# Generate a simple engine loop tone procedurally
	var sample_rate: int = 22050
	var duration: float = 0.5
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
		var t: float = float(i) / float(sample_rate)
		# Mix of harmonics for engine-like sound
		var sample: float = 0.0
		sample += sin(t * TAU * 80.0) * 0.4       # fundamental ~80Hz
		sample += sin(t * TAU * 160.0) * 0.3       # 2nd harmonic
		sample += sin(t * TAU * 240.0) * 0.15      # 3rd
		sample += sin(t * TAU * 320.0) * 0.1       # 4th
		# Add some noise for roughness
		sample += (randf() - 0.5) * 0.05

		var val: int = clampi(int(sample * 16000.0), -32768, 32767)
		data[i * 2] = val & 0xFF
		data[i * 2 + 1] = (val >> 8) & 0xFF

	audio.data = data
	stream = audio
	volume_db = -12.0
	autoplay = true

func _process(_delta: float) -> void:
	if not vehicle_body or not vehicle_body.is_inside_tree():
		return

	var rpm: float = vehicle_body.get_engine_rpm()
	var max_rpm: float = 8000.0

	# Pitch scales with RPM: idle=0.5, redline=3.0
	var rpm_ratio: float = clampf(rpm / max_rpm, 0.0, 1.0)
	pitch_scale = 0.5 + rpm_ratio * 2.5

	# Volume increases slightly with RPM
	var throttle: float = Input.get_action_strength("throttle")
	volume_db = -18.0 + rpm_ratio * 8.0 + throttle * 4.0
