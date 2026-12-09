extends Node
class_name NYCCityAudio

## Pure Procedural Audio Generator for NYC Urban Soundscape
## Generates traffic rumble, low wind canyons, and distant car horns in real-time.

@export var enabled: bool = true
@export var volume: float = 0.55

var _player: AudioStreamPlayer
var _generator: AudioStreamGenerator
var _playback: AudioStreamGeneratorPlayback

var _phase_rumble: float = 0.0
var _rumble_filter: float = 0.0
var _horn_timer: float = 4.0
var _horn_active: bool = false
var _horn_duration: float = 0.0
var _horn_phase_a: float = 0.0
var _horn_phase_b: float = 0.0
var _horn_freq_a: float = 340.0
var _horn_freq_b: float = 415.0

var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	_player = AudioStreamPlayer.new()
	_player.name = "AudioPlayer"
	_generator = AudioStreamGenerator.new()
	_generator.mix_rate = 16000
	_generator.buffer_length = 0.08
	_player.stream = _generator
	add_child(_player)
	_player.play()
	_playback = _player.get_stream_playback()


func _process(delta: float) -> void:
	if not enabled or _playback == null:
		return

	# Horn scheduling
	_horn_timer -= delta
	if _horn_timer <= 0.0 and not _horn_active:
		_trigger_distant_horn()

	if _horn_active:
		_horn_duration -= delta
		if _horn_duration <= 0.0:
			_horn_active = false
			_horn_timer = _rng.randf_range(8.0, 18.0)

	_fill_audio_buffer()


func _trigger_distant_horn() -> void:
	_horn_active = true
	_horn_duration = _rng.randf_range(0.25, 0.55)
	_horn_freq_a = _rng.randf_range(320.0, 380.0)
	_horn_freq_b = _horn_freq_a * 1.22


func _fill_audio_buffer() -> void:
	var frames_available: int = mini(_playback.get_frames_available(), 512)
	if frames_available <= 0:
		return

	var rate := _generator.mix_rate
	var sample_time := 1.0 / rate

	for i in range(frames_available):
		# 1. Urban Brown Noise Rumble
		var white := _rng.randf_range(-1.0, 1.0)
		_rumble_filter = (_rumble_filter * 0.94) + (white * 0.06)
		var rumble_sample: float = _rumble_filter * 0.35

		# 2. Distant Car Horn
		var horn_sample: float = 0.0
		if _horn_active:
			_horn_phase_a += _horn_freq_a * sample_time
			_horn_phase_b += _horn_freq_b * sample_time
			var raw_horn := (sin(_horn_phase_a * TAU) + sin(_horn_phase_b * TAU) * 0.8) * 0.5
			# Gentle envelope
			var env := sin(clampf(_horn_duration / 0.45, 0.0, 1.0) * PI)
			horn_sample = raw_horn * env * 0.18

		var final_val := (rumble_sample + horn_sample) * volume
		_playback.push_frame(Vector2(final_val, final_val))

