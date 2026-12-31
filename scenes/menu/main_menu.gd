extends Control

## Menu Principal v1.0 — A ARCA (Protocolo Reserva #04)
## - Fundo atmosférico em dithering PS1/PS2 com túnel industrial, cinzas nucleares,
##   clarões distantes e French Doors entreabertas que fecham ao iniciar a partida
## - Console skeuomórfico aparafusado com título CRT fósforo verde, osciloscópio vivo,
##   medidor VU de radiação âmbar, Manual de Campo e Opções de Áudio/Tela.

const DITHER_SHADER_PATH: String = "res://shaders/dither_retro.gdshader"
const BG_TEX_PATH: String = "res://assets/textures/stations/station_tunnel_industrial.jpg"
const SILHOUETTE_PATHS: Array[String] = [
	"res://assets/textures/chars/char_father_child.png",
	"res://assets/textures/chars/char_scientist_f.png",
	"res://assets/textures/chars/char_professor_m.png",
	"res://assets/textures/chars/char_religious_f.png"
]

var _time: float = 0.0
var _door_open: float = 0.62
var _blast_flash: float = 0.0
var _next_blast: float = 6.5
var _shake: float = 0.0
var _starting: bool = false
var _sil_idx: int = 0
var _sil_timer: float = 0.0
var _rng := RandomNumberGenerator.new()

var _bg_tex: Texture2D
var _door_l_tex: Texture2D
var _door_r_tex: Texture2D
var _steel_tex: Texture2D
var _hazard_tex: Texture2D
var _vu_tex: Texture2D
var _knob_tex: Texture2D
var _led_g_on: Texture2D
var _led_r_on: Texture2D
var _led_a_on: Texture2D
var _sil_textures: Array[Texture2D] = []

var _vp_container: SubViewportContainer
var _viewport: SubViewport
var _bg_canvas: Control
var _hardware_overlay: Control

var _manual_modal: Control
var _options_modal: Control
var _btn_mute: Button
var _btn_fullscreen: Button
var _vol_slider: HSlider
var _vol_value_lbl: Label


func _ready() -> void:
	_rng.randomize()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_load_assets()
	_build_dithered_background()
	_build_menu_console()
	_build_manual_modal()
	_build_options_modal()


func _unhandled_input(event: InputEvent) -> void:
	if _starting:
		return
	if event is InputEventKey and event.pressed:
		if event.keycode == KEY_ESCAPE:
			if _manual_modal.visible:
				_manual_modal.visible = false
				AudioManager.play_click()
			elif _options_modal.visible:
				_options_modal.visible = false
				AudioManager.play_click()
		elif event.keycode == KEY_F11:
			_toggle_fullscreen()


func _load_assets() -> void:
	if ResourceLoader.exists(BG_TEX_PATH):
		_bg_tex = load(BG_TEX_PATH) as Texture2D
	_door_l_tex = SkeuoUI.tex("tex_french_door_left.png")
	_door_r_tex = SkeuoUI.tex("tex_french_door_right.png")
	_steel_tex = SkeuoUI.tex("tex_riveted_rust_steel.png")
	_hazard_tex = SkeuoUI.tex("tex_hazard_grunge.png")
	_vu_tex = SkeuoUI.tex("tex_vu_geiger_face.png")
	_knob_tex = SkeuoUI.tex("knob_rotary.png")
	_led_g_on = SkeuoUI.tex("led_green_on.png")
	_led_r_on = SkeuoUI.tex("led_red_on.png")
	_led_a_on = SkeuoUI.tex("led_amber_on.png")
	_sil_textures.clear()
	for p: String in SILHOUETTE_PATHS:
		if ResourceLoader.exists(p):
			var t := load(p) as Texture2D
			if t != null:
				_sil_textures.append(t)


func _build_dithered_background() -> void:
	_vp_container = SubViewportContainer.new()
	_vp_container.set_anchors_preset(Control.PRESET_FULL_RECT)
	_vp_container.stretch = true
	if ResourceLoader.exists(DITHER_SHADER_PATH):
		var sh := load(DITHER_SHADER_PATH) as Shader
		if sh != null:
			var sm := ShaderMaterial.new()
			sm.shader = sh
			sm.set_shader_parameter("dither_strength", 0.085)
			sm.set_shader_parameter("color_levels", 15.0)
			sm.set_shader_parameter("pixel_scale", 2.0)
			sm.set_shader_parameter("grain_strength", 0.048)
			sm.set_shader_parameter("vignette_strength", 0.44)
			_vp_container.material = sm
	add_child(_vp_container)

	_viewport = SubViewport.new()
	_viewport.size = Vector2i(1280, 720)
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_vp_container.add_child(_viewport)

	_bg_canvas = Control.new()
	_bg_canvas.size = Vector2(1280, 720)
	_bg_canvas.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_bg_canvas.draw.connect(_draw_atmospheric_backdrop)
	_viewport.add_child(_bg_canvas)


func _build_menu_console() -> void:
	# Tarja superior metálica de terminal militar
	var top_bar := SkeuoUI.make_panel(Vector2(0, 0), Vector2(1280, 44), "riveted", Color(0.88, 0.86, 0.84))
	add_child(top_bar)
	add_child(SkeuoUI.make_hazard_strip(Vector2(0, 41), Vector2(1280, 5), 0.82))

	var top_lbl := Label.new()
	top_lbl.position = Vector2(24, 11)
	top_lbl.size = Vector2(820, 24)
	top_lbl.add_theme_font_size_override("font_size", 13)
	top_lbl.add_theme_color_override("font_color", Color(0.96, 0.74, 0.28))
	top_lbl.text = "SISTEMA DE EVACUAÇÃO SUBTERRÂNEA  //  LINHA RESERVA #04  //  TERMINAL DE INTELIGÊNCIA"
	add_child(top_lbl)

	var ver_lbl := Label.new()
	ver_lbl.position = Vector2(1010, 11)
	ver_lbl.size = Vector2(246, 24)
	ver_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	ver_lbl.add_theme_font_size_override("font_size", 13)
	ver_lbl.add_theme_color_override("font_color", Color(0.48, 0.96, 0.58))
	ver_lbl.text = "VERSÃO 1.0  •  STATUS: CRÍTICO"
	add_child(ver_lbl)

	# Painel principal esquerdo-central em aço rebitado (chassi industrial)
	var console := SkeuoUI.make_panel(Vector2(48, 76), Vector2(548, 594), "riveted", Color(0.96, 0.94, 0.92, 0.97))
	add_child(console)
	console.add_child(SkeuoUI.make_hazard_strip(Vector2(16, 8), Vector2(516, 8), 0.85))
	console.add_child(SkeuoUI.make_hazard_strip(Vector2(16, 578), Vector2(516, 8), 0.85))

	# Monitor CRT principal do Título "A ARCA"
	var title_crt := SkeuoUI.make_panel(Vector2(22, 26), Vector2(504, 174), "crt_green")
	console.add_child(title_crt)

	var tag_lbl := Label.new()
	tag_lbl.position = Vector2(20, 16)
	tag_lbl.size = Vector2(464, 22)
	tag_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tag_lbl.add_theme_font_size_override("font_size", 13)
	tag_lbl.add_theme_color_override("font_color", Color(0.96, 0.72, 0.28))
	tag_lbl.text = "☢  PROTOCOLO DE EMERGÊNCIA NUCLEAR  ☢"
	title_crt.add_child(tag_lbl)

	var title_lbl := Label.new()
	title_lbl.position = Vector2(20, 40)
	title_lbl.size = Vector2(464, 68)
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.add_theme_font_size_override("font_size", 56)
	title_lbl.add_theme_color_override("font_color", Color(0.56, 1.0, 0.66))
	title_lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.14, 0.06, 0.95))
	title_lbl.add_theme_constant_override("outline_size", 4)
	title_lbl.text = "A ARCA"
	title_crt.add_child(title_lbl)

	var sub_lbl := Label.new()
	sub_lbl.position = Vector2(24, 114)
	sub_lbl.size = Vector2(456, 44)
	sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub_lbl.add_theme_font_size_override("font_size", 14)
	sub_lbl.add_theme_color_override("font_color", Color(0.76, 0.94, 0.78))
	sub_lbl.text = "36 Estações. 8 Vagas. Escolhas morais, intriga política e sobrevivência nuclear."
	title_crt.add_child(sub_lbl)

	# Sub-painel de hardware vivo (Osciloscópio + Medidor VU de Radiação + Knobs + LEDs!)
	_hardware_overlay = Control.new()
	_hardware_overlay.position = Vector2(22, 208)
	_hardware_overlay.size = Vector2(504, 96)
	_hardware_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hardware_overlay.draw.connect(_draw_console_instruments)
	console.add_child(_hardware_overlay)

	# Botões principais de alto contraste
	var btn_start := SkeuoUI.make_button("▶  INICIAR EXPEDIÇÃO (COM INTRO)", Vector2(28, 316), Vector2(492, 58), "green", Color(0.92, 1.0, 0.94), 18)
	btn_start.pressed.connect(_on_start_with_intro)
	console.add_child(btn_start)

	var btn_direct := SkeuoUI.make_button("⚡  IR DIRETO AOS TRILHOS (FASE 1)", Vector2(28, 384), Vector2(492, 48), "amber", Color(1.0, 0.96, 0.86), 15)
	btn_direct.pressed.connect(_on_start_direct)
	console.add_child(btn_direct)

	var btn_manual := SkeuoUI.make_button("📖  MANUAL DE CAMPO", Vector2(28, 442), Vector2(240, 46), "steel", Color(0.92, 0.96, 0.94), 14)
	btn_manual.pressed.connect(func() -> void:
		AudioManager.play_click()
		_options_modal.visible = false
		_manual_modal.visible = true
	)
	console.add_child(btn_manual)

	var btn_options := SkeuoUI.make_button("⚙  OPÇÕES & ÁUDIO", Vector2(280, 442), Vector2(240, 46), "steel", Color(0.92, 0.96, 0.94), 14)
	btn_options.pressed.connect(func() -> void:
		AudioManager.play_click()
		_manual_modal.visible = false
		_refresh_options_ui()
		_options_modal.visible = true
	)
	console.add_child(btn_options)

	var btn_quit := SkeuoUI.make_button("✕  ENCERRAR SISTEMA", Vector2(28, 502), Vector2(492, 46), "red", Color(1.0, 0.92, 0.90), 15)
	btn_quit.pressed.connect(func() -> void:
		AudioManager.play_door_slam()
		await get_tree().create_timer(0.18).timeout
		get_tree().quit()
	)
	console.add_child(btn_quit)

	# Rodapé discreto no canto inferior direito
	var footer := Label.new()
	footer.position = Vector2(640, 682)
	footer.size = Vector2(618, 26)
	footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	footer.add_theme_font_size_override("font_size", 13)
	footer.add_theme_color_override("font_color", Color(0.76, 0.80, 0.74, 0.88))
	footer.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.02, 0.95))
	footer.add_theme_constant_override("outline_size", 2)
	footer.text = "DICA: Na Fase 1, use [ZOOM ROSTO] para inspecionar sintomas e [ESPAÇO] contra Cachorro, Rato ou Maníaco."
	add_child(footer)


func _build_manual_modal() -> void:
	_manual_modal = ColorRect.new()
	_manual_modal.color = Color(0.02, 0.025, 0.025, 0.84)
	_manual_modal.set_anchors_preset(Control.PRESET_FULL_RECT)
	_manual_modal.visible = false
	add_child(_manual_modal)

	var frame := SkeuoUI.make_panel(Vector2(170, 58), Vector2(940, 604), "riveted")
	_manual_modal.add_child(frame)
	frame.add_child(SkeuoUI.make_hazard_strip(Vector2(16, 8), Vector2(908, 7), 0.85))

	var crt := SkeuoUI.make_panel(Vector2(24, 24), Vector2(892, 496), "crt_green")
	frame.add_child(crt)

	var title := Label.new()
	title.position = Vector2(20, 14)
	title.size = Vector2(852, 34)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 23)
	title.add_theme_color_override("font_color", Color(0.98, 0.80, 0.34))
	title.text = "MANUAL DE CAMPO — PROTOCOLO RESERVA #04"
	crt.add_child(title)

	var body := RichTextLabel.new()
	body.position = Vector2(24, 54)
	body.size = Vector2(844, 424)
	body.bbcode_enabled = true
	body.add_theme_font_size_override("normal_font_size", 15)
	body.add_theme_color_override("default_color", Color(0.76, 0.98, 0.80))
	body.text = (
		"[color=#ffd166]ETAPA 1 — O VAGÃO NOS TRILHOS (36 ESTAÇÕES / 8 VAGAS)[/color]\n" +
		"• Você comanda o último vagão blindado até a Arca #04 antes da onda de choque nuclear.\n" +
		"• Bateria do [b]GEIGER (6)[/b] e acessos ao [b]DOSSIÊ (7)[/b] são limitados — economize-os!\n" +
		"• Use [color=#72efdd][b]ZOOM ROSTO[/b][/color] (grátis!) para inspecionar sinais visuais:\n" +
		"   - [color=#ff6b6b]Contaminados:[/color] olhos vermelhos, pele esverdeada, erupção no pescoço, sangue na boca, tremor.\n" +
		"   - [color=#ffd166]Espiões:[/color] ponto eletrônico atrás da orelha, receptor piscando no peito, olhar esquivo, suor frio.\n" +
		"   - [color=#7ae582]Falsos positivos benignos:[/color] sardas, hematoma leve, sangramento nasal simples.\n" +
		"• [color=#ff595e][b]ALERTA LETAL [ESPAÇO]:[/b][/color] Se um [b]Cachorro Radioativo[/b], [b]Rato Radioativo[/b] ou [b]Maníaco Armado[/b] correr para a porta aberta, feche as portas imediatamente apertando [b]ESPAÇO[/b] (ou clicando em FECHAR PORTA) — se qualquer um deles entrar no vagão, é FIM DE JOGO!\n\n" +
		"[color=#ffd166]ETAPA 2 — O CONFINAMENTO NA ARCA #04 (6 SALAS & MINI-GAMES)[/color]\n" +
		"• Clique nas 6 salas (ou teclas 0–6) para observar seus sobreviventes se movendo pelos elevadores.\n" +
		"• Durante emergências, enfrente 4 mini-games interativos ([b]Fios KTANE, Rotores, Firewall 3×3 e Válvulas[/b]). Ter o especialista certo torna o mini-game muito mais fácil; sem ele, o desafio fica no modo difícil!\n" +
		"• Equilibre Energia, Suprimentos, Moral, Política e Radiação — e fique atento a segredos raros (a cura da criança doente e anomalias sobrenaturais).\n\n" +
		"[color=#ffd166]ETAPA 3 — A ABERTURA DA ARCA[/color]\n" +
		"• Suas escolhas definem o destino do novo mundo entre múltiplos finais cinemáticos (Novo Amanhecer, Ruínas, Mutantes Radioativos, Império do Déspota ou o Final Secreto da Cura)."
	)
	crt.add_child(body)

	var btn_close := SkeuoUI.make_button("FECHAR MANUAL (ESC)", Vector2(310, 534), Vector2(320, 50), "amber", Color(1.0, 0.96, 0.86), 16)
	btn_close.pressed.connect(func() -> void:
		AudioManager.play_click()
		_manual_modal.visible = false
	)
	frame.add_child(btn_close)


func _build_options_modal() -> void:
	_options_modal = ColorRect.new()
	_options_modal.color = Color(0.02, 0.025, 0.025, 0.84)
	_options_modal.set_anchors_preset(Control.PRESET_FULL_RECT)
	_options_modal.visible = false
	add_child(_options_modal)

	var frame := SkeuoUI.make_panel(Vector2(340, 148), Vector2(600, 424), "riveted")
	_options_modal.add_child(frame)
	frame.add_child(SkeuoUI.make_hazard_strip(Vector2(16, 8), Vector2(568, 7), 0.85))

	var crt := SkeuoUI.make_panel(Vector2(24, 26), Vector2(552, 304), "crt_amber")
	frame.add_child(crt)

	var title := Label.new()
	title.position = Vector2(20, 16)
	title.size = Vector2(512, 32)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", Color(0.98, 0.80, 0.34))
	title.text = "OPÇÕES DO TERMINAL"
	crt.add_child(title)

	var vol_lbl := Label.new()
	vol_lbl.position = Vector2(32, 74)
	vol_lbl.size = Vector2(260, 26)
	vol_lbl.add_theme_font_size_override("font_size", 16)
	vol_lbl.add_theme_color_override("font_color", Color(0.94, 0.94, 0.88))
	vol_lbl.text = "VOLUME DOS EFEITOS:"
	crt.add_child(vol_lbl)

	_vol_value_lbl = Label.new()
	_vol_value_lbl.position = Vector2(416, 74)
	_vol_value_lbl.size = Vector2(104, 26)
	_vol_value_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_vol_value_lbl.add_theme_font_size_override("font_size", 16)
	_vol_value_lbl.add_theme_color_override("font_color", Color(0.56, 0.98, 0.66))
	crt.add_child(_vol_value_lbl)

	_vol_slider = HSlider.new()
	_vol_slider.position = Vector2(32, 108)
	_vol_slider.size = Vector2(488, 28)
	_vol_slider.min_value = 0.0
	_vol_slider.max_value = 100.0
	_vol_slider.step = 5.0
	_vol_slider.value = AudioManager.get_master_volume_percent()
	_vol_slider.value_changed.connect(func(v: float) -> void:
		AudioManager.set_master_volume_percent(v)
		_vol_value_lbl.text = "%d%%" % int(v)
	)
	crt.add_child(_vol_slider)

	_btn_mute = SkeuoUI.make_button("ÁUDIO: LIGADO", Vector2(32, 154), Vector2(236, 48), "green", Color(0.92, 1.0, 0.94), 15)
	_btn_mute.pressed.connect(func() -> void:
		AudioManager.set_muted(not AudioManager.is_muted())
		_refresh_options_ui()
		AudioManager.play_click()
	)
	crt.add_child(_btn_mute)

	var btn_test := SkeuoUI.make_button("TESTAR GEIGER", Vector2(284, 154), Vector2(236, 48), "steel", Color(0.92, 0.96, 0.94), 15)
	btn_test.pressed.connect(func() -> void:
		AudioManager.play_geiger(0.65)
	)
	crt.add_child(btn_test)

	_btn_fullscreen = SkeuoUI.make_button("MODO DE TELA: JANELA (F11)", Vector2(32, 220), Vector2(488, 48), "steel", Color(0.94, 0.96, 0.92), 15)
	_btn_fullscreen.pressed.connect(_toggle_fullscreen)
	crt.add_child(_btn_fullscreen)

	var btn_close := SkeuoUI.make_button("VOLTAR AO MENU (ESC)", Vector2(150, 348), Vector2(300, 52), "amber", Color(1.0, 0.96, 0.86), 16)
	btn_close.pressed.connect(func() -> void:
		AudioManager.play_click()
		_options_modal.visible = false
	)
	frame.add_child(btn_close)
	_refresh_options_ui()


func _refresh_options_ui() -> void:
	if _vol_value_lbl != null:
		_vol_value_lbl.text = "%d%%" % int(AudioManager.get_master_volume_percent())
	if _vol_slider != null:
		_vol_slider.value = AudioManager.get_master_volume_percent()
	if _btn_mute != null:
		var m: bool = AudioManager.is_muted()
		_btn_mute.text = "ÁUDIO: MUDO" if m else "ÁUDIO: LIGADO"
		SkeuoUI.style_button(_btn_mute, "red" if m else "green", Color(0.96, 0.98, 0.94), 15)
	if _btn_fullscreen != null:
		var fs: bool = DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
		_btn_fullscreen.text = "MODO DE TELA: TELA CHEIA (F11)" if fs else "MODO DE TELA: JANELA (F11)"


func _toggle_fullscreen() -> void:
	AudioManager.play_click()
	var is_fs: bool = DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if is_fs else DisplayServer.WINDOW_MODE_FULLSCREEN)
	_refresh_options_ui()


func _on_start_with_intro() -> void:
	_launch_target("res://scenes/intro/intro_scene.tscn")


func _on_start_direct() -> void:
	_launch_target("res://scenes/phase1_gate/gate_scene.tscn")


func _launch_target(scene_path: String) -> void:
	if _starting:
		return
	_starting = true
	AudioManager.play_door_slam()
	_shake = 10.0
	var tw := create_tween()
	tw.set_trans(Tween.TRANS_QUAD)
	tw.set_ease(Tween.EASE_IN)
	tw.tween_property(self, "_door_open", 0.0, 0.34)
	await tw.finished
	await get_tree().create_timer(0.16).timeout
	get_tree().change_scene_to_file(scene_path)


func _process(delta: float) -> void:
	_time += delta
	_sil_timer += delta
	if _sil_timer >= 5.5 and not _sil_textures.is_empty():
		_sil_timer = 0.0
		_sil_idx = (_sil_idx + 1) % _sil_textures.size()

	_next_blast -= delta
	if _next_blast <= 0.0:
		_blast_flash = 0.65
		_shake = 6.0
		_next_blast = _rng.randf_range(9.0, 16.0)

	if _blast_flash > 0.0:
		_blast_flash = maxf(_blast_flash - delta * 1.8, 0.0)
	if _shake > 0.1:
		_shake = lerpf(_shake, 0.0, delta * 5.0)

	if _bg_canvas != null:
		_bg_canvas.queue_redraw()
	if _hardware_overlay != null:
		_hardware_overlay.queue_redraw()


func _draw_atmospheric_backdrop() -> void:
	var c: Control = _bg_canvas
	var w: float = 1280.0
	var h: float = 720.0
	var sh := Vector2(_rng.randf_range(-_shake, _shake), _rng.randf_range(-_shake, _shake))

	c.draw_rect(Rect2(0, 0, w, h), Color(0.03, 0.035, 0.035))

	# Fundo do túnel subterrâneo na metade direita (enquadrado pelas French Doors!)
	var drift_x: float = sin(_time * 0.35) * 14.0
	var flick: float = 0.92 + 0.08 * sin(_time * 13.0)
	if fmod(_time, 4.8) < 0.11:
		flick = 0.58
	if _bg_tex != null:
		c.draw_texture_rect(_bg_tex, Rect2(-24 + drift_x + sh.x, -14 + sh.y, w + 48, h + 28), false, Color(0.82 * flick, 0.80 * flick, 0.74 * flick))

	# Silhueta fantasmagórica de sobreviventes esperando no corredor atrás das portas abertas!
	if not _sil_textures.is_empty():
		var stex: Texture2D = _sil_textures[_sil_idx]
		var fade: float = sin(clampf(_sil_timer / 5.5, 0.0, 1.0) * PI)
		var sw: float = 280.0
		var sh_h: float = 430.0
		var sx: float = 915.0 - sw * 0.5 + sin(_time * 0.8) * 6.0 + sh.x
		var sy: float = 690.0 - sh_h + absf(sin(_time * 2.2)) * -3.0 + sh.y
		c.draw_texture_rect(stex, Rect2(sx, sy, sw, sh_h), false, Color(0.16, 0.18, 0.17, 0.88 * fade))

	# Cinzas nucleares caindo no ar
	for i in range(42):
		var ax: float = fmod(float(i) * 87.0 + sin(_time * 0.9 + float(i)) * 22.0, w)
		var ay: float = fmod(float(i) * 49.0 + _time * (32.0 + float(i % 4) * 14.0), h)
		c.draw_rect(Rect2(ax, ay, 3, 4), Color(0.80, 0.76, 0.66, 0.30))

	if _blast_flash > 0.01:
		c.draw_rect(Rect2(0, 0, w, h), Color(1.0, 0.82, 0.52, _blast_flash * 0.55))

	# === PORTAS DUPLAS ("FRENCH DOORS") NA METADE DIREITA EM PRIMEIRO PLANO ===
	var door_l: float = 626.0
	var door_r: float = 1236.0
	var door_t: float = 68.0
	var door_b: float = 676.0
	var door_w: float = door_r - door_l
	var door_h: float = door_b - door_t
	var half_w: float = door_w * 0.5
	var slide: float = _door_open * (half_w - 42.0)

	if _door_l_tex != null and _door_r_tex != null:
		c.draw_texture_rect(_door_l_tex, Rect2(door_l - slide + sh.x, door_t + sh.y, half_w, door_h), false)
		c.draw_texture_rect(_door_r_tex, Rect2(door_l + half_w + slide + sh.x, door_t + sh.y, half_w, door_h), false)

	# Moldura blindada pesada do vagão ao redor da abertura direita
	if _steel_tex != null:
		var dark := Color(0.54, 0.52, 0.50)
		c.draw_texture_rect_region(_steel_tex, Rect2(0, 0, door_l, h), Rect2(0, 0, door_l, h), Color(0.32, 0.30, 0.28))
		c.draw_texture_rect_region(_steel_tex, Rect2(door_r, 0, w - door_r, h), Rect2(0, 0, w - door_r, h), dark)
		c.draw_texture_rect_region(_steel_tex, Rect2(door_l, 0, door_w, door_t), Rect2(0, 0, door_w, door_t), dark)
		c.draw_texture_rect_region(_steel_tex, Rect2(door_l, door_b, door_w, h - door_b), Rect2(0, 0, door_w, h - door_b), dark)
	if _hazard_tex != null:
		c.draw_texture_rect_region(_hazard_tex, Rect2(door_l, door_t - 12, door_w, 12), Rect2(0, 0, door_w, 32), Color(0.92, 0.90, 0.84))
	c.draw_rect(Rect2(door_l, door_t, door_w, door_h), Color(0.03, 0.03, 0.03), false, 4.0)


func _draw_console_instruments() -> void:
	var c: Control = _hardware_overlay
	var w: float = c.size.x
	var h: float = c.size.y

	# 1) Mini Medidor VU Analógico Âmbar de Radiação à esquerda!
	var vu_r := Rect2(0, 2, 118, 92)
	c.draw_rect(Rect2(vu_r.position + Vector2(3, 3), vu_r.size), Color(0.0, 0.0, 0.0, 0.55))
	if _vu_tex != null:
		c.draw_texture_rect(_vu_tex, vu_r, false)
		var pivot := Vector2(vu_r.position.x + vu_r.size.x * 0.5, vu_r.position.y + vu_r.size.y * 0.78)
		var jitter: float = 0.28 + 0.14 * sin(_time * 2.4) + 0.06 * sin(_time * 15.0)
		var ang: float = lerpf(-PI * 0.5 - 0.65, -PI * 0.5 + 0.65, clampf(jitter, 0.0, 1.0))
		var tip := pivot + Vector2(cos(ang), sin(ang)) * 46.0
		c.draw_line(pivot, tip, Color(0.10, 0.08, 0.06), 2.4)
		c.draw_circle(pivot, 4.0, Color(0.18, 0.16, 0.14))

	# 2) Osciloscópio CRT vivo no centro!
	var osc := Rect2(130, 6, 240, 84)
	c.draw_rect(osc, Color(0.025, 0.08, 0.045))
	c.draw_rect(osc, Color(0.14, 0.16, 0.15), false, 3.0)
	for gx in range(1, 8):
		var x: float = osc.position.x + float(gx) * (osc.size.x / 8.0)
		c.draw_line(Vector2(x, osc.position.y + 3), Vector2(x, osc.end.y - 3), Color(0.18, 0.44, 0.24, 0.30), 1.0)
	c.draw_line(Vector2(osc.position.x + 3, osc.position.y + osc.size.y * 0.5), Vector2(osc.end.x - 3, osc.position.y + osc.size.y * 0.5), Color(0.18, 0.44, 0.24, 0.40), 1.0)

	var prev := Vector2(osc.position.x + 4, osc.position.y + osc.size.y * 0.5)
	for s in range(1, 48):
		var t: float = float(s) / 47.0
		var px: float = osc.position.x + 4.0 + t * (osc.size.x - 8.0)
		var wave: float = sin(_time * 4.5 + t * 14.0) * 18.0 + sin(_time * 9.0 + t * 28.0) * 6.0
		var pt := Vector2(px, osc.position.y + osc.size.y * 0.5 + wave)
		c.draw_line(prev, pt, Color(0.36, 1.0, 0.52, 0.90), 2.2)
		prev = pt

	# 3) 2 Knobs giratórios de alumínio + 3 LEDs joia à direita!
	if _knob_tex != null:
		c.draw_texture_rect(_knob_tex, Rect2(386, 36, 52, 52), false)
		c.draw_texture_rect(_knob_tex, Rect2(446, 36, 52, 52), false)

	var l_g: bool = sin(_time * 3.0) > -0.3
	var l_a: bool = sin(_time * 4.7 + 1.0) > 0.0
	var l_r: bool = sin(_time * 6.5 + 2.0) > 0.2
	if _led_g_on != null:
		c.draw_texture_rect(_led_g_on, Rect2(394, 8, 22, 22), false, Color.WHITE if l_g else Color(0.35, 0.35, 0.35))
	if _led_a_on != null:
		c.draw_texture_rect(_led_a_on, Rect2(428, 8, 22, 22), false, Color.WHITE if l_a else Color(0.35, 0.35, 0.35))
	if _led_r_on != null:
		c.draw_texture_rect(_led_r_on, Rect2(462, 8, 22, 22), false, Color.WHITE if l_r else Color(0.35, 0.35, 0.35))
