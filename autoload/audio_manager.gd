extends Node

## Sintetizador retrô procedural (sem necessidade de arquivos .wav externos no MVP).

var _player: AudioStreamPlayer
var _generator: AudioStreamGenerator
var _sample_rate: float = 22050.0


func _ready() -> void:
	_player = AudioStreamPlayer.new()
	_generator = AudioStreamGenerator.new()
	_generator.mix_rate = _sample_rate
	_generator.buffer_length = 0.25
	_player.stream = _generator
	_player.volume_db = -10.0
	add_child(_player)


func play_click() -> void:
	_play_tone(640.0, 0.04, 0.25)


func play_stamp_approve() -> void:
	_play_sweep(260.0, 520.0, 0.11, 0.35)


func play_stamp_reject() -> void:
	_play_sweep(240.0, 110.0, 0.14, 0.4)


func play_geiger(danger_level: float = 0.2) -> void:
	var freq: float = lerpf(850.0, 1550.0, clampf(danger_level, 0.0, 1.0))
	_play_clicks(freq, 0.18, clampi(int(3 + danger_level * 8), 3, 11))


func play_alert() -> void:
	_play_sweep(580.0, 320.0, 0.22, 0.4)


func _play_tone(freq: float, duration: float, amp: float) -> void:
	_ensure_playing()
	var pb := _player.get_stream_playback() as AudioStreamGeneratorPlayback
	if pb == null:
		return
	var frames: int = mini(int(_sample_rate * duration), pb.get_frames_available())
	var phase: float = 0.0
	var inc: float = freq / _sample_rate
	for i in frames:
		var env: float = 1.0 - (float(i) / maxf(float(frames), 1.0))
		var sample: float = (1.0 if sin(phase * TAU) >= 0.0 else -1.0) * amp * env
		pb.push_frame(Vector2(sample, sample))
		phase += inc


func _play_sweep(start_freq: float, end_freq: float, duration: float, amp: float) -> void:
	_ensure_playing()
	var pb := _player.get_stream_playback() as AudioStreamGeneratorPlayback
	if pb == null:
		return
	var frames: int = mini(int(_sample_rate * duration), pb.get_frames_available())
	var phase: float = 0.0
	for i in frames:
		var t: float = float(i) / maxf(float(frames), 1.0)
		var freq: float = lerpf(start_freq, end_freq, t)
		var env: float = 1.0 - t * 0.85
		var sample: float = sin(phase * TAU) * amp * env
		pb.push_frame(Vector2(sample, sample))
		phase += freq / _sample_rate


func _play_clicks(freq: float, duration: float, pulses: int) -> void:
	_ensure_playing()
	var pb := _player.get_stream_playback() as AudioStreamGeneratorPlayback
	if pb == null:
		return
	var frames: int = mini(int(_sample_rate * duration), pb.get_frames_available())
	var step: int = maxi(frames / maxi(pulses, 1), 1)
	for i in frames:
		var local: int = i % step
		var sample: float = 0.0
		if local < 22:
			sample = sin(float(i) * freq * TAU / _sample_rate) * 0.35
		pb.push_frame(Vector2(sample, sample))


func _ensure_playing() -> void:
	if not _player.playing:
		_player.play()
