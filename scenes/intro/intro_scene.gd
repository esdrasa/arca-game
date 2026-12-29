extends Control

## Intro Narrativa Pré-Apocalíptica (4 atos com dithering retrô):
## Lore: Ex-militar da Inteligência em meio a ataques nucleares não coordenados;
## a Arca principal da cidade foi atacada e restou apenas 1 vagão danificado
## (12 vagas, terminal de dossiês com energia limitada) percorrendo 30 estações até a Arca Reserva.

const DITHER_SHADER_PATH: String = "res://shaders/dither_retro.gdshader"

const SLIDES: Array[Dictionary] = [
	{
		"tag": "ARQUIVO CLASSIFICADO — SETOR DE INTELIGÊNCIA // 21:18",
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
		"text": "À frente nos trilhos existem 36 estações subterrâneas cheias de civis, invasores, animais radioativos e infiltrados. Seu vagão comporta apenas 8 sobreviventes até a Arca Reserva #04.\nSe as vagas lotarem, o trem parte direto para a porta da Arca.",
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
	_viewport.size = Vector2i(1280, 720)
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_vp_container.add_child(_viewport)

	_art_canvas = Control.new()
	_art_canvas.size = Vector2(1280, 720)
	_art_canvas.draw.connect(_draw_lore_artwork)
	_viewport.add_child(_art_canvas)


func _build_ui() -> void:
	# Tarja superior metálica rebitada de dossiê militar + faixa de perigo
	var top_strip := SkeuoUI.make_panel(Vector2(0, 0), Vector2(1280, 56), "riveted", Color(0.90, 0.88, 0.86))
	add_child(top_strip)
	add_child(SkeuoUI.make_hazard_strip(Vector2(0, 52), Vector2(1280, 5), 0.80))

	_tag_lbl = Label.new()
	_tag_lbl.position = Vector2(36, 15)
	_tag_lbl.size = Vector2(960, 26)
	_tag_lbl.add_theme_font_size_override("font_size", 15)
	_tag_lbl.add_theme_color_override("font_color", Color(0.98, 0.72, 0.28))
	_tag_lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.02, 0.9))
	_tag_lbl.add_theme_constant_override("outline_size", 2)
	add_child(_tag_lbl)

	_btn_skip = SkeuoUI.make_button("PULAR INTRO >>", Vector2(1078, 9), Vector2(180, 38), "steel", Color(0.90, 0.92, 0.86), 14)
	_btn_skip.pressed.connect(_enter_phase1)
	add_child(_btn_skip)

	# Caixa narrativa inferior em estilo terminal militar blindado (chassi rebitado + CRT!)
	var box := SkeuoUI.make_panel(Vector2(70, 456), Vector2(1140, 236), "riveted")
	add_child(box)

	var crt := SkeuoUI.make_panel(Vector2(20, 18), Vector2(1100, 144), "crt_green")
	box.add_child(crt)

	_title_lbl = Label.new()
	_title_lbl.position = Vector2(20, 12)
	_title_lbl.size = Vector2(1060, 34)
	_title_lbl.add_theme_font_size_override("font_size", 24)
	_title_lbl.add_theme_color_override("font_color", Color(0.98, 0.82, 0.34))
	crt.add_child(_title_lbl)

	_body_lbl = RichTextLabel.new()
	_body_lbl.position = Vector2(20, 50)
	_body_lbl.size = Vector2(1060, 84)
	_body_lbl.bbcode_enabled = true
	_body_lbl.add_theme_font_size_override("normal_font_size", 18)
	_body_lbl.add_theme_color_override("default_color", Color(0.72, 0.98, 0.76))
	crt.add_child(_body_lbl)

	_dots_lbl = Label.new()
	_dots_lbl.position = Vector2(24, 180)
	_dots_lbl.size = Vector2(460, 28)
	_dots_lbl.add_theme_font_size_override("font_size", 14)
	_dots_lbl.add_theme_color_override("font_color", Color(0.84, 0.82, 0.74))
	box.add_child(_dots_lbl)

	_btn_next = SkeuoUI.make_button("PRÓXIMO REGISTRO ->", Vector2(768, 170), Vector2(352, 48), "amber", Color(1.0, 0.94, 0.76), 16)
	_btn_next.pressed.connect(_advance_slide)
	box.add_child(_btn_next)


func _apply_slide(idx: int) -> void:
	_slide_idx = idx
	_slide_time = 0.0
	var s: Dictionary = SLIDES[idx]
	_tag_lbl.text = String(s["tag"])
	_title_lbl.text = String(s["title"])
	_body_lbl.text = String(s["text"])
	_dots_lbl.text = "REGISTRO %d / %d  —  Pressione ESPAÇO para avançar" % [idx + 1, SLIDES.size()]

	if idx == SLIDES.size() - 1:
		_btn_next.text = "ASSUMIR O VAGÃO (36 ESTAÇÕES) ->"
	else:
		_btn_next.text = "PRÓXIMO REGISTRO ->"

	if idx == 0:
		AudioManager.play_siren_pulse()
	elif idx == 1:
		_flash_alpha = 0.88
		_shake = 14.0
		AudioManager.play_distant_explosion()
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
	AudioManager.play_door_slam()
	get_tree().change_scene_to_file("res://scenes/phase1_gate/gate_scene.tscn")


func _process(delta: float) -> void:
	_time += delta
	_slide_time += delta
	if _flash_alpha > 0.0:
		_flash_alpha = maxf(_flash_alpha - delta * 1.4, 0.0)
	if _shake > 0.1:
		_shake = lerpf(_shake, 0.0, delta * 4.0)

	# Avanço automático suave caso o jogador apenas assista
	var cur_dur: float = float(SLIDES[_slide_idx]["duration"])
	if _slide_time >= cur_dur and _slide_idx < SLIDES.size() - 1:
		_apply_slide(_slide_idx + 1)

	if _art_canvas != null:
		_art_canvas.queue_redraw()


func _draw_lore_artwork() -> void:
	var c: Control = _art_canvas
	var w: float = 1280.0
	var h: float = 720.0
	var sh := Vector2(_rng.randf_range(-_shake, _shake), _rng.randf_range(-_shake, _shake))

	c.draw_rect(Rect2(0, 0, w, h), Color(0.04, 0.04, 0.045))

	match _slide_idx:
		0:
			_draw_scene_uncoordinated_strikes(c, w, h, sh)
		1:
			_draw_scene_city_ark_attacked(c, w, h, sh)
		2:
			_draw_scene_damaged_intel_wagon(c, w, h, sh)
		_:
			_draw_scene_30_stations_mission(c, w, h, sh)

	# Cinzas caindo em todos os atos
	for i in range(36):
		var ax: float = fmod(float(i) * 89.0 + sin(_time + float(i)) * 18.0, w)
		var ay: float = fmod(float(i) * 53.0 + _time * (34.0 + float(i % 4) * 14.0), h)
		c.draw_rect(Rect2(ax, ay, 3, 3), Color(0.76, 0.70, 0.60, 0.28))

	if _flash_alpha > 0.01:
		c.draw_rect(Rect2(0, 0, w, h), Color(1.0, 0.88, 0.68, _flash_alpha))


func _draw_scene_uncoordinated_strikes(c: Control, w: float, h: float, sh: Vector2) -> void:
	# Céu pré-apocalíptico cinza-âmbar com clarões isolados em vários pontos do horizonte
	c.draw_rect(Rect2(0, 56, w, 410), Color(0.14, 0.11, 0.10))
	c.draw_rect(Rect2(0, 210, w, 250), Color(0.24, 0.14, 0.09))

	# 3 cogumelos / clarões nucleares distantes em tempos dessincronizados (ataques não coordenados!)
	var blasts: Array = [
		[290.0, 290.0, 0.0, 74.0],
		[760.0, 275.0, 1.8, 92.0],
		[1040.0, 300.0, 3.1, 64.0]
	]
	for b in blasts:
		var bx: float = float(b[0]) + sh.x
		var by: float = float(b[1]) + sh.y
		var pulse: float = 0.5 + 0.5 * sin(_time * 2.4 + float(b[2]))
		var rad: float = float(b[3])
		c.draw_circle(Vector2(bx, by), rad * 1.45, Color(0.95, 0.42, 0.14, 0.18 + 0.12 * pulse))
		c.draw_rect(Rect2(bx - 16, by, 32, 160), Color(0.26, 0.18, 0.14, 0.85))
		c.draw_circle(Vector2(bx, by - 12), rad * 0.72, Color(0.32, 0.22, 0.18, 0.90))
		c.draw_circle(Vector2(bx, by - 6), rad * 0.42, Color(0.96, 0.62, 0.22, 0.45 + 0.25 * pulse))

	# Silhueta escura do skyline da cidade
	for i in range(28):
		var bw: float = 34.0 + float((i * 23) % 44)
		var bh: float = 70.0 + float((i * 59) % 150)
		var bx: float = float(i) * 48.0 - 10.0 + sh.x
		c.draw_rect(Rect2(bx, 464 - bh + sh.y, bw, bh), Color(0.05, 0.05, 0.055))


func _draw_scene_city_ark_attacked(c: Control, w: float, h: float, sh: Vector2) -> void:
	# Entrada do grande Silo/Arca da cidade destruída, em chamas e com o trem partido nos trilhos
	c.draw_rect(Rect2(0, 56, w, 410), Color(0.09, 0.07, 0.065))
	# Cratera / incêndio na estrutura do silo
	var fire_p: float = 0.5 + 0.5 * sin(_time * 7.0)
	c.draw_circle(Vector2(640, 250) + sh, 220.0, Color(0.90, 0.30, 0.10, 0.22 + 0.12 * fire_p))
	# Domo blindado rachado da Arca da cidade
	c.draw_rect(Rect2(340 + sh.x, 160 + sh.y, 600, 270), Color(0.14, 0.14, 0.145))
	c.draw_rect(Rect2(340 + sh.x, 160 + sh.y, 600, 270), Color(0.32, 0.26, 0.22), false, 4.0)
	# Rachadura gigante ardendo em brasas no concreto
	c.draw_line(Vector2(560, 160) + sh, Vector2(610, 255) + sh, Color(0.98, 0.44, 0.14), 8.0)
	c.draw_line(Vector2(610, 255) + sh, Vector2(585, 345) + sh, Color(0.98, 0.32, 0.10), 6.0)
	c.draw_line(Vector2(610, 255) + sh, Vector2(695, 305) + sh, Color(0.96, 0.52, 0.16), 5.0)
	# Vagões descarrilados e em fumaça na base
	c.draw_rect(Rect2(140 + sh.x, 360 + sh.y, 230, 74), Color(0.24, 0.12, 0.10))
	c.draw_rect(Rect2(430 + sh.x, 380 + sh.y, 240, 68), Color(0.18, 0.14, 0.13))
	c.draw_rect(Rect2(810 + sh.x, 366 + sh.y, 260, 74), Color(0.34, 0.12, 0.10)) # O único vagão sobrevivente!
	c.draw_rect(Rect2(1062 + sh.x, 388 + sh.y, 12, 16), Color(0.98, 0.80, 0.32))


func _draw_scene_damaged_intel_wagon(c: Control, w: float, h: float, sh: Vector2) -> void:
	# Interior escuro do vagão danificado: terminal faiscando + distintivo militar + silhueta do operador
	c.draw_rect(Rect2(0, 56, w, 410), Color(0.055, 0.06, 0.06))
	# Paredes metálicas do vagão
	c.draw_rect(Rect2(120, 90, 1040, 340), Color(0.10, 0.105, 0.11))
	c.draw_rect(Rect2(120, 90, 1040, 340), Color(0.28, 0.22, 0.18), false, 3.0)
	# Terminal de inteligência danificado à direita com faíscas e texto verde piscando
	var tx: float = 700.0
	var ty: float = 136.0
	c.draw_rect(Rect2(tx, ty, 380, 220), Color(0.04, 0.07, 0.06))
	c.draw_rect(Rect2(tx, ty, 380, 220), Color(0.26, 0.48, 0.34), false, 3.0)
	for row in range(7):
		var bw: float = 120.0 + float((row * 53) % 200)
		var flick: float = 0.65 if sin(_time * 9.0 + float(row)) > -0.3 else 0.15
		c.draw_rect(Rect2(tx + 22, ty + 24 + row * 26, bw, 10), Color(0.32, 0.86, 0.50, flick))
	# Faísca elétrica no fio rompido do terminal!
	if sin(_time * 17.0) > 0.45:
		c.draw_circle(Vector2(tx + 360, ty + 190), 18.0, Color(0.98, 0.82, 0.32, 0.75))
	# Silhueta do ex-militar da inteligência olhando o terminal
	c.draw_circle(Vector2(420, 230), 42.0, Color(0.04, 0.045, 0.05))
	c.draw_rect(Rect2(340, 272, 160, 180), Color(0.05, 0.055, 0.06))
	# Insígnia da Inteligência no peito
	c.draw_rect(Rect2(372, 312, 26, 12), Color(0.86, 0.64, 0.22))


func _draw_scene_30_stations_mission(c: Control, w: float, h: float, sh: Vector2) -> void:
	# Mapa esquemático grunge da linha subterrânea com 30 estações convergindo para a Arca Reserva #04
	c.draw_rect(Rect2(0, 56, w, 410), Color(0.05, 0.055, 0.055))
	var track_y: float = 278.0
	c.draw_line(Vector2(80, track_y), Vector2(1180, track_y), Color(0.46, 0.40, 0.32), 5.0)
	# 30 pontos representando as 30 estações ao longo da linha!
	for i in range(30):
		var sx: float = lerpf(100.0, 1080.0, float(i) / 29.0)
		var lit: bool = i <= int(fmod(_time * 7.5, 31.0))
		var col: Color = Color(0.96, 0.68, 0.22) if lit else Color(0.24, 0.26, 0.26)
		c.draw_circle(Vector2(sx, track_y), 6.0 if lit else 4.0, col)
		if i % 5 == 0:
			c.draw_line(Vector2(sx, track_y - 26), Vector2(sx, track_y + 26), Color(0.28, 0.26, 0.22), 2.0)

	# Ícone do vagão único com 12 vagas avançando no trilho
	var cart_x: float = lerpf(100.0, 1020.0, fmod(_time * 0.18, 1.0))
	c.draw_rect(Rect2(cart_x - 32, track_y - 28, 64, 22), Color(0.48, 0.14, 0.12))
	c.draw_rect(Rect2(cart_x - 32, track_y - 28, 64, 22), Color(0.86, 0.68, 0.30), false, 2.0)

	# Destino final: ARCA RESERVA #04
	c.draw_rect(Rect2(1110, track_y - 54, 100, 108), Color(0.14, 0.18, 0.16))
	c.draw_rect(Rect2(1110, track_y - 54, 100, 108), Color(0.36, 0.88, 0.56), false, 3.0)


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
