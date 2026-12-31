extends Node

## Persistência local em user://arca_save.cfg:
## - Configurações (volume, mudo, vibração, reduzir tremores/flashes, intro/tutorial vistos)
## - Galeria de finais e derrotas desbloqueados
## - Estatísticas acumuladas de todas as expedições.

const SAVE_PATH: String = "user://arca_save.cfg"

var volume_percent: float = 80.0
var muted: bool = false
var vibration_enabled: bool = true
var reduce_motion: bool = false
var intro_seen: bool = false
var tutorial_seen: bool = false

var unlocked_endings: Array[String] = []
var unlocked_defeats: Array[String] = []

var runs_played: int = 0
var victories: int = 0
var defeats: int = 0
var spies_rejected: int = 0
var threats_blocked: int = 0
var family_saved_count: int = 0
var best_survivors: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	load_all()


func load_all() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return

	volume_percent = clampf(float(cfg.get_value("settings", "volume_percent", 80.0)), 0.0, 100.0)
	muted = bool(cfg.get_value("settings", "muted", false))
	vibration_enabled = bool(cfg.get_value("settings", "vibration_enabled", true))
	reduce_motion = bool(cfg.get_value("settings", "reduce_motion", false))
	intro_seen = bool(cfg.get_value("settings", "intro_seen", false))
	tutorial_seen = bool(cfg.get_value("settings", "tutorial_seen", false))

	unlocked_endings.clear()
	var saved_endings: Variant = cfg.get_value("gallery", "endings", [])
	if saved_endings is Array:
		for e in saved_endings:
			var s := String(e)
			if s != "" and not unlocked_endings.has(s):
				unlocked_endings.append(s)

	unlocked_defeats.clear()
	var saved_defeats: Variant = cfg.get_value("gallery", "defeats", [])
	if saved_defeats is Array:
		for d in saved_defeats:
			var s := String(d)
			if s != "" and not unlocked_defeats.has(s):
				unlocked_defeats.append(s)

	runs_played = int(cfg.get_value("stats", "runs_played", 0))
	victories = int(cfg.get_value("stats", "victories", 0))
	defeats = int(cfg.get_value("stats", "defeats", 0))
	spies_rejected = int(cfg.get_value("stats", "spies_rejected", 0))
	threats_blocked = int(cfg.get_value("stats", "threats_blocked", 0))
	family_saved_count = int(cfg.get_value("stats", "family_saved_count", 0))
	best_survivors = int(cfg.get_value("stats", "best_survivors", 0))


func save_all() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("settings", "volume_percent", volume_percent)
	cfg.set_value("settings", "muted", muted)
	cfg.set_value("settings", "vibration_enabled", vibration_enabled)
	cfg.set_value("settings", "reduce_motion", reduce_motion)
	cfg.set_value("settings", "intro_seen", intro_seen)
	cfg.set_value("settings", "tutorial_seen", tutorial_seen)

	cfg.set_value("gallery", "endings", unlocked_endings)
	cfg.set_value("gallery", "defeats", unlocked_defeats)

	cfg.set_value("stats", "runs_played", runs_played)
	cfg.set_value("stats", "victories", victories)
	cfg.set_value("stats", "defeats", defeats)
	cfg.set_value("stats", "spies_rejected", spies_rejected)
	cfg.set_value("stats", "threats_blocked", threats_blocked)
	cfg.set_value("stats", "family_saved_count", family_saved_count)
	cfg.set_value("stats", "best_survivors", best_survivors)
	cfg.save(SAVE_PATH)


func set_volume(pct: float) -> void:
	volume_percent = clampf(pct, 0.0, 100.0)
	save_all()


func set_muted(val: bool) -> void:
	muted = val
	save_all()


func set_vibration(val: bool) -> void:
	vibration_enabled = val
	save_all()


func set_reduce_motion(val: bool) -> void:
	reduce_motion = val
	save_all()


func mark_intro_seen() -> void:
	if not intro_seen:
		intro_seen = true
		save_all()


func mark_tutorial_seen() -> void:
	if not tutorial_seen:
		tutorial_seen = true
		save_all()


func record_spy_rejected() -> void:
	spies_rejected += 1
	save_all()


func record_threat_blocked() -> void:
	threats_blocked += 1
	save_all()


func record_ending(ending_id: String, alive_count: int, family_saved: bool) -> void:
	runs_played += 1
	victories += 1
	best_survivors = maxi(best_survivors, alive_count)
	if family_saved:
		family_saved_count += 1
	if ending_id != "" and not unlocked_endings.has(ending_id):
		unlocked_endings.append(ending_id)
	save_all()


func record_defeat(defeat_kind: String) -> void:
	runs_played += 1
	defeats += 1
	if defeat_kind != "" and not unlocked_defeats.has(defeat_kind):
		unlocked_defeats.append(defeat_kind)
	save_all()


func is_ending_unlocked(ending_id: String) -> bool:
	return unlocked_endings.has(ending_id)


func get_unlocked_endings_count() -> int:
	return unlocked_endings.size()
