extends Node
class_name ZombieSoundSynth

## Procedural Combat & Survival Sound Synthesizer
## Generates gunshots (M4, Shotgun, Pistol), reloads, zombie groans,
## hit markers, player pain, heartbeat, and pickup sounds in real-time.

var _player: AudioStreamPlayer
var _generator: AudioStreamGenerator
var _playback: AudioStreamGeneratorPlayback

class ActiveSound:
	var type: String
	var time: float = 0.0
	var duration: float = 0.2
	var param1: float = 0.0
	var param2: float = 0.0
	var volume: float = 0.5

var _active_sounds: Array[ActiveSound] = []
var _rng := RandomNumberGenerator.new()
var _heartbeat_timer: float = 0.0
var _low_health_active: bool = false


func _ready() -> void:
	_rng.randomize()
	_player = AudioStreamPlayer.new()
	_player.name = "CombatAudioPlayer"
	_generator = AudioStreamGenerator.new()
	_generator.mix_rate = 16000
	_generator.buffer_length = 0.08
	_player.stream = _generator
	add_child(_player)
	_player.play()
	_playback = _player.get_stream_playback()


func _process(delta: float) -> void:
	if _playback == null:
		return

	# Update active sound timers
	for i in range(_active_sounds.size() - 1, -1, -1):
		var s := _active_sounds[i]
		s.time += delta
		if s.time >= s.duration:
			_active_sounds.remove_at(i)

	_fill_buffer()


func play_shoot_rifle() -> void:
	var s := ActiveSound.new()
	s.type = "rifle"
	s.duration = 0.14
	s.volume = 0.65
	_active_sounds.append(s)


func play_shoot_shotgun() -> void:
	var s := ActiveSound.new()
	s.type = "shotgun"
	s.duration = 0.26
	s.volume = 0.85
	_active_sounds.append(s)


func play_shoot_pistol() -> void:
	var s := ActiveSound.new()
	s.type = "pistol"
	s.duration = 0.12
	s.volume = 0.55
	_active_sounds.append(s)


func play_shoot_rocket() -> void:
	var s := ActiveSound.new()
	s.type = "rocket_launch"
	s.duration = 0.35
	s.volume = 0.90
	_active_sounds.append(s)


func play_explosion() -> void:
	var s := ActiveSound.new()
	s.type = "explosion"
	s.duration = 0.65
	s.volume = 1.0
	_active_sounds.append(s)


func play_shoot_minigun() -> void:
	var s := ActiveSound.new()
	s.type = "minigun"
	s.duration = 0.08
	s.volume = 0.70
	_active_sounds.append(s)


func play_shoot_railgun() -> void:
	var s := ActiveSound.new()
	s.type = "railgun"
	s.duration = 0.45
	s.volume = 0.95
	_active_sounds.append(s)


func play_reload() -> void:
	var s := ActiveSound.new()
	s.type = "reload"
	s.duration = 0.25
	s.volume = 0.45
	_active_sounds.append(s)


func play_hit_marker() -> void:
	var s := ActiveSound.new()
	s.type = "hitmarker"
	s.duration = 0.06
	s.volume = 0.40
	_active_sounds.append(s)


func play_headshot() -> void:
	var s := ActiveSound.new()
	s.type = "headshot"
	s.duration = 0.12
	s.volume = 0.60
	_active_sounds.append(s)


func play_zombie_groan() -> void:
	var s := ActiveSound.new()
	s.type = "zombie_groan"
	s.duration = _rng.randf_range(0.4, 0.7)
	s.param1 = _rng.randf_range(75.0, 110.0) # Base pitch
	s.volume = 0.35
	_active_sounds.append(s)


func play_zombie_attack() -> void:
	var s := ActiveSound.new()
	s.type = "zombie_attack"
	s.duration = 0.30
	s.param1 = _rng.randf_range(120.0, 180.0)
	s.volume = 0.50
	_active_sounds.append(s)


func play_player_hurt() -> void:
	var s := ActiveSound.new()
	s.type = "player_hurt"
	s.duration = 0.22
	s.volume = 0.60
	_active_sounds.append(s)


func play_pickup() -> void:
	var s := ActiveSound.new()
	s.type = "pickup"
	s.duration = 0.20
	s.volume = 0.50
	_active_sounds.append(s)


func play_beacon_activate() -> void:
	var s := ActiveSound.new()
	s.type = "beacon"
	s.duration = 0.60
	s.volume = 0.70
	_active_sounds.append(s)


func set_low_health(active: bool) -> void:
	_low_health_active = active


func _fill_buffer() -> void:
	var frames_avail: int = mini(_playback.get_frames_available(), 512)
	if frames_avail <= 0:
		return

	var rate: float = float(_generator.mix_rate)
	var dt: float = 1.0 / rate

	for f in range(frames_avail):
		var total_sample: float = 0.0

		for s in _active_sounds:
			var t: float = s.time
			var dur: float = s.duration
			var progress: float = clampf(t / dur, 0.0, 1.0)

			match s.type:
				"rifle":
					# Sharp initial click + explosive noise envelope
					var noise: float = _rng.randf_range(-1.0, 1.0)
					var env: float = (1.0 - progress) * (1.0 - progress)
					var tone: float = sin(t * 180.0 * TAU) * 0.4
					total_sample += (noise * 0.7 + tone) * env * s.volume

				"shotgun":
					# Heavy bass boom + wide noise blast
					var noise: float = _rng.randf_range(-1.0, 1.0)
					var env: float = pow(1.0 - progress, 1.5)
					var bass: float = sin(t * (70.0 - progress * 30.0) * TAU) * 0.8
					total_sample += (noise * 0.6 + bass) * env * s.volume

				"pistol":
					# Crisp snap
					var noise: float = _rng.randf_range(-1.0, 1.0)
					var env: float = (1.0 - progress) * (1.0 - progress)
					var crack: float = sin(t * 320.0 * TAU) * 0.3
					total_sample += (noise * 0.8 + crack) * env * s.volume

				"rocket_launch":
					# Roaring rocket thruster whoosh
					var noise: float = _rng.randf_range(-1.0, 1.0)
					var env: float = (1.0 - progress * 0.5)
					var whoosh: float = sin(t * (120.0 + progress * 240.0) * TAU) * 0.6
					total_sample += (noise * 0.7 + whoosh) * env * s.volume

				"explosion":
					# Heavy devastating sub-bass shockwave and rubble roar
					var noise: float = _rng.randf_range(-1.0, 1.0)
					var env: float = pow(1.0 - progress, 1.8)
					var sub_bass: float = sin(t * (60.0 - progress * 35.0) * TAU) * 0.95
					total_sample += (noise * 0.65 + sub_bass) * env * s.volume

				"minigun":
					# Fast cyclic heavy mechanical rotary crack
					var noise: float = _rng.randf_range(-1.0, 1.0)
					var env: float = pow(1.0 - progress, 2.2)
					var rotor: float = sin(t * 260.0 * TAU) * 0.5
					total_sample += (noise * 0.8 + rotor) * env * s.volume

				"railgun":
					# High-voltage lightning discharge and sonic shock
					var noise: float = _rng.randf_range(-1.0, 1.0)
					var env: float = pow(1.0 - progress, 1.2)
					var discharge: float = sin(t * (880.0 - progress * 550.0) * TAU) + sin(t * 1760.0 * TAU) * 0.4
					total_sample += (discharge * 0.65 + noise * 0.35) * env * s.volume

				"reload":
					# Mechanical double click
					var p_mod: float = fmod(t, 0.12)
					var click: float = sin(p_mod * 800.0 * TAU) * exp(-p_mod * 40.0)
					total_sample += click * s.volume

				"hitmarker":
					# Crisp audio pip
					var pip: float = sin(t * 1400.0 * TAU) * (1.0 - progress)
					total_sample += pip * s.volume

				"headshot":
					# Higher resonant ping
					var ping: float = (sin(t * 1800.0 * TAU) + sin(t * 2400.0 * TAU) * 0.5) * (1.0 - progress)
					total_sample += ping * s.volume

				"zombie_groan":
					# Low frequency vocal formant simulation
					var freq: float = s.param1 * (1.0 - progress * 0.25)
					var voice: float = sin(t * freq * TAU) + sin(t * freq * 2.1 * TAU) * 0.4
					var gargle: float = sin(t * 18.0 * TAU) * 0.3 + 0.7
					var env: float = sin(progress * PI)
					total_sample += voice * gargle * env * s.volume

				"zombie_attack":
					# Harsh lunge snarl
					var freq: float = s.param1 * (1.0 + progress * 0.3)
					var noise: float = _rng.randf_range(-0.5, 0.5)
					var voice: float = sin(t * freq * TAU) + noise
					var env: float = (1.0 - progress)
					total_sample += voice * env * s.volume

				"player_hurt":
					# Low impact thump
					var thump: float = sin(t * 60.0 * TAU) * exp(-t * 12.0)
					total_sample += thump * s.volume

				"pickup":
					# Upward arpeggio chime
					var p_freq: float = 520.0 + progress * 500.0
					var chime: float = sin(t * p_freq * TAU) * (1.0 - progress)
					total_sample += chime * s.volume

				"beacon":
					# High-tech pulse
					var b_freq: float = 880.0 if (fmod(t, 0.2) < 0.1) else 1174.0
					var b_pulse: float = sin(t * b_freq * TAU) * 0.5
					total_sample += b_pulse * s.volume

		total_sample = clampf(total_sample, -1.0, 1.0)
		_playback.push_frame(Vector2(total_sample, total_sample))

