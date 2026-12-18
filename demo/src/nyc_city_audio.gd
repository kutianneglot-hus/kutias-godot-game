extends Node
class_name NYCCityAudio

## Clean Looping 44.1kHz Urban Wind & City Ambience Player
## Replaces harsh 16kHz real-time noise generator with warm seamless WAV ambience.

@export var enabled: bool = true
@export var volume: float = 0.55

var _player: AudioStreamPlayer


func _ready() -> void:
	_player = AudioStreamPlayer.new()
	_player.name = "CityAmbiencePlayer"
	_player.volume_db = linear_to_db(clampf(volume * 0.14, 0.001, 1.0))
	add_child(_player)

	var wav := _load_loop_wav("res://demo/assets/audio/city_ambience.wav")
	if wav != null:
		_player.stream = wav
		if enabled:
			_player.play()


func _load_loop_wav(res_path: String) -> AudioStreamWAV:
	if ResourceLoader.exists(res_path):
		var res := ResourceLoader.load(res_path)
		if res is AudioStreamWAV:
			var dup := (res as AudioStreamWAV).duplicate() as AudioStreamWAV
			dup.loop_mode = AudioStreamWAV.LOOP_FORWARD
			dup.loop_begin = 0
			dup.loop_end = int(dup.data.size() / 2)
			return dup
	var abs_path := ProjectSettings.globalize_path(res_path)
	if FileAccess.file_exists(abs_path):
		var bytes := FileAccess.get_file_as_bytes(abs_path)
		if bytes.size() > 44:
			var wav := AudioStreamWAV.new()
			wav.format = AudioStreamWAV.FORMAT_16_BITS
			wav.mix_rate = 44100
			wav.stereo = false
			wav.data = bytes.slice(44)
			wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
			wav.loop_begin = 0
			wav.loop_end = int(wav.data.size() / 2)
			return wav
	return null


func _process(_delta: float) -> void:
	if not is_instance_valid(_player):
		return
	if enabled and _player.stream != null and not _player.playing:
		_player.play()
	elif not enabled and _player.playing:
		_player.stop()
