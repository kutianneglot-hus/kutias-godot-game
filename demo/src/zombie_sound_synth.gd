extends Node
class_name ZombieSoundSynth

## Clean Polyphonic 44.1kHz WAV Audio Manager
## Uses pre-synthesized 16-bit PCM WAV files played via a pool of AudioStreamPlayers
## for zero buffer underruns, zero crackling, and punchy tactical weapon & combat acoustics.

const POOL_SIZE: int = 16

var _players: Array[AudioStreamPlayer] = []
var _next_player_idx: int = 0
var _streams: Dictionary = {}
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	for i in range(POOL_SIZE):
		var p := AudioStreamPlayer.new()
		p.name = "SFXPlayer_%d" % i
		add_child(p)
		_players.append(p)

	var sound_names: Array[String] = [
		"rifle", "shotgun", "pistol", "minigun", "rocket_launch",
		"explosion", "railgun", "reload_mag_out", "reload_mag_in",
		"reload_bolt", "reload_shell", "shotgun_pump", "hitmarker",
		"headshot", "zombie_groan", "zombie_attack", "player_hurt",
		"pickup", "kill_heal", "beacon", "elevator_move", "elevator_ding"
	]
	for s_name in sound_names:
		var st := _load_wav(s_name + ".wav")
		if st != null:
			_streams[s_name] = st


func _load_wav(wav_name: String) -> AudioStreamWAV:
	var res_path := "res://demo/assets/audio/" + wav_name
	if ResourceLoader.exists(res_path):
		var res := ResourceLoader.load(res_path)
		if res is AudioStreamWAV:
			return res as AudioStreamWAV
	var abs_path := ProjectSettings.globalize_path(res_path)
	if FileAccess.file_exists(abs_path):
		var bytes := FileAccess.get_file_as_bytes(abs_path)
		if bytes.size() > 44:
			var wav := AudioStreamWAV.new()
			wav.format = AudioStreamWAV.FORMAT_16_BITS
			wav.mix_rate = 44100
			wav.stereo = false
			wav.data = bytes.slice(44)
			return wav
	return null


func _play(key: String, volume_db: float = -4.0, pitch_min: float = 0.96, pitch_max: float = 1.04) -> void:
	var st: AudioStreamWAV = _streams.get(key)
	if st == null or _players.is_empty():
		return

	# Pick an idle player if available, else round-robin
	var chosen: AudioStreamPlayer = null
	for i in range(POOL_SIZE):
		var idx: int = (_next_player_idx + i) % POOL_SIZE
		if not _players[idx].playing:
			chosen = _players[idx]
			_next_player_idx = (idx + 1) % POOL_SIZE
			break
	if chosen == null:
		chosen = _players[_next_player_idx]
		_next_player_idx = (_next_player_idx + 1) % POOL_SIZE

	chosen.stream = st
	chosen.volume_db = volume_db
	chosen.pitch_scale = _rng.randf_range(pitch_min, pitch_max)
	chosen.play()


func play_shoot_rifle() -> void:
	_play("rifle", -4.5, 0.95, 1.05)


func play_shoot_shotgun() -> void:
	_play("shotgun", -2.5, 0.94, 1.03)


func play_shoot_pistol() -> void:
	_play("pistol", -5.0, 0.96, 1.05)


func play_shoot_rocket() -> void:
	_play("rocket_launch", -3.0, 0.96, 1.04)


func play_explosion() -> void:
	_play("explosion", -1.5, 0.92, 1.04)


func play_shoot_minigun() -> void:
	_play("minigun", -6.0, 0.94, 1.06)


func play_shoot_railgun() -> void:
	_play("railgun", -3.0, 0.97, 1.03)


func play_reload() -> void:
	play_reload_mag_out()


func play_reload_mag_out() -> void:
	_play("reload_mag_out", -6.0, 0.97, 1.03)


func play_reload_mag_in() -> void:
	_play("reload_mag_in", -5.0, 0.97, 1.03)


func play_reload_bolt() -> void:
	_play("reload_bolt", -5.0, 0.97, 1.03)


func play_reload_shell() -> void:
	_play("reload_shell", -6.5, 0.96, 1.05)


func play_shotgun_pump() -> void:
	_play("shotgun_pump", -5.0, 0.97, 1.03)


func play_elevator_move() -> void:
	_play("elevator_move", -8.0, 0.98, 1.02)


func play_elevator_ding() -> void:
	_play("elevator_ding", -5.5, 1.0, 1.0)


func play_kill_heal() -> void:
	_play("kill_heal", -8.5, 0.98, 1.04)


func play_hit_marker() -> void:
	_play("hitmarker", -6.5, 0.97, 1.04)


func play_headshot() -> void:
	_play("headshot", -3.5, 0.98, 1.03)


func play_zombie_groan() -> void:
	_play("zombie_groan", -8.0, 0.85, 1.15)


func play_zombie_attack() -> void:
	_play("zombie_attack", -5.5, 0.90, 1.12)


func play_player_hurt() -> void:
	_play("player_hurt", -3.5, 0.95, 1.05)


func play_pickup() -> void:
	_play("pickup", -5.5, 0.98, 1.03)


func play_beacon_activate() -> void:
	_play("beacon", -4.0, 1.0, 1.0)


func set_low_health(_active: bool) -> void:
	pass
