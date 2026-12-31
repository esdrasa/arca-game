extends Control

## Menu Principal v1.0 — PORT VERTICAL MOBILE (720x1280) — A ARCA (Protocolo Reserva #04)
## - Metade superior: French Doors entreabertas revelando o túnel sombrio e silhuetas PS2
## - Metade inferior: Console skeuomórfico aparafusado com título CRT, VU analógico,
##   osciloscópio vivo e botões largos otimizados para toque com o polegar!

const DITHER_SHADER_PATH: String = "res://shaders/dither_retro.gdshader"
const BG_TEX_PATH: String = "res://assets/textures/stations/station_tunnel_industrial.jpg"
const SILHOUETTE_PATHS: Array[String] = [
	"res://assets/textures/chars/char_father_child.png",
	"res://assets/textures/chars/char_scientist_f.png",
	"res://assets/textures/chars/char_professor_m.png",
	"res://assets/textures/chars/char_religious_f.png"
]

var _time: float = 0.0
var _door_open: float = 0.64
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
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		if _manual_modal.visible:
			_manual_modal.visible = false
			AudioManager.play_click()
		elif _options_modal.visible:
			_options_modal.visible = false
			AudioManager.play_click()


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
	_viewport.size = Vector2i(720, 1280)
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_vp_container.add_child(_viewport)

	_bg_canvas = Control.new()
	_bg_canvas.size = Vector2(720, 1280)
	_bg_canvas.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_bg_canvas.draw.connect(_draw_atmospheric_backdrop)
	_viewport.add_child(_bg_canvas)


func _build_menu_console() -> void:
	# Tarja superior metálica de terminal militar
	var top_bar := SkeuoUI.make_panel(Vector2(0, 0), Vector2(720, 48), "riveted", Color(0.88, 0.86, 0.84))
	add_child(top_bar)
	add_child(SkeuoUI.make_hazard_strip(Vector2(0, 44), Vector2(720, 6), 0.85))

	var top_lbl := Label.new()
	top_lbl.position = Vector2(16, 12)
	top_lbl.size = Vector2(460, 24)
	top_lbl.add_theme_font_size_override("font_size", 14)
	top_lbl.add_theme_color_override("font_color", Color(0.96, 0.74, 0.28))
	top_lbl.text = "LINHA RESERVA #04  //  TERMINAL MÓVEL"
	add_child(top_lbl)

	var ver_lbl := Label.new()
	ver_lbl.position = Vector2(510, 12)
	ver_lbl.size = Vector2(194, 24)
	ver_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	ver_lbl.add_theme_font_size_override("font_size", 14)
	ver_lbl.add_theme_color_override("font_color", Color(0.48, 0.96, 0.58))
	ver_lbl.text = "v1.0 VERTICAL"
	add_child(ver_lbl)

	# Console inferior de comando (otimizado para alcance dos polegares!)
	var console := SkeuoUI.make_panel(Vector2(18, 548), Vector2(684, 714), "riveted", Color(0.96, 0.94, 0.92, 0.97))
	add_child(console)
	console.add_child(SkeuoUI.make_hazard_strip(Vector2(14, 8), Vector2(656, 8), 0.85))
	console.add_child(SkeuoUI.make_hazard_strip(Vector2(14, 698), Vector2(656, 8), 0.85))

	# Monitor CRT principal do Título "A ARCA"
	var title_crt := SkeuoUI.make_panel(Vector2(20, 24), Vector2(644, 174), "crt_green")
	console.add_child(title_crt)

	var tag_lbl := Label.new()
	tag_lbl.position = Vector2(16, 14)
	tag_lbl.size = Vector2(612, 22)
	tag_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tag_lbl.add_theme_font_size_override("font_size", 14)
	tag_lbl.add_theme_color_override("font_color", Color(0.96, 0.72, 0.28))
	tag_lbl.text = "☢  PROTOCOLO DE EMERGÊNCIA NUCLEAR  ☢"
	title_crt.add_child(tag_lbl)

	var title_lbl := Label.new()
	title_lbl.position = Vector2(16, 36)
	title_lbl.size = Vector2(612, 74)
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.add_theme_font_size_override("font_size", 62)
	title_lbl.add_theme_color_override("font_color", Color(0.56, 1.0, 0.66))
	title_lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.14, 0.06, 0.95))
	title_lbl.add_theme_constant_override("outline_size", 4)
	title_lbl.text = "A ARCA"
	title_crt.add_child(title_lbl)

	var sub_lbl := Label.new()
	sub_lbl.position = Vector2(20, 114)
	sub_lbl.size = Vector2(604, 46)
	sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub_lbl.add_theme_font_size_override("font_size", 15)
	sub_lbl.add_theme_color_override("font_color", Color(0.76, 0.94, 0.78))
	sub_lbl.text = "36 Estações. 8 Vagas. Escolhas morais, intriga política e sobrevivência nuclear."
	title_crt.add_child(sub_lbl)

	# Sub-painel de hardware vivo (Medidor VU + Osciloscópio CRT + Knobs + LEDs!)
	_hardware_overlay = Control.new()
	_hardware_overlay.position = Vector2(20, 206)
	_hardware_overlay.size = Vector2(644, 98)
	_hardware_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hardware_overlay.draw.connect(_draw_console_instruments)
	console.add_child(_hardware_overlay)

	# Botões grandes otimizados para toque mobile!
	var btn_start := SkeuoUI.make_button("▶  INICIAR EXPEDIÇÃO (COM INTRO)", Vector2(24, 320), Vector2(636, 76), "green", Color(0.94, 1.0, 0.96), 20)
	btn_start.pressed.connect(_on_start_with_intro)
	console.add_child(btn_start)

	var btn_direct := SkeuoUI.make_button("⚡  IR DIRETO AOS TRILHOS (FASE 1)", Vector2(24, 410), Vector2(636, 66), "amber", Color(1.0, 0.96, 0.86), 18)
	btn_direct.pressed.connect(_on_start_direct)
	console.add_child(btn_direct)

	var btn_manual := SkeuoUI.make_button("📖  MANUAL DE CAMPO", Vector2(24, 490), Vector2(310, 64), "steel", Color(0.92, 0.96, 0.94), 16)
	btn_manual.pressed.connect(func() -> void:
		AudioManager.play_click()
		_options_modal.visible = false
		_manual_modal.visible = true
	)
	console.add_child(btn_manual)

	var btn_options := SkeuoUI.make_button("⚙  OPÇÕES & ÁUDIO", Vector2(350, 490), Vector2(310, 64), "steel", Color(0.92, 0.96, 0.94), 16)
	btn_options.pressed.connect(func() -> void:
		AudioManager.play_click()
		_manual_modal.visible = false
		_refresh_options_ui()
		_options_modal.visible = true
	)
	console.add_child(btn_options)

	var btn_quit := SkeuoUI.make_button("✕  ENCERRAR SISTEMA", Vector2(24, 570), Vector2(636, 60), "red", Color(1.0, 0.92, 0.90), 17)
	btn_quit.pressed.connect(func() -> void:
		AudioManager.play_door_slam()
		await get_tree().create_timer(0.18).timeout
		get_tree().quit()
	)
	console.add_child(btn_quit)

	var tip_lbl := Label.new()
	tip_lbl.position = Vector2(24, 646)
	tip_lbl.size = Vector2(636, 40)
	tip_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tip_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tip_lbl.add_theme_font_size_override("font_size", 13)
	tip_lbl.add_theme_color_override("font_color", Color(0.84, 0.86, 0.78))
	tip_lbl.text = "DICA: Use [ZOOM ROSTO] para inspecionar sintomas e bata em [FECHAR PORTA] contra Cachorro, Rato ou Maníaco!"
	console.add_child(tip_lbl)


func _build_manual_modal() -> void:
	_manual_modal = ColorRect.new()
	_manual_modal.color = Color(0.02, 0.025, 0.025, 0.88)
	_manual_modal.set_anchors_preset(Control.PRESET_FULL_RECT)
	_manual_modal.visible = false
	add_child(_manual_modal)

	var frame := SkeuoUI.make_panel(Vector2(20, 62), Vector2(680, 1156), "riveted")
	_manual_modal.add_child(frame)
	frame.add_child(SkeuoUI.make_hazard_strip(Vector2(14, 8), Vector2(652, 8), 0.85))

	var crt := SkeuoUI.make_panel(Vector2(20, 26), Vector2(640, 1020), "crt_green")
	frame.add_child(crt)

	var title := Label.new()
	title.position = Vector2(18, 16)
	title.size = Vector2(604, 34)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", Color(0.98, 0.80, 0.34))
	title.text = "MANUAL DE CAMPO — RESERVA #04"
	crt.add_child(title)

	var body := RichTextLabel.new()
	body.position = Vector2(22, 60)
	body.size = Vector2(596, 940)
	body.bbcode_enabled = true
	body.add_theme_font_size_override("normal_font_size", 17)
	body.add_theme_color_override("default_color", Color(0.78, 0.98, 0.82))
	body.text = (
		"[color=#ffd166][b]ETAPA 1 — O VAGÃO NOS TRILHOS (36 ESTAÇÕES / 8 VAGAS)[/b][/color]\n" +
		"• Você comanda o último vagão blindado até a Arca #04 antes da onda de choque.\n" +
		"• Bateria do [b]GEIGER (6)[/b] e acessos ao [b]DOSSIÊ (7)[/b] são limitados!\n" +
		"• Toque em [color=#72efdd][b]ZOOM ROSTO[/b][/color] (grátis) para inspecionar sinais visuais:\n" +
		"   - [color=#ff6b6b]Contaminados:[/color] olhos vermelhos, pele esverdeada, erupção no pescoço, sangue na boca, tremor.\n" +
		"   - [color=#ffd166]Espiões:[/color] ponto eletrônico na orelha, receptor piscando no peito, olhar esquivo, suor frio.\n" +
		"   - [color=#7ae582]Benignos:[/color] sardas, hematoma leve, sangramento nasal simples.\n" +
		"• [color=#ff595e][b]PERIGO LETAL:[/b][/color] Se um [b]Cachorro Radioativo[/b], [b]Rato Radioativo[/b] ou [b]Maníaco Armado[/b] investir contra a porta aberta, toque rápido em [b]FECHAR PORTA![/b] — se qualquer um deles entrar, é FIM DE JOGO!\n\n" +
		"[color=#ffd166][b]ETAPA 2 — A ARCA SUBTERRÂNEA (6 SALAS & MINI-GAMES)[/b][/color]\n" +
		"• Toque em qualquer uma das 6 salas (em 3 andares) para dar zoom nos sobreviventes.\n" +
		"• Nas emergências, resolva 4 mini-games táteis ([b]Fios, Osciloscópios, Teclado 3×3 e Válvulas[/b]). Com o especialista certo, o modo é FÁCIL; sem ele, o desafio sobe ao modo DIFÍCIL!\n" +
		"• Equilibre Energia, Suprimentos, Moral, Política e Radiação.\n\n" +
		"[color=#ffd166][b]ETAPA 3 — A ABERTURA DA ARCA[/b][/color]\n" +
		"• Suas decisões definem o final: Novo Amanhecer, Mundo Destruído, Mutantes Radioativos, Império do Déspota ou o Final Secreto da Cura."
	)
	crt.add_child(body)

	var btn_close := SkeuoUI.make_button("FECHAR MANUAL", Vector2(140, 1066), Vector2(400, 66), "amber", Color(1.0, 0.96, 0.86), 18)
	btn_close.pressed.connect(func() -> void:
		AudioManager.play_click()
		_manual_modal.visible = false
	)
	frame.add_child(btn_close)


func _build_options_modal() -> void:
	_options_modal = ColorRect.new()
	_options_modal.color = Color(0.02, 0.025, 0.025, 0.88)
	_options_modal.set_anchors_preset(Control.PRESET_FULL_RECT)
	_options_modal.visible = false
	add_child(_options_modal)

	var frame := SkeuoUI.make_panel(Vector2(40, 320), Vector2(640, 520), "riveted")
	_options_modal.add_child(frame)
	frame.add_child(SkeuoUI.make_hazard_strip(Vector2(14, 8), Vector2(612, 8), 0.85))

	var crt := SkeuoUI.make_panel(Vector2(22, 28), Vector2(596, 374), "crt_amber")
	frame.add_child(crt)

	var title := Label.new()
	title.position = Vector2(20, 18)
	title.size = Vector2(556, 36)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", Color(0.98, 0.80, 0.34))
	title.text = "OPÇÕES DE ÁUDIO"
	crt.add_child(title)

	var vol_lbl := Label.new()
	vol_lbl.position = Vector2(32, 88)
	vol_lbl.size = Vector2(300, 28)
	vol_lbl.add_theme_font_size_override("font_size", 18)
	vol_lbl.add_theme_color_override("font_color", Color(0.94, 0.94, 0.88))
	vol_lbl.text = "VOLUME DOS EFEITOS:"
	crt.add_child(vol_lbl)

	_vol_value_lbl = Label.new()
	_vol_value_lbl.position = Vector2(440, 88)
	_vol_value_lbl.size = Vector2(120, 28)
	_vol_value_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_vol_value_lbl.add_theme_font_size_override("font_size", 18)
	_vol_value_lbl.add_theme_color_override("font_color", Color(0.56, 0.98, 0.66))
	crt.add_child(_vol_value_lbl)

	_vol_slider = HSlider.new()
	_vol_slider.position = Vector2(32, 132)
	_vol_slider.size = Vector2(532, 38)
	_vol_slider.min_value = 0.0
	_vol_slider.max_value = 100.0
	_vol_slider.step = 5.0
	_vol_slider.value = AudioManager.get_master_volume_percent()
	_vol_slider.value_changed.connect(func(v: float) -> void:
		AudioManager.set_master_volume_percent(v)
		_vol_value_lbl.text = "%d%%" % int(v)
	)
	crt.add_child(_vol_slider)

	_btn_mute = SkeuoUI.make_button("ÁUDIO: LIGADO", Vector2(32, 198), Vector2(532, 64), "green", Color(0.92, 1.0, 0.94), 18)
	_btn_mute.pressed.connect(func() -> void:
		AudioManager.set_muted(not AudioManager.is_muted())
		_refresh_options_ui()
		AudioManager.play_click()
	)
	crt.add_child(_btn_mute)

	var btn_test := SkeuoUI.make_button("TESTAR DETECTOR GEIGER", Vector2(32, 280), Vector2(532, 62), "steel", Color(0.92, 0.96, 0.94), 17)
	btn_test.pressed.connect(func() -> void:
		AudioManager.play_geiger(0.65)
	)
	crt.add_child(btn_test)

	var btn_close := SkeuoUI.make_button("VOLTAR AO MENU", Vector2(140, 424), Vector2(360, 68), "amber", Color(1.0, 0.96, 0.86), 18)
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
		SkeuoUI.style_button(_btn_mute, "red" if m else "green", Color(0.96, 0.98, 0.94), 18)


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
	var w: float = 720.0
	var h: float = 1280.0
	var sh := Vector2(_rng.randf_range(-_shake, _shake), _rng.randf_range(-_shake, _shake))

	c.draw_rect(Rect2(0, 0, w, h), Color(0.03, 0.035, 0.035))

	# Janela panorâmica superior com o túnel sombrio + silhueta PS2 + French Doors!
	var door_l: float = 40.0
	var door_r: float = 680.0
	var door_t: float = 68.0
	var door_b: float = 534.0
	var door_w: float = door_r - door_l
	var door_h: float = door_b - door_t

	var drift_x: float = sin(_time * 0.35) * 14.0
	var flick: float = 0.92 + 0.08 * sin(_time * 13.0)
	if fmod(_time, 4.8) < 0.11:
		flick = 0.58
	if _bg_tex != null:
		c.draw_texture_rect(_bg_tex, Rect2(-40 + drift_x + sh.x, 40 + sh.y, w + 80, 520), false, Color(0.84 * flick, 0.82 * flick, 0.76 * flick))

	# Silhueta fantasmagórica de sobreviventes aguardando na névoa!
	if not _sil_textures.is_empty():
		var stex: Texture2D = _sil_textures[_sil_idx]
		var fade: float = sin(clampf(_sil_timer / 5.5, 0.0, 1.0) * PI)
		var sw: float = 240.0
		var sh_h: float = 368.0
		var sx: float = w * 0.5 - sw * 0.5 + sin(_time * 0.8) * 6.0 + sh.x
		var sy: float = door_b - sh_h + 18.0 + absf(sin(_time * 2.2)) * -3.0 + sh.y
		c.draw_texture_rect(stex, Rect2(sx, sy, sw, sh_h), false, Color(0.16, 0.18, 0.17, 0.88 * fade))

	# Cinzas nucleares caindo
	for i in range(36):
		var ax: float = fmod(float(i) * 67.0 + sin(_time * 0.9 + float(i)) * 18.0, w)
		var ay: float = fmod(float(i) * 43.0 + _time * (32.0 + float(i % 4) * 14.0), 560.0)
		c.draw_rect(Rect2(ax, ay, 3, 4), Color(0.80, 0.76, 0.66, 0.30))

	if _blast_flash > 0.01:
		c.draw_rect(Rect2(0, 0, w, 560), Color(1.0, 0.82, 0.52, _blast_flash * 0.55))

	# Portas duplas (French Doors) deslizando simetricamente na metade superior!
	var half_w: float = door_w * 0.5
	var slide: float = _door_open * (half_w - 38.0)
	if _door_l_tex != null and _door_r_tex != null:
		c.draw_texture_rect(_door_l_tex, Rect2(door_l - slide + sh.x, door_t + sh.y, half_w, door_h), false)
		c.draw_texture_rect(_door_r_tex, Rect2(door_l + half_w + slide + sh.x, door_t + sh.y, half_w, door_h), false)

	# Moldura blindada pesada de aço rebitado ao redor da abertura superior e fundo inferior
	if _steel_tex != null:
		var dark := Color(0.50, 0.48, 0.46)
		c.draw_texture_rect_region(_steel_tex, Rect2(0, 0, door_l, h), Rect2(0, 0, door_l, h), dark)
		c.draw_texture_rect_region(_steel_tex, Rect2(door_r, 0, w - door_r, h), Rect2(0, 0, w - door_r, h), dark)
		c.draw_texture_rect_region(_steel_tex, Rect2(door_l, 0, door_w, door_t), Rect2(0, 0, door_w, door_t), dark)
		c.draw_texture_rect_region(_steel_tex, Rect2(0, door_b, w, h - door_b), Rect2(0, 0, w, h - door_b), Color(0.32, 0.30, 0.28))
	if _hazard_tex != null:
		c.draw_texture_rect_region(_hazard_tex, Rect2(door_l, door_t - 11, door_w, 11), Rect2(0, 0, door_w, 32), Color(0.92, 0.90, 0.84))
	c.draw_rect(Rect2(door_l, door_t, door_w, door_h), Color(0.03, 0.03, 0.03), false, 4.0)


func _draw_console_instruments() -> void:
	var c: Control = _hardware_overlay

	# 1) Mini Medidor VU Analógico Âmbar de Radiação à esquerda!
	var vu_r := Rect2(0, 2, 126, 94)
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
	var osc := Rect2(140, 6, 356, 86)
	c.draw_rect(osc, Color(0.025, 0.08, 0.045))
	c.draw_rect(osc, Color(0.14, 0.16, 0.15), false, 3.0)
	for gx in range(1, 10):
		var x: float = osc.position.x + float(gx) * (osc.size.x / 10.0)
		c.draw_line(Vector2(x, osc.position.y + 3), Vector2(x, osc.end.y - 3), Color(0.18, 0.44, 0.24, 0.30), 1.0)
	c.draw_line(Vector2(osc.position.x + 3, osc.position.y + osc.size.y * 0.5), Vector2(osc.end.x - 3, osc.position.y + osc.size.y * 0.5), Color(0.18, 0.44, 0.24, 0.40), 1.0)

	var prev := Vector2(osc.position.x + 4, osc.position.y + osc.size.y * 0.5)
	for s in range(1, 56):
		var t: float = float(s) / 55.0
		var px: float = osc.position.x + 4.0 + t * (osc.size.x - 8.0)
		var wave: float = sin(_time * 4.5 + t * 16.0) * 19.0 + sin(_time * 9.0 + t * 30.0) * 6.0
		var pt := Vector2(px, osc.position.y + osc.size.y * 0.5 + wave)
		c.draw_line(prev, pt, Color(0.36, 1.0, 0.52, 0.90), 2.2)
		prev = pt

	# 3) 2 Knobs giratórios de alumínio + 3 LEDs joia à direita!
	if _knob_tex != null:
		c.draw_texture_rect(_knob_tex, Rect2(512, 36, 56, 56), false)
		c.draw_texture_rect(_knob_tex, Rect2(580, 36, 56, 56), false)

	var l_g: bool = sin(_time * 3.0) > -0.3
	var l_a: bool = sin(_time * 4.7 + 1.0) > 0.0
	var l_r: bool = sin(_time * 6.5 + 2.0) > 0.2
	if _led_g_on != null:
		c.draw_texture_rect(_led_g_on, Rect2(520, 8, 22, 22), false, Color.WHITE if l_g else Color(0.35, 0.35, 0.35))
	if _led_a_on != null:
		c.draw_texture_rect(_led_a_on, Rect2(560, 8, 22, 22), false, Color.WHITE if l_a else Color(0.35, 0.35, 0.35))
	if _led_r_on != null:
		c.draw_texture_rect(_led_r_on, Rect2(600, 8, 22, 22), false, Color.WHITE if l_r else Color(0.35, 0.35, 0.35))
