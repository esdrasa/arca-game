extends Control

## Intro Narrativa Pré-Apocalíptica — FULLSCREEN MOBILE (720x1560)
## Metade superior: arte narrativa em dithering retrô; metade inferior: terminal militar CRT com fontes grandes.

const DITHER_SHADER_PATH: String = "res://shaders/dither_retro.gdshader"

const SLIDES: Array[Dictionary] = [
	{
		"tag": "ARQUIVO CLASSIFICADO — INTELIGÊNCIA // 21:18",
		"title": "ATAQUES NÃO COORDENADOS",
		"text": "O colapso não veio de uma guerra declarada. Ogivas começaram a cair em ataques isolados e sem comando central — sabotagem, pânico político e ordens contraditórias rasgaram o céu.",
		"duration": 5.4
	},
	{
		"tag": "ALERTA CRÍTICO — COMPLEXO SUBTERRÂNEO // 21:34",
		"title": "A ARCA DA CIDADE FOI ATINGIDA",
		"text": "Os silos e arcas civis eram a última esperança da população. Há vinte minutos, um impacto direto destruiu a Arca principal da cidade e partiu o trem de evacuação nos trilhos.",
		"duration": 5.6
	},
	{
		"tag": "OPERADOR ISOLADO — EX-OFICIAL DA INTELIGÊNCIA",
		"title": "UM ÚNICO VAGÃO DANIFICADO",
		"text": "Você é um ex-militar da Inteligência preso no único vagão blindado que ainda se move. Os servidores de dados e o detector Geiger foram danificados: seus acessos a dossiês e bateria são estritamente limitados.",
		"duration": 6.0
	},
	{
		"tag": "PROTOCOLO DE EMERGÊNCIA — LINHA RESERVA #04",
		"title": "36 ESTAÇÕES. 8 VAGAS. ZERO MARGEM.",
		"text": "À frente nos trilhos existem 36 estações subterrâneas cheias de civis, maníacos, animais radioativos e infiltrados. Seu vagão comporta apenas 8 sobreviventes até a Arca Reserva #04.\nSe as vagas lotarem, o trem parte direto para a porta da Arca.",
		"duration": 6.5
	}
]

var _slide_idx: int = 0
var _slide_time: float = 0.0
var _time: float = 0.0
var _flash_alpha: float = 0.0
var _shake: float = 0.0
var _started_gate: bool = false
var _rng := RandomNumberGenerator.new()

var _vp_container: SubViewportContainer
var _viewport: SubViewport
var _art_canvas: Control

var _tag_lbl: Label
var _title_lbl: Label
var _body_lbl: RichTextLabel
var _dots_lbl: Label
var _btn_next: Button
var _btn_skip: Button


func _ready() -> void:
	_rng.randomize()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build_dithered_backdrop()
	_build_ui()
	_apply_slide(0)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed:
		if event.keycode == KEY_ESCAPE:
			_enter_phase1()
		elif event.keycode in [KEY_SPACE, KEY_ENTER, KEY_RIGHT]:
			_advance_slide()


func _build_dithered_backdrop() -> void:
	_vp_container = SubViewportContainer.new()
	_vp_container.set_anchors_preset(Control.PRESET_FULL_RECT)
	_vp_container.stretch = true
	if ResourceLoader.exists(DITHER_SHADER_PATH):
		var sh := load(DITHER_SHADER_PATH) as Shader
		if sh != null:
			var sm := ShaderMaterial.new()
			sm.shader = sh
			sm.set_shader_parameter("dither_strength", 0.09)
			sm.set_shader_parameter("color_levels", 14.0)
			sm.set_shader_parameter("pixel_scale", 2.0)
			sm.set_shader_parameter("grain_strength", 0.05)
			sm.set_shader_parameter("vignette_strength", 0.42)
			_vp_container.material = sm
	add_child(_vp_container)

	_viewport = SubViewport.new()
	_viewport.size = Vector2i(720, 1560)
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_vp_container.add_child(_viewport)

	_art_canvas = Control.new()
	_art_canvas.size = Vector2(720, 1560)
	_art_canvas.draw.connect(_draw_lore_artwork)
	_viewport.add_child(_art_canvas)


func _build_ui() -> void:
	var top_strip := SkeuoUI.make_panel(Vector2(0, 0), Vector2(720, 92), "riveted", Color(0.90, 0.88, 0.86))
	add_child(top_strip)
	add_child(SkeuoUI.make_hazard_strip(Vector2(0, 88), Vector2(720, 6), 0.82))

	_tag_lbl = Label.new()
	_tag_lbl.position = Vector2(18, 38)
	_tag_lbl.size = Vector2(512, 34)
	_tag_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_tag_lbl.add_theme_font_size_override("font_size", 17)
	_tag_lbl.add_theme_color_override("font_color", Color(0.98, 0.72, 0.28))
	_tag_lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.02, 0.9))
	_tag_lbl.add_theme_constant_override("outline_size", 2)
	add_child(_tag_lbl)

	_btn_skip = SkeuoUI.make_button("PULAR >>", Vector2(544, 34), Vector2(160, 44), "steel", Color(0.92, 0.94, 0.90), 17)
	_btn_skip.pressed.connect(_enter_phase1)
	add_child(_btn_skip)

	# Caixa narrativa inferior vertical em aço rebitado + CRT (720x1560)
	var box := SkeuoUI.make_panel(Vector2(16, 876), Vector2(688, 666), "riveted")
	add_child(box)
	box.add_child(SkeuoUI.make_hazard_strip(Vector2(14, 8), Vector2(660, 7), 0.82))

	var crt := SkeuoUI.make_panel(Vector2(20, 26), Vector2(648, 496), "crt_green")
	box.add_child(crt)

	_title_lbl = Label.new()
	_title_lbl.position = Vector2(20, 20)
	_title_lbl.size = Vector2(608, 74)
	_title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_title_lbl.add_theme_font_size_override("font_size", 30)
	_title_lbl.add_theme_color_override("font_color", Color(0.98, 0.82, 0.34))
	crt.add_child(_title_lbl)

	_body_lbl = RichTextLabel.new()
	_body_lbl.position = Vector2(20, 102)
	_body_lbl.size = Vector2(608, 336)
	_body_lbl.bbcode_enabled = true
	_body_lbl.add_theme_font_size_override("normal_font_size", 24)
	_body_lbl.add_theme_color_override("default_color", Color(0.78, 0.98, 0.82))
	crt.add_child(_body_lbl)

	_dots_lbl = Label.new()
	_dots_lbl.position = Vector2(20, 450)
	_dots_lbl.size = Vector2(608, 30)
	_dots_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_dots_lbl.add_theme_font_size_override("font_size", 17)
	_dots_lbl.add_theme_color_override("font_color", Color(0.68, 0.84, 0.72))
	crt.add_child(_dots_lbl)

	_btn_next = SkeuoUI.make_button("PRÓXIMO REGISTRO ->", Vector2(24, 544), Vector2(640, 98), "amber", Color(1.0, 0.96, 0.84), 23)
	_btn_next.pressed.connect(_advance_slide)
	box.add_child(_btn_next)


func _apply_slide(idx: int) -> void:
	_slide_idx = idx
	_slide_time = 0.0
	var s: Dictionary = SLIDES[idx]
	_tag_lbl.text = String(s["tag"])
	_title_lbl.text = String(s["title"])
	_body_lbl.text = String(s["text"])
	_dots_lbl.text = "REGISTRO %d / %d  —  Toque abaixo para avançar" % [idx + 1, SLIDES.size()]

	if idx == SLIDES.size() - 1:
		_title_lbl.text = "%d ESTAÇÕES. %d VAGAS. ZERO MARGEM." % [GameState.TOTAL_STATIONS, GameState.MAX_ARK_SLOTS]
		_body_lbl.text = "À frente nos trilhos existem %d estações subterrâneas cheias de civis, maníacos, animais radioativos e infiltrados. Seu vagão comporta apenas %d sobreviventes até a Arca Reserva #04.\nSe as vagas lotarem, o trem parte direto para a porta da Arca." % [GameState.TOTAL_STATIONS, GameState.MAX_ARK_SLOTS]
		_btn_next.text = "ASSUMIR O VAGÃO (%d ESTAÇÕES) ->" % GameState.TOTAL_STATIONS
		SkeuoUI.style_button(_btn_next, "green", Color(0.94, 1.0, 0.96), 22)
	else:
		_btn_next.text = "PRÓXIMO REGISTRO ->"
		SkeuoUI.style_button(_btn_next, "amber", Color(1.0, 0.96, 0.84), 23)

	if idx == 0:
		AudioManager.play_siren_pulse()
	elif idx == 1:
		if not SaveManager.reduce_motion:
			_flash_alpha = 0.88
			_shake = 14.0
		AudioManager.play_distant_explosion()
		AudioManager.vibrate(120)
	elif idx == 2:
		AudioManager.play_data_beep(0.85)
	elif idx == 3:
		AudioManager.play_rail_move()


func _advance_slide() -> void:
	if _started_gate:
		return
	AudioManager.play_click()
	if _slide_idx + 1 >= SLIDES.size():
		_enter_phase1()
	else:
		_apply_slide(_slide_idx + 1)


func _enter_phase1() -> void:
	if _started_gate:
		return
	_started_gate = true
	SaveManager.mark_intro_seen()
	AudioManager.play_door_slam()
	get_tree().change_scene_to_file("res://scenes/phase1_gate/gate_scene.tscn")


func _process(delta: float) -> void:
	_time += delta
	_slide_time += delta
	if _flash_alpha > 0.0:
		_flash_alpha = maxf(_flash_alpha - delta * 1.4, 0.0)
	if _shake > 0.1:
		_shake = lerpf(_shake, 0.0, delta * 4.0)

	var cur_dur: float = float(SLIDES[_slide_idx]["duration"])
	if _slide_time >= cur_dur and _slide_idx < SLIDES.size() - 1:
		_apply_slide(_slide_idx + 1)

	if _art_canvas != null:
		_art_canvas.queue_redraw()


func _draw_lore_artwork() -> void:
	var c: Control = _art_canvas
	var w: float = 720.0
	var h: float = 876.0
	var sh := Vector2(_rng.randf_range(-_shake, _shake), _rng.randf_range(-_shake, _shake))

	c.draw_rect(Rect2(0, 0, w, 1560.0), Color(0.04, 0.04, 0.045))

	match _slide_idx:
		0:
			_draw_scene_uncoordinated_strikes(c, w, h, sh)
		1:
			_draw_scene_city_ark_attacked(c, w, h, sh)
		2:
			_draw_scene_damaged_intel_wagon(c, w, h, sh)
		_:
			_draw_scene_36_stations_mission(c, w, h, sh)

	for i in range(42):
		var ax: float = fmod(float(i) * 71.0 + sin(_time + float(i)) * 18.0, w)
		var ay: float = fmod(float(i) * 53.0 + _time * (34.0 + float(i % 4) * 14.0), h)
		c.draw_rect(Rect2(ax, ay, 3, 3), Color(0.76, 0.70, 0.60, 0.28))

	if _flash_alpha > 0.01:
		c.draw_rect(Rect2(0, 0, w, 1560.0), Color(1.0, 0.88, 0.68, _flash_alpha))


func _draw_scene_uncoordinated_strikes(c: Control, w: float, h: float, sh: Vector2) -> void:
	c.draw_rect(Rect2(0, 92, w, h - 92), Color(0.14, 0.11, 0.10))
	c.draw_rect(Rect2(0, 380, w, h - 380), Color(0.24, 0.14, 0.09))

	var blasts: Array = [
		[165.0, 500.0, 0.0, 86.0],
		[415.0, 450.0, 1.8, 110.0],
		[595.0, 530.0, 3.1, 74.0]
	]
	for b in blasts:
		var bx: float = float(b[0]) + sh.x
		var by: float = float(b[1]) + sh.y
		var pulse: float = 0.5 + 0.5 * sin(_time * 2.4 + float(b[2]))
		var rad: float = float(b[3])
		c.draw_circle(Vector2(bx, by), rad * 1.45, Color(0.95, 0.42, 0.14, 0.18 + 0.12 * pulse))
		c.draw_rect(Rect2(bx - 18, by, 36, 320), Color(0.26, 0.18, 0.14, 0.85))
		c.draw_circle(Vector2(bx, by - 14), rad * 0.72, Color(0.32, 0.22, 0.18, 0.90))
		c.draw_circle(Vector2(bx, by - 6), rad * 0.42, Color(0.96, 0.62, 0.22, 0.45 + 0.25 * pulse))

	for i in range(18):
		var bw: float = 34.0 + float((i * 23) % 38)
		var bh: float = 130.0 + float((i * 59) % 230)
		var bx: float = float(i) * 44.0 - 8.0 + sh.x
		c.draw_rect(Rect2(bx, h - bh + sh.y, bw, bh), Color(0.05, 0.05, 0.055))


func _draw_scene_city_ark_attacked(c: Control, w: float, h: float, sh: Vector2) -> void:
	c.draw_rect(Rect2(0, 92, w, h - 92), Color(0.09, 0.07, 0.065))
	var fire_p: float = 0.5 + 0.5 * sin(_time * 7.0)
	c.draw_circle(Vector2(360, 460) + sh, 270.0, Color(0.90, 0.30, 0.10, 0.22 + 0.12 * fire_p))
	c.draw_rect(Rect2(90 + sh.x, 260 + sh.y, 540, 390), Color(0.14, 0.14, 0.145))
	c.draw_rect(Rect2(90 + sh.x, 260 + sh.y, 540, 390), Color(0.32, 0.26, 0.22), false, 4.0)
	c.draw_line(Vector2(300, 260) + sh, Vector2(355, 405) + sh, Color(0.98, 0.44, 0.14), 9.0)
	c.draw_line(Vector2(355, 405) + sh, Vector2(325, 560) + sh, Color(0.98, 0.32, 0.10), 7.0)
	c.draw_line(Vector2(355, 405) + sh, Vector2(445, 490) + sh, Color(0.96, 0.52, 0.16), 6.0)
	c.draw_rect(Rect2(40 + sh.x, 660 + sh.y, 190, 92), Color(0.24, 0.12, 0.10))
	c.draw_rect(Rect2(250 + sh.x, 685 + sh.y, 200, 84), Color(0.18, 0.14, 0.13))
	c.draw_rect(Rect2(476 + sh.x, 666 + sh.y, 210, 92), Color(0.38, 0.12, 0.10))
	c.draw_rect(Rect2(678 + sh.x, 696 + sh.y, 12, 20), Color(0.98, 0.80, 0.32))


func _draw_scene_damaged_intel_wagon(c: Control, w: float, h: float, sh: Vector2) -> void:
	c.draw_rect(Rect2(0, 92, w, h - 92), Color(0.055, 0.06, 0.06))
	c.draw_rect(Rect2(36, 150, 648, 640), Color(0.10, 0.105, 0.11))
	c.draw_rect(Rect2(36, 150, 648, 640), Color(0.28, 0.22, 0.18), false, 3.0)
	var tx: float = 100.0
	var ty: float = 200.0
	c.draw_rect(Rect2(tx, ty, 520, 270), Color(0.04, 0.07, 0.06))
	c.draw_rect(Rect2(tx, ty, 520, 270), Color(0.26, 0.48, 0.34), false, 3.0)
	for row in range(7):
		var bw: float = 170.0 + float((row * 53) % 280)
		var flick: float = 0.65 if sin(_time * 9.0 + float(row)) > -0.3 else 0.15
		c.draw_rect(Rect2(tx + 24, ty + 28 + row * 32, bw, 13), Color(0.32, 0.86, 0.50, flick))
	if sin(_time * 17.0) > 0.45:
		c.draw_circle(Vector2(tx + 498, ty + 230), 22.0, Color(0.98, 0.82, 0.32, 0.78))
	c.draw_circle(Vector2(360, 560), 58.0, Color(0.04, 0.045, 0.05))
	c.draw_rect(Rect2(246, 618, 228, 240), Color(0.05, 0.055, 0.06))
	c.draw_rect(Rect2(296, 672, 36, 16), Color(0.86, 0.64, 0.22))


func _draw_scene_36_stations_mission(c: Control, w: float, h: float, sh: Vector2) -> void:
	c.draw_rect(Rect2(0, 92, w, h - 92), Color(0.05, 0.055, 0.055))
	var track_y: float = 480.0
	c.draw_line(Vector2(44, track_y), Vector2(676, track_y), Color(0.46, 0.40, 0.32), 6.0)
	for i in range(36):
		var sx: float = lerpf(56.0, 570.0, float(i) / 35.0)
		var lit: bool = i <= int(fmod(_time * 8.5, 37.0))
		var col: Color = Color(0.96, 0.68, 0.22) if lit else Color(0.24, 0.26, 0.26)
		c.draw_circle(Vector2(sx, track_y), 6.0 if lit else 3.8, col)
		if i % 6 == 0:
			c.draw_line(Vector2(sx, track_y - 30), Vector2(sx, track_y + 30), Color(0.28, 0.26, 0.22), 2.5)

	var cart_x: float = lerpf(56.0, 540.0, fmod(_time * 0.18, 1.0))
	c.draw_rect(Rect2(cart_x - 36, track_y - 34, 72, 26), Color(0.48, 0.14, 0.12))
	c.draw_rect(Rect2(cart_x - 36, track_y - 34, 72, 26), Color(0.86, 0.68, 0.30), false, 2.5)

	c.draw_rect(Rect2(592, track_y - 66, 98, 132), Color(0.14, 0.18, 0.16))
	c.draw_rect(Rect2(592, track_y - 66, 98, 132), Color(0.36, 0.88, 0.56), false, 3.5)
