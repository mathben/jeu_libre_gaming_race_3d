class_name EngineSound
extends AudioStreamPlayer

## Procedural engine sound — different per car type.

var vehicle_body: VehicleBody
var _engine_type: String = "v6"  # v4, v6, v8, v10, electric

# Engine sound profiles: fundamental freq, harmonics, noise, roughness
const PROFILES: Dictionary = {
	"v4": {"freq": 90.0, "harmonics": [0.5, 0.3, 0.1, 0.0], "noise": 0.08, "vol_base": -16.0},
	"v6": {"freq": 75.0, "harmonics": [0.4, 0.3, 0.15, 0.1], "noise": 0.05, "vol_base": -14.0},
	"v8": {"freq": 65.0, "harmonics": [0.35, 0.3, 0.2, 0.15], "noise": 0.04, "vol_base": -12.0},
	"v10": {"freq": 55.0, "harmonics": [0.3, 0.25, 0.2, 0.2], "noise": 0.03, "vol_base": -10.0},
	"electric": {"freq": 200.0, "harmonics": [0.6, 0.1, 0.05, 0.0], "noise": 0.01, "vol_base": -20.0},
}

# Map car names to engine types
const CAR_ENGINES: Dictionary = {
	"Urbana 110": "v4",
	"Strada RS": "v4",
	"Veloce GT": "v6",
	"Furio 500": "v8",
	"Apex Proto": "v10",
	"Nemesis GT3": "v8",
	"Vortex RS": "v10",
	"Turismo EV": "electric",
}

func set_engine_type(car_name: String) -> void:
	_engine_type = CAR_ENGINES.get(car_name, "v6")
	_generate_sound()

func _ready() -> void:
	# Default sound, will be overridden by set_engine_type
	_generate_sound()

func _generate_sound() -> void:
	var profile: Dictionary = PROFILES.get(_engine_type, PROFILES["v6"])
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

	var freq: float = profile["freq"]
	var harmonics: Array = profile["harmonics"]
	var noise_level: float = profile["noise"]

	for i in range(num_samples):
		var t: float = float(i) / float(sample_rate)
		var sample: float = 0.0

		# Harmonics
		for h in range(harmonics.size()):
			sample += sin(t * TAU * freq * float(h + 1)) * harmonics[h]

		# V8/V10 have uneven firing pattern feel
		if _engine_type == "v8" or _engine_type == "v10":
			sample *= 0.7 + 0.3 * abs(sin(t * TAU * freq * 0.5))

		# Electric has a whine
		if _engine_type == "electric":
			sample += sin(t * TAU * freq * 3.0) * 0.15
			sample += sin(t * TAU * freq * 5.0) * 0.08

		# Noise/roughness
		sample += (randf() - 0.5) * noise_level

		var val: int = clampi(int(sample * 14000.0), -32768, 32767)
		data[i * 2] = val & 0xFF
		data[i * 2 + 1] = (val >> 8) & 0xFF

	audio.data = data
	stream = audio
	volume_db = profile["vol_base"]
	if not playing:
		autoplay = true

func _process(_delta: float) -> void:
	if not vehicle_body or not vehicle_body.is_inside_tree():
		return

	var profile: Dictionary = PROFILES.get(_engine_type, PROFILES["v6"])
	var rpm: float = vehicle_body.get_engine_rpm()
	var max_rpm: float = 8000.0

	var rpm_ratio: float = clampf(rpm / max_rpm, 0.0, 1.0)

	# Pitch: electric has narrower range (whine), combustion has wider
	if _engine_type == "electric":
		pitch_scale = 0.8 + rpm_ratio * 1.5
	else:
		pitch_scale = 0.4 + rpm_ratio * 2.8

	# Volume
	var throttle: float = Input.get_action_strength("throttle")
	volume_db = profile["vol_base"] + rpm_ratio * 8.0 + throttle * 4.0
