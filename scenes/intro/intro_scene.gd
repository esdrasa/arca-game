extends Control

## Intro Apocalíptica: Transmissão de Emergência + Radar de Mísseis + Flash Nuclear.

var _time: float = 0.0
var _missile_progress: float = 0.0
var _flash_alpha: float = 0.0
var _shake: float = 0.0
var _started_gate: bool = false
var _rng := RandomNumberGenerator.new()

var _header_label: Label
var _story_label: Label
var _btn_start: Button
var _btn_skip: Button

const MISSILE_ORIGINS: Array[Vector2] = [
	Vector2(180, 120),
	Vector2(1110, 130),
	Vector2(210, 520),
	Vector2(1060, 490),
	Vector2(640, 88)
]
const CITY_CENTER: Vector2 = Vector2(640, 315)


func _ready() -> void:
	_rng.randomize()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build_ui()
	_run_intro_sequence()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed:
		if event.keycode in [KEY_SPACE, KEY_ENTER, KEY_ESCAPE]:
			_enter_phase1()


func _build_ui() -> void:
	_header_label = Label.new()
	_header_label.position = Vector2(60, 26)
	_header_label.size = Vector2(1160, 42)
	_header_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_header_label.add_theme_font_size_override("font_size", 24)
	_header_label.add_theme_color_override("font_color", Color(0.98, 0.32, 0.24))
	_header_label.text = "⚠  TRANSMISSÃO DE EMERGÊNCIA NACIONAL — DEFCON 1  ⚠"
	add_child(_header_label)

	_story_label = Label.new()
	_story_label.position = Vector2(120, 534)
	_story_label.size = Vector2(1040, 96)
	_story_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_story_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_story_label.add_theme_font_size_override("font_size", 21)
	_story_label.add_theme_color_override("font_color", Color(0.94, 0.92, 0.84))
	_story_label.text = "21:42 — As negociações entre blocos políticos colapsaram. Múltiplos lançamentos balísticos confirmados."
	add_child(_story_label)

	_btn_start = _make_button("ASSUMIR A COMPORTA DA ARCA #04", Vector2(440, 636), Vector2(400, 56), Color(0.54, 0.18, 0.14), 18)
	_btn_start.visible = false
	_btn_start.pressed.connect(_enter_phase1)
	add_child(_btn_start)

	_btn_skip = _make_button("PULAR INTRO >>", Vector2(1080, 24), Vector2(178, 38), Color(0.14, 0.15, 0.16), 14)
	_btn_skip.pressed.connect(_enter_phase1)
	add_child(_btn_skip)


func _run_intro_sequence() -> void:
	AudioManager.play_siren_pulse()
	var tw := create_tween()
	tw.tween_property(self, "_missile_progress", 1.0, 4.4)

	await get_tree().create_timer(2.3).timeout
	if _started_gate:
		return
	AudioManager.play_siren_pulse()
	_story_label.text = "Primeiras detonações detectadas na costa. Onda de choque térmica a menos de dois minutos do setor central."

	await get_tree().create_timer(2.1).timeout
	if _started_gate:
		return
	# Primeiro impacto distante!
	_flash_alpha = 0.95
	_shake = 14.0
	AudioManager.play_distant_explosion()
	_story_label.text = "VOCÊ CONTROLA A COMPORTA DA ARCA COMPACTA #04.\n6 VAGAS. BATERIA LIMITADA NO GEIGER. CADA SEGUNDO DECIDE QUEM SOBREVIVE."
	_btn_start.visible = true

	await get_tree().create_timer(4.2).timeout
	if not _started_gate:
		_enter_phase1()


func _enter_phase1() -> void:
	if _started_gate:
		return
	_started_gate = true
	AudioManager.play_door_slam()
	get_tree().change_scene_to_file("res://scenes/phase1_gate/gate_scene.tscn")


func _process(delta: float) -> void:
	_time += delta
	if _flash_alpha > 0.0:
		_flash_alpha = maxf(_flash_alpha - delta * 1.4, 0.0)
	if _shake > 0.1:
		_shake = lerpf(_shake, 0.0, delta * 4.0)
	var blink: float = 0.45 + 0.55 * (0.5 + 0.5 * sin(_time * 8.0))
	_header_label.modulate.a = blink
	queue_redraw()


func _draw() -> void:
	var w: float = 1280.0
	var h: float = 720.0
	var sh := Vector2(_rng.randf_range(-_shake, _shake), _rng.randf_range(-_shake, _shake))

	draw_rect(Rect2(0, 0, w, h), Color(0.035, 0.04, 0.04))

	# Grade tática do radar
	for gx in range(0, int(w), 64):
		draw_line(Vector2(gx, 0) + sh, Vector2(gx, h) + sh, Color(0.10, 0.22, 0.16, 0.22), 1.0)
	for gy in range(0, int(h), 64):
		draw_line(Vector2(0, gy) + sh, Vector2(w, gy) + sh, Color(0.10, 0.22, 0.16, 0.22), 1.0)

	# Anéis do radar em volta da cidade / Arca #04
	var center: Vector2 = CITY_CENTER + sh
	for radius in [70.0, 145.0, 220.0]:
		draw_arc(center, radius, 0.0, TAU, 64, Color(0.22, 0.68, 0.42, 0.35), 2.0)

	# Linha giratória de varredura do radar
	var angle: float = _time * 2.2
	var sweep_end: Vector2 = center + Vector2(cos(angle), sin(angle)) * 220.0
	draw_line(center, sweep_end, Color(0.35, 0.96, 0.58, 0.72), 2.5)

	# Ponto central (Arca #04)
	draw_circle(center, 7.0, Color(0.96, 0.78, 0.24))
	draw_arc(center, 14.0 + fmod(_time * 26.0, 26.0), 0.0, TAU, 24, Color(0.98, 0.32, 0.24, 0.65), 2.0)

	# Trajetórias dos mísseis balísticos convergindo
	for i in range(MISSILE_ORIGINS.size()):
		var orig: Vector2 = MISSILE_ORIGINS[i] + sh
		var cur_t: float = clampf(_missile_progress * (1.0 + float(i % 2) * 0.12), 0.0, 1.0)
		var head: Vector2 = orig.lerp(center, cur_t)
		draw_line(orig, head, Color(0.96, 0.26, 0.22, 0.85), 2.5)
		draw_circle(head, 5.0, Color(1.0, 0.82, 0.40))
		if cur_t >= 0.98:
			var blast_r: float = 18.0 + fmod(_time * 55.0 + float(i) * 12.0, 62.0)
			draw_arc(center, blast_r, 0.0, TAU, 32, Color(0.98, 0.42, 0.18, 0.65), 3.0)

	# Faixas de alerta superior/inferior
	draw_rect(Rect2(0, 74, w, 4), Color(0.86, 0.24, 0.18, 0.7))
	draw_rect(Rect2(0, 514, w, 3), Color(0.86, 0.24, 0.18, 0.5))

	# Clarão nuclear branco/âmbar no impacto distante
	if _flash_alpha > 0.01:
		draw_rect(Rect2(0, 0, w, h), Color(1.0, 0.92, 0.78, _flash_alpha))


func _make_button(txt: String, pos: Vector2, sz: Vector2, bg_col: Color, font_sz: int) -> Button:
	var btn := Button.new()
	btn.text = txt
	btn.position = pos
	btn.size = sz
	btn.add_theme_font_size_override("font_size", font_sz)
	var normal := StyleBoxFlat.new()
	normal.bg_color = bg_col
	normal.border_color = bg_col.lightened(0.32)
	normal.set_border_width_all(2)
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = bg_col.lightened(0.16)
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", hover)
	return btn
