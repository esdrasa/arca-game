extends Node

## Sintetizador retrô procedural + reprodutor de vozes abafadas e efeitos reais
## (passos molhados, gritos/súplicas atrás do vidro, voz da criança e susto da Assombração).

var _player: AudioStreamPlayer
var _voice_player: AudioStreamPlayer
var _sfx_player: AudioStreamPlayer
var _generator: AudioStreamGenerator
var _sample_rate: float = 22050.0
var _rng := RandomNumberGenerator.new()
var _muted: bool = false
var _volume_percent: float = 80.0

var _streams: Dictionary = {}


func _ready() -> void:
	_rng.randomize()
	_player = AudioStreamPlayer.new()
	_generator = AudioStreamGenerator.new()
	_generator.mix_rate = _sample_rate
	_generator.buffer_length = 0.50
	_player.stream = _generator
	add_child(_player)

	_voice_player = AudioStreamPlayer.new()
	add_child(_voice_player)

	_sfx_player = AudioStreamPlayer.new()
	add_child(_sfx_player)

	_load_wav("child_plea", "res://assets/audio/child_vai_ficar_tudo_bem.wav")
	_load_wav("reject_male", "res://assets/audio/voice_reject_male.wav")
	_load_wav("reject_female", "res://assets/audio/voice_reject_female.wav")
	_load_wav("politician_pass", "res://assets/audio/voice_politician_pass.wav")
	_load_wav("board_thanks", "res://assets/audio/voice_board_thanks.wav")
	_load_wav("footsteps_wet", "res://assets/audio/sfx_footsteps_wet.wav")
	_load_wav("roxy_scare", "res://assets/audio/sfx_roxy_scare.wav")
	_apply_volume()


func _load_wav(key: String, path: String) -> void:
	if ResourceLoader.exists(path):
		var s := load(path) as AudioStream
		if s != null:
			_streams[key] = s


func set_muted(muted: bool) -> void:
	_muted = muted
	_apply_volume()


func is_muted() -> bool:
	return _muted


func set_master_volume_percent(pct: float) -> void:
	_volume_percent = clampf(pct, 0.0, 100.0)
	_apply_volume()


func get_master_volume_percent() -> float:
	return _volume_percent


func _apply_volume() -> void:
	if _player == null:
		return
	if _muted or _volume_percent <= 0.5:
		_player.volume_db = -80.0
		if _voice_player != null:
			_voice_player.volume_db = -80.0
		if _sfx_player != null:
			_sfx_player.volume_db = -80.0
	else:
		var lin: float = clampf(_volume_percent / 100.0, 0.01, 1.0)
		_player.volume_db = linear_to_db(lin) - 6.0
		if _voice_player != null:
			_voice_player.volume_db = linear_to_db(lin) + 1.0
		if _sfx_player != null:
			_sfx_player.volume_db = linear_to_db(lin) - 2.0


func _play_stream_on(player: AudioStreamPlayer, key: String, pitch: float = 1.0, db_boost: float = 0.0) -> void:
	if player == null or not _streams.has(key) or _muted or _volume_percent <= 0.5:
		return
	player.stop()
	player.stream = _streams[key] as AudioStream
	player.pitch_scale = pitch
	_apply_volume()
	player.volume_db += db_boost
	player.play()


func play_child_plea() -> void:
	_play_stream_on(_voice_player, "child_plea", 1.0, 1.5)


func play_reject_voice(is_female: bool) -> void:
	var key: String = "reject_female" if is_female else "reject_male"
	var p: float = _rng.randf_range(0.93, 1.08)
	_play_stream_on(_voice_player, key, p, 0.5)


func play_politician_pass() -> void:
	_play_stream_on(_voice_player, "politician_pass", _rng.randf_range(0.96, 1.04), -1.0)


func play_board_thanks(is_female: bool) -> void:
	var p: float = _rng.randf_range(0.96, 1.06) if is_female else _rng.randf_range(0.76, 0.84)
	_play_stream_on(_voice_player, "board_thanks", p, -2.5)


func play_wet_footsteps(speed_pitch: float = 1.0) -> void:
	_play_stream_on(_sfx_player, "footsteps_wet", speed_pitch, -2.0)


func play_roxy_scare() -> void:
	_play_stream_on(_sfx_player, "roxy_scare", _rng.randf_range(0.94, 1.06), 3.0)


func play_click() -> void:
	_play_tone(660.0, 0.035, 0.22)


func play_data_beep(pitch_scale: float = 1.0) -> void:
	_play_tone(780.0 * pitch_scale, 0.025, 0.16)


func play_stamp_approve() -> void:
	_play_sweep(260.0, 520.0, 0.12, 0.34)


func play_stamp_reject() -> void:
	_play_sweep(220.0, 95.0, 0.16, 0.42)


func play_door_slam() -> void:
	_play_noise_burst(0.18, 0.42, 0.25)


func play_rail_move() -> void:
	_play_sweep(130.0, 195.0, 0.32, 0.26)


func play_distant_explosion() -> void:
	_play_noise_burst(0.38, 0.52, 0.08)


func play_heartbeat() -> void:
	_play_sweep(95.0, 48.0, 0.10, 0.44)


func play_ghost_whisper() -> void:
	_play_sweep(420.0, 145.0, 0.42, 0.32)


func play_geiger(danger_level: float = 0.2) -> void:
	var freq: float = lerpf(850.0, 1650.0, clampf(danger_level, 0.0, 1.0))
	_play_clicks(freq, 0.20, clampi(int(3 + danger_level * 10), 3, 13))


func play_alert() -> void:
	_play_sweep(620.0, 310.0, 0.26, 0.42)


func play_siren_pulse() -> void:
	_play_sweep(340.0, 680.0, 0.28, 0.30)


func play_threat_snarl(kind: String) -> void:
	if kind == "rad_rat":
		_play_sweep(1380.0, 680.0, 0.22, 0.38)
	elif kind == "rad_dog":
		_play_noise_burst(0.28, 0.48, 0.14)
	else:
		_play_sweep(540.0, 220.0, 0.26, 0.42)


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
			sample = sin(float(i) * freq * TAU / _sample_rate) * 0.36
		pb.push_frame(Vector2(sample, sample))


func _play_noise_burst(duration: float, amp: float, lowpass_alpha: float) -> void:
	_ensure_playing()
	var pb := _player.get_stream_playback() as AudioStreamGeneratorPlayback
	if pb == null:
		return
	var frames: int = mini(int(_sample_rate * duration), pb.get_frames_available())
	var lp: float = 0.0
	for i in frames:
		var t: float = float(i) / maxf(float(frames), 1.0)
		var env: float = (1.0 - t) * (1.0 - t)
		var white: float = _rng.randf_range(-1.0, 1.0)
		lp = lp + lowpass_alpha * (white - lp)
		var sample: float = clampf(lp * amp * env * 2.2, -0.9, 0.9)
		pb.push_frame(Vector2(sample, sample))


func _ensure_playing() -> void:
	if not _player.playing:
		_player.play()
