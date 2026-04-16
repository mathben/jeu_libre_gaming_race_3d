class_name TireScreech
extends AudioStreamPlayer

## Tire screech sound that plays when wheels are sliding.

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
		# White noise filtered to sound like tire screech
		var sample: float = (randf() - 0.5) * 2.0
		# Band-pass feel via mixing frequencies
		var t: float = float(i) / float(sample_rate)
		sample *= 0.3 + 0.7 * abs(sin(t * TAU * 800.0))
		var val: int = clampi(int(sample * 10000.0), -32768, 32767)
		data[i * 2] = val & 0xFF
		data[i * 2 + 1] = (val >> 8) & 0xFF

	audio.data = data
	stream = audio
	volume_db = -40.0
	autoplay = true

func _process(_delta: float) -> void:
	if not vehicle_body or not vehicle_body.is_inside_tree():
		return

	var speed: float = vehicle_body.get_speed_kmh()
	var lateral_vel: float = 0.0

	var vel: Vector3 = vehicle_body.get_linear_velocity()
	var t: Transform3D = vehicle_body.global_transform
	var right: Vector3 = t.basis.x
	lateral_vel = abs(vel.dot(right))

	# Screech intensity based on lateral velocity (sliding)
	var intensity: float = clampf((lateral_vel - 1.0) / 8.0, 0.0, 1.0)

	if speed < 5.0:
		intensity = 0.0

	if intensity > 0.05:
		volume_db = -25.0 + intensity * 15.0
		pitch_scale = 0.8 + intensity * 0.4
	else:
		volume_db = -60.0
