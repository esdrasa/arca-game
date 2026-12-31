extends Control

## Menu Principal v1.0 — FULLSCREEN MOBILE (720x1560, Galaxy S24+) — A ARCA (Protocolo Reserva #04)
## - Metade superior: French Doors entreabertas com sombras de sobreviventes PASSANDO caminhando pelo túnel
##   (sem a dupla Pai & Criança, reservada para sua aparição única na Fase 1!)
## - Metade inferior: Console skeuomórfico aparafusado com fontes grandes e botões confortáveis.

const DITHER_SHADER_PATH: String = "res://shaders/dither_retro.gdshader"
const BG_TEX_PATH: String = "res://assets/textures/stations/station_tunnel_industrial.jpg"
const SILHOUETTE_PATHS: Array[String] = [
	"res://assets/textures/chars/char_scientist_f.png",
	"res://assets/textures/chars/char_professor_m.png",
	"res://assets/textures/chars/char_religious_f.png",
	"res://assets/textures/chars/char_soldier_m.png",
	"res://assets/textures/chars/char_engineer_m.png",
	"res://assets/textures/chars/char_medic_f.png",
	"res://assets/textures/chars/char_civilian_f.png"
]

var _time: float = 0.0
var _door_open: float = 0.68
var _blast_flash: float = 0.0
var _next_blast: float = 6.5
var _shake: float = 0.0
var _starting: bool = false
var _rng := RandomNumberGenerator.new()

# Sombras ambulantes passando pelo corredor atrás das portas duplas
var _walkers: Array[Dictionary] = []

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
var _gallery_modal: Control
var _gallery_body: RichTextLabel
var _btn_mute: Button
var _btn_vib: Button
var _btn_motion: Button
var _vol_slider: HSlider
var _vol_value_lbl: Label


func _ready() -> void:
	_rng.randomize()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_load_assets()
	_init_shadow_walkers()
	_build_dithered_background()
	_build_menu_console()
	_build_manual_modal()
	_build_gallery_modal()
	_build_options_modal()


func handle_back_pressed() -> void:
	if _starting:
		return
	if _manual_modal.visible:
		_manual_modal.visible = false
		AudioManager.play_click()
	elif _options_modal.visible:
		_options_modal.visible = false
		AudioManager.play_click()
	elif _gallery_modal.visible:
		_gallery_modal.visible = false
		AudioManager.play_click()


func _unhandled_input(event: InputEvent) -> void:
	if _starting:
		return
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		handle_back_pressed()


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


func _init_shadow_walkers() -> void:
	_walkers.clear()
	if _sil_textures.is_empty():
		return
	# 2 sombras em planos diferentes passando pelo túnel (uma ao fundo mais lenta, outra mais próxima)
	_walkers.append({
		"tex_idx": 0,
		"x": 140.0,
		"dir": 1.0,
		"speed": 62.0,
		"scale": 0.72,
		"phase": 0.0,
		"alpha": 0.72,
		"y_off": -22.0
	})
	_walkers.append({
		"tex_idx": 1 % _sil_textures.size(),
		"x": 640.0,
		"dir": -1.0,
		"speed": 88.0,
		"scale": 1.0,
		"phase": 2.4,
		"alpha": 0.90,
		"y_off": 14.0
	})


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
	_viewport.size = Vector2i(720, 1560)
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_vp_container.add_child(_viewport)

	_bg_canvas = Control.new()
	_bg_canvas.size = Vector2(720, 1560)
	_bg_canvas.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_bg_canvas.draw.connect(_draw_atmospheric_backdrop)
	_viewport.add_child(_bg_canvas)


func _build_menu_console() -> void:
	# Tarja superior metálica full-bleed (com margem segura no topo do S24+)
	var top_bar := SkeuoUI.make_panel(Vector2(0, 0), Vector2(720, 78), "riveted", Color(0.88, 0.86, 0.84))
	add_child(top_bar)
	add_child(SkeuoUI.make_hazard_strip(Vector2(0, 73), Vector2(720, 6), 0.85))

	var top_lbl := Label.new()
	top_lbl.position = Vector2(18, 36)
	top_lbl.size = Vector2(460, 30)
	top_lbl.add_theme_font_size_override("font_size", 18)
	top_lbl.add_theme_color_override("font_color", Color(0.96, 0.74, 0.28))
	top_lbl.text = "LINHA RESERVA #04 // TERMINAL MÓVEL"
	add_child(top_lbl)

	var ver_lbl := Label.new()
	ver_lbl.position = Vector2(490, 36)
	ver_lbl.size = Vector2(212, 30)
	ver_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	ver_lbl.add_theme_font_size_override("font_size", 18)
	ver_lbl.add_theme_color_override("font_color", Color(0.48, 0.96, 0.58))
	ver_lbl.text = "v1.1 MOBILE"
	add_child(ver_lbl)

	# Console inferior de comando (y=672..1542 — 870px de altura, fontes grandes!)
	var console := SkeuoUI.make_panel(Vector2(16, 672), Vector2(688, 868), "riveted", Color(0.96, 0.94, 0.92, 0.97))
	add_child(console)
	console.add_child(SkeuoUI.make_hazard_strip(Vector2(14, 8), Vector2(660, 8), 0.85))
	console.add_child(SkeuoUI.make_hazard_strip(Vector2(14, 852), Vector2(660, 8), 0.85))

	# Monitor CRT principal do Título "A ARCA"
	var title_crt := SkeuoUI.make_panel(Vector2(20, 26), Vector2(648, 210), "crt_green")
	console.add_child(title_crt)

	var tag_lbl := Label.new()
	tag_lbl.position = Vector2(16, 16)
	tag_lbl.size = Vector2(616, 28)
	tag_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tag_lbl.add_theme_font_size_override("font_size", 18)
	tag_lbl.add_theme_color_override("font_color", Color(0.96, 0.72, 0.28))
	tag_lbl.text = "☢  PROTOCOLO DE EMERGÊNCIA NUCLEAR  ☢"
	title_crt.add_child(tag_lbl)

	var title_lbl := Label.new()
	title_lbl.position = Vector2(16, 46)
	title_lbl.size = Vector2(616, 86)
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.add_theme_font_size_override("font_size", 74)
	title_lbl.add_theme_color_override("font_color", Color(0.56, 1.0, 0.66))
	title_lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.14, 0.06, 0.95))
	title_lbl.add_theme_constant_override("outline_size", 4)
	title_lbl.text = "A ARCA"
	title_crt.add_child(title_lbl)

	var sub_lbl := Label.new()
	sub_lbl.position = Vector2(20, 138)
	sub_lbl.size = Vector2(608, 56)
	sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub_lbl.add_theme_font_size_override("font_size", 19)
	sub_lbl.add_theme_color_override("font_color", Color(0.78, 0.96, 0.80))
	sub_lbl.text = "%d Estações. %d Vagas. Escolhas morais, intriga política e sobrevivência nuclear." % [
		GameState.TOTAL_STATIONS, GameState.MAX_ARK_SLOTS
	]
	title_crt.add_child(sub_lbl)

	# Sub-painel de hardware vivo (VU + Osciloscópio + Knobs + LEDs)
	_hardware_overlay = Control.new()
	_hardware_overlay.position = Vector2(20, 248)
	_hardware_overlay.size = Vector2(648, 114)
	_hardware_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hardware_overlay.draw.connect(_draw_console_instruments)
	console.add_child(_hardware_overlay)

	# Botões grandes e bem legíveis para toque! (Se intro já foi vista, prioriza ir direto aos trilhos)
	if SaveManager.intro_seen:
		var btn_direct_main := SkeuoUI.make_button("▶  NOVA EXPEDIÇÃO (TRILHOS — FASE 1)", Vector2(24, 372), Vector2(640, 86), "green", Color(0.94, 1.0, 0.96), 22)
		btn_direct_main.pressed.connect(_on_start_direct)
		console.add_child(btn_direct_main)

		var btn_rewatch_intro := SkeuoUI.make_button("🎬  REVER INTRO NARRATIVA", Vector2(24, 468), Vector2(640, 72), "amber", Color(1.0, 0.96, 0.86), 20)
		btn_rewatch_intro.pressed.connect(_on_start_with_intro)
		console.add_child(btn_rewatch_intro)
	else:
		var btn_start := SkeuoUI.make_button("▶  INICIAR EXPEDIÇÃO (COM INTRO)", Vector2(24, 372), Vector2(640, 86), "green", Color(0.94, 1.0, 0.96), 23)
		btn_start.pressed.connect(_on_start_with_intro)
		console.add_child(btn_start)

		var btn_direct := SkeuoUI.make_button("⚡  IR DIRETO AOS TRILHOS (FASE 1)", Vector2(24, 468), Vector2(640, 72), "amber", Color(1.0, 0.96, 0.86), 20)
		btn_direct.pressed.connect(_on_start_direct)
		console.add_child(btn_direct)

	var unlocked_n: int = SaveManager.get_unlocked_endings_count()
	var btn_gallery := SkeuoUI.make_button("🏆  FINAIS (%d/%d)" % [unlocked_n, Tags.ALL_ENDINGS.size()], Vector2(24, 552), Vector2(312, 74), "amber", Color(1.0, 0.96, 0.86), 19)
	btn_gallery.pressed.connect(func() -> void:
		AudioManager.play_click()
		_manual_modal.visible = false
		_options_modal.visible = false
		_refresh_gallery_ui()
		_gallery_modal.visible = true
	)
	console.add_child(btn_gallery)

	var btn_manual := SkeuoUI.make_button("📖  MANUAL", Vector2(352, 552), Vector2(312, 74), "steel", Color(0.92, 0.96, 0.94), 19)
	btn_manual.pressed.connect(func() -> void:
		AudioManager.play_click()
		_options_modal.visible = false
		_gallery_modal.visible = false
		_manual_modal.visible = true
	)
	console.add_child(btn_manual)

	var btn_options := SkeuoUI.make_button("⚙  OPÇÕES", Vector2(24, 638), Vector2(312, 74), "steel", Color(0.92, 0.96, 0.94), 19)
	btn_options.pressed.connect(func() -> void:
		AudioManager.play_click()
		_manual_modal.visible = false
		_gallery_modal.visible = false
		_refresh_options_ui()
		_options_modal.visible = true
	)
	console.add_child(btn_options)

	var btn_quit := SkeuoUI.make_button("✕  SAIR", Vector2(352, 638), Vector2(312, 74), "red", Color(1.0, 0.92, 0.90), 19)
	btn_quit.pressed.connect(func() -> void:
		AudioManager.play_door_slam()
		await get_tree().create_timer(0.18).timeout
		if is_inside_tree():
			get_tree().quit()
	)
	console.add_child(btn_quit)

	var tip_lbl := Label.new()
	tip_lbl.position = Vector2(24, 728)
	tip_lbl.size = Vector2(640, 108)
	tip_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tip_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tip_lbl.add_theme_font_size_override("font_size", 16)
	tip_lbl.add_theme_color_override("font_color", Color(0.84, 0.90, 0.80))
	var stats_line: String = "Partidas: %d | Vitórias: %d | Ameaças Barradas: %d | Espiões Barrados: %d" % [
		SaveManager.runs_played, SaveManager.victories, SaveManager.threats_blocked, SaveManager.spies_rejected
	]
	tip_lbl.text = "%s\nDICA: Use [ZOOM ROSTO] para inspecionar sinais e [FECHAR PORTA] contra invasores!" % stats_line
	console.add_child(tip_lbl)


func _build_manual_modal() -> void:
	_manual_modal = ColorRect.new()
	_manual_modal.color = Color(0.02, 0.025, 0.025, 0.90)
	_manual_modal.set_anchors_preset(Control.PRESET_FULL_RECT)
	_manual_modal.visible = false
	add_child(_manual_modal)

	var frame := SkeuoUI.make_panel(Vector2(18, 62), Vector2(684, 1436), "riveted")
	_manual_modal.add_child(frame)
	frame.add_child(SkeuoUI.make_hazard_strip(Vector2(14, 8), Vector2(656, 8), 0.85))

	var crt := SkeuoUI.make_panel(Vector2(20, 26), Vector2(644, 1276), "crt_green")
	frame.add_child(crt)

	var title := Label.new()
	title.position = Vector2(18, 18)
	title.size = Vector2(608, 42)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_color_override("font_color", Color(0.98, 0.80, 0.34))
	title.text = "MANUAL DE CAMPO — RESERVA #04"
	crt.add_child(title)

	var body := RichTextLabel.new()
	body.position = Vector2(22, 70)
	body.size = Vector2(600, 1184)
	body.bbcode_enabled = true
	body.add_theme_font_size_override("normal_font_size", 20)
	body.add_theme_color_override("default_color", Color(0.80, 0.98, 0.84))
	body.text = (
		"[color=#ffd166][b]ETAPA 1 — O VAGÃO NOS TRILHOS (%d ESTAÇÕES / %d VAGAS)[/b][/color]\n" % [GameState.TOTAL_STATIONS, GameState.MAX_ARK_SLOTS] +
		"• Você comanda o último vagão blindado até a Arca #04 antes da onda de choque.\n" +
		"• Bateria do [b]GEIGER (6)[/b] e acessos ao [b]DOSSIÊ (7)[/b] são limitados!\n" +
		"• Toque em [color=#72efdd][b]ZOOM ROSTO[/b][/color] (grátis) para inspecionar sinais visuais:\n" +
		"   - [color=#ff6b6b]Contaminados:[/color] olhos vermelhos, pele esverdeada, erupção no pescoço, sangue na boca, tremor.\n" +
		"   - [color=#ffd166]Espiões:[/color] ponto eletrônico na orelha, receptor piscando no peito, olhar esquivo, suor frio.\n" +
		"   - [color=#7ae582]Benignos:[/color] sardas, hematoma leve, sangramento nasal simples.\n" +
		"• [color=#ff595e][b]PERIGO LETAL:[/b][/color] Se um [b]Cachorro Radioativo[/b], [b]Rato Radioativo[/b] ou [b]Maníaco Armado[/b] investir contra a porta aberta, toque rápido em [b]FECHAR PORTA![/b] — se qualquer um deles entrar, é FIM DE JOGO!\n\n" +
		"[color=#ffd166][b]ETAPA 2 — A ARCA SUBTERRÂNEA (%d CICLOS & 6 MINI-GAMES)[/b][/color]\n" % GameState.TOTAL_CYCLES +
		"• Toque em qualquer uma das 6 salas (em 3 andares) para dar zoom nos sobreviventes.\n" +
		"• Nas emergências, resolva 6 mini-games táteis ([b]Fios, Osciloscópios, Teclado 3×3, Válvulas, Scanner de Descontaminação e Sintonizador de Rádio[/b]). Com o especialista certo, o modo é mais acessível; perdê-lo eleva o desafio ao extremo!\n" +
		"• O botão Voltar do celular ou o botão [b]⏸[/b] pausam a partida com segurança.\n\n" +
		"[color=#ffd166][b]ETAPA 3 — A ABERTURA DA ARCA (6 FINAIS)[/b][/color]\n" +
		"• Suas decisões definem o final em 4 Atos: Novo Amanhecer, Sobreviventes das Cinzas, Os Últimos Náufragos, Futuro Radioativo, Pax Tecnocrática ou o Final Secreto da Cura."
	)
	crt.add_child(body)

	var btn_close := SkeuoUI.make_button("FECHAR MANUAL", Vector2(122, 1326), Vector2(440, 82), "amber", Color(1.0, 0.96, 0.86), 22)
	btn_close.pressed.connect(func() -> void:
		AudioManager.play_click()
		_manual_modal.visible = false
	)
	frame.add_child(btn_close)


func _build_gallery_modal() -> void:
	_gallery_modal = ColorRect.new()
	_gallery_modal.color = Color(0.02, 0.025, 0.025, 0.92)
	_gallery_modal.set_anchors_preset(Control.PRESET_FULL_RECT)
	_gallery_modal.visible = false
	add_child(_gallery_modal)

	var frame := SkeuoUI.make_panel(Vector2(18, 86), Vector2(684, 1388), "riveted")
	_gallery_modal.add_child(frame)
	frame.add_child(SkeuoUI.make_hazard_strip(Vector2(14, 8), Vector2(656, 8), 0.85))

	var crt := SkeuoUI.make_panel(Vector2(20, 26), Vector2(644, 1228), "crt_green")
	frame.add_child(crt)

	var title := Label.new()
	title.position = Vector2(18, 18)
	title.size = Vector2(608, 44)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 27)
	title.add_theme_color_override("font_color", Color(0.98, 0.80, 0.34))
	title.text = "🏆 GALERIA DE FINAIS & ARQUIVOS"
	crt.add_child(title)

	_gallery_body = RichTextLabel.new()
	_gallery_body.position = Vector2(22, 74)
	_gallery_body.size = Vector2(600, 1134)
	_gallery_body.bbcode_enabled = true
	_gallery_body.add_theme_font_size_override("normal_font_size", 19)
	_gallery_body.add_theme_color_override("default_color", Color(0.84, 0.98, 0.86))
	crt.add_child(_gallery_body)

	var btn_close := SkeuoUI.make_button("VOLTAR AO MENU", Vector2(122, 1278), Vector2(440, 84), "amber", Color(1.0, 0.96, 0.86), 22)
	btn_close.pressed.connect(func() -> void:
		AudioManager.play_click()
		_gallery_modal.visible = false
	)
	frame.add_child(btn_close)


func _refresh_gallery_ui() -> void:
	if _gallery_body == null:
		return
	var lines: Array[String] = []
	lines.append("[color=#ffd166][b]FINAIS DESBLOQUEADOS (%d / %d)[/b][/color]\n" % [
		SaveManager.get_unlocked_endings_count(), Tags.ALL_ENDINGS.size()
	])
	for item: Dictionary in Tags.ALL_ENDINGS:
		var eid: String = String(item["id"])
		var unlocked: bool = SaveManager.is_ending_unlocked(eid)
		if unlocked:
			var col: Color = item["color"]
			lines.append("[color=#%s]✔ [b]%s[/b][/color]\n   [color=#b8d8c2]Desbloqueado! %s[/color]\n" % [
				col.to_html(false), String(item["title"]), String(item["hint"])
			])
		else:
			lines.append("[color=#889690]🔒 [b]??? — FINAL BLOQUEADO[/b][/color]\n   [color=#6e7c76]Pista: %s[/color]\n" % String(item["hint"]))

	lines.append("\n[color=#ffd166][b]REGISTRO DE CARREIRA DO OPERADOR[/b][/color]")
	lines.append("• Expedições iniciadas: [b]%d[/b]" % SaveManager.runs_played)
	lines.append("• Aberturas concluídas (vitórias): [b]%d[/b]  |  Derrotas: [b]%d[/b]" % [SaveManager.victories, SaveManager.defeats])
	lines.append("• Recorde de sobreviventes vivos: [b]%d / %d[/b]" % [SaveManager.best_survivors, GameState.MAX_ARK_SLOTS])
	lines.append("• Ameaças barradas na porta: [b]%d[/b]" % SaveManager.threats_blocked)
	lines.append("• Espiões recusados nos trilhos: [b]%d[/b]" % SaveManager.spies_rejected)
	lines.append("• Vezes que a família com a criança sobreviveu: [b]%d[/b]" % SaveManager.family_saved_count)
	_gallery_body.text = "\n".join(lines)


func _build_options_modal() -> void:
	_options_modal = ColorRect.new()
	_options_modal.color = Color(0.02, 0.025, 0.025, 0.90)
	_options_modal.set_anchors_preset(Control.PRESET_FULL_RECT)
	_options_modal.visible = false
	add_child(_options_modal)

	var frame := SkeuoUI.make_panel(Vector2(34, 300), Vector2(652, 860), "riveted")
	_options_modal.add_child(frame)
	frame.add_child(SkeuoUI.make_hazard_strip(Vector2(14, 8), Vector2(624, 8), 0.85))

	var crt := SkeuoUI.make_panel(Vector2(22, 28), Vector2(608, 690), "crt_amber")
	frame.add_child(crt)

	var title := Label.new()
	title.position = Vector2(20, 20)
	title.size = Vector2(568, 42)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", Color(0.98, 0.80, 0.34))
	title.text = "OPÇÕES, ÁUDIO & ACESSIBILIDADE"
	crt.add_child(title)

	var vol_lbl := Label.new()
	vol_lbl.position = Vector2(32, 94)
	vol_lbl.size = Vector2(340, 32)
	vol_lbl.add_theme_font_size_override("font_size", 21)
	vol_lbl.add_theme_color_override("font_color", Color(0.94, 0.94, 0.88))
	vol_lbl.text = "VOLUME DOS EFEITOS:"
	crt.add_child(vol_lbl)

	_vol_value_lbl = Label.new()
	_vol_value_lbl.position = Vector2(444, 94)
	_vol_value_lbl.size = Vector2(130, 32)
	_vol_value_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_vol_value_lbl.add_theme_font_size_override("font_size", 22)
	_vol_value_lbl.add_theme_color_override("font_color", Color(0.56, 0.98, 0.66))
	crt.add_child(_vol_value_lbl)

	_vol_slider = HSlider.new()
	_vol_slider.position = Vector2(32, 138)
	_vol_slider.size = Vector2(544, 46)
	_vol_slider.min_value = 0.0
	_vol_slider.max_value = 100.0
	_vol_slider.step = 5.0
	_vol_slider.value = AudioManager.get_master_volume_percent()
	_vol_slider.value_changed.connect(func(v: float) -> void:
		AudioManager.set_master_volume_percent(v)
		_vol_value_lbl.text = "%d%%" % int(v)
	)
	crt.add_child(_vol_slider)

	_btn_mute = SkeuoUI.make_button("ÁUDIO: LIGADO", Vector2(32, 206), Vector2(544, 76), "green", Color(0.92, 1.0, 0.94), 21)
	_btn_mute.pressed.connect(func() -> void:
		AudioManager.set_muted(not AudioManager.is_muted())
		_refresh_options_ui()
		AudioManager.play_click()
	)
	crt.add_child(_btn_mute)

	_btn_vib = SkeuoUI.make_button("VIBRAÇÃO TÁTIL: LIGADA", Vector2(32, 300), Vector2(544, 76), "green", Color(0.92, 1.0, 0.94), 20)
	_btn_vib.pressed.connect(func() -> void:
		SaveManager.set_vibration(not SaveManager.vibration_enabled)
		_refresh_options_ui()
		AudioManager.play_click()
		AudioManager.vibrate(40)
	)
	crt.add_child(_btn_vib)

	_btn_motion = SkeuoUI.make_button("REDUZIR TREMORES/FLASHES: NÃO", Vector2(32, 394), Vector2(544, 76), "steel", Color(0.92, 0.96, 0.94), 19)
	_btn_motion.pressed.connect(func() -> void:
		SaveManager.set_reduce_motion(not SaveManager.reduce_motion)
		_refresh_options_ui()
		AudioManager.play_click()
	)
	crt.add_child(_btn_motion)

	var btn_test := SkeuoUI.make_button("TESTAR GEIGER + VIBRAÇÃO", Vector2(32, 492), Vector2(544, 74), "steel", Color(0.92, 0.96, 0.94), 20)
	btn_test.pressed.connect(func() -> void:
		AudioManager.play_geiger(0.65)
		AudioManager.vibrate(35)
	)
	crt.add_child(btn_test)

	var save_note := Label.new()
	save_note.position = Vector2(32, 594)
	save_note.size = Vector2(544, 62)
	save_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	save_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	save_note.add_theme_font_size_override("font_size", 16)
	save_note.add_theme_color_override("font_color", Color(0.76, 0.90, 0.78))
	save_note.text = "Todas as preferências e finais desbloqueados são salvos automaticamente no aparelho."
	crt.add_child(save_note)

	var btn_close := SkeuoUI.make_button("VOLTAR AO MENU", Vector2(126, 744), Vector2(400, 84), "amber", Color(1.0, 0.96, 0.86), 22)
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
		_vol_slider.set_value_no_signal(AudioManager.get_master_volume_percent())
	if _btn_mute != null:
		var m: bool = AudioManager.is_muted()
		_btn_mute.text = "ÁUDIO: MUDO" if m else "ÁUDIO: LIGADO"
		SkeuoUI.style_button(_btn_mute, "red" if m else "green", Color(0.96, 0.98, 0.94), 21)
	if _btn_vib != null:
		var v: bool = SaveManager.vibration_enabled
		_btn_vib.text = "VIBRAÇÃO TÁTIL: LIGADA" if v else "VIBRAÇÃO TÁTIL: DESLIGADA"
		SkeuoUI.style_button(_btn_vib, "green" if v else "steel", Color(0.96, 0.98, 0.94), 20)
	if _btn_motion != null:
		var rm: bool = SaveManager.reduce_motion
		_btn_motion.text = "REDUZIR TREMORES/FLASHES: SIM" if rm else "REDUZIR TREMORES/FLASHES: NÃO"
		SkeuoUI.style_button(_btn_motion, "amber" if rm else "steel", Color(0.96, 0.98, 0.94), 19)


func _on_start_with_intro() -> void:
	_launch_target("res://scenes/intro/intro_scene.tscn")


func _on_start_direct() -> void:
	_launch_target("res://scenes/phase1_gate/gate_scene.tscn")


func _launch_target(scene_path: String) -> void:
	if _starting:
		return
	_starting = true
	AudioManager.play_door_slam()
	AudioManager.vibrate(40)
	_shake = 0.0 if SaveManager.reduce_motion else 10.0
	var tw := create_tween()
	tw.set_trans(Tween.TRANS_QUAD)
	tw.set_ease(Tween.EASE_IN)
	tw.tween_property(self, "_door_open", 0.0, 0.34)
	await tw.finished
	if not is_inside_tree():
		return
	await get_tree().create_timer(0.16, false).timeout
	if not is_inside_tree():
		return
	get_tree().change_scene_to_file(scene_path)


func _process(delta: float) -> void:
	_time += delta

	# Atualiza sombras de sobreviventes caminhando de um lado ao outro no túnel!
	if not _sil_textures.is_empty():
		for wk: Dictionary in _walkers:
			var dir: float = float(wk["dir"])
			var spd: float = float(wk["speed"])
			wk["x"] = float(wk["x"]) + dir * spd * delta
			wk["phase"] = float(wk["phase"]) + delta * (7.2 if spd > 70.0 else 5.6)
			if dir > 0.0 and float(wk["x"]) > 840.0:
				wk["dir"] = -1.0 if _rng.randf() < 0.5 else 1.0
				wk["x"] = 840.0 if float(wk["dir"]) < 0.0 else -120.0
				wk["tex_idx"] = _rng.randi_range(0, _sil_textures.size() - 1)
			elif dir < 0.0 and float(wk["x"]) < -120.0:
				wk["dir"] = 1.0 if _rng.randf() < 0.5 else -1.0
				wk["x"] = -120.0 if float(wk["dir"]) > 0.0 else 840.0
				wk["tex_idx"] = _rng.randi_range(0, _sil_textures.size() - 1)

	_next_blast -= delta
	if _next_blast <= 0.0:
		if not SaveManager.reduce_motion:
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
	var h: float = 1560.0
	var sh := Vector2(_rng.randf_range(-_shake, _shake), _rng.randf_range(-_shake, _shake))

	c.draw_rect(Rect2(0, 0, w, h), Color(0.03, 0.035, 0.035))

	# Janela panorâmica superior com o túnel sombrio + sombras passando caminhando + French Doors!
	var door_l: float = 34.0
	var door_r: float = 686.0
	var door_t: float = 96.0
	var door_b: float = 656.0
	var door_w: float = door_r - door_l
	var door_h: float = door_b - door_t

	var drift_x: float = sin(_time * 0.35) * 14.0
	var flick: float = 0.92 + 0.08 * sin(_time * 13.0)
	if fmod(_time, 4.8) < 0.11:
		flick = 0.58
	if _bg_tex != null:
		c.draw_texture_rect(_bg_tex, Rect2(-40 + drift_x + sh.x, 76 + sh.y, w + 80, 600), false, Color(0.84 * flick, 0.82 * flick, 0.76 * flick))

	# Sombras de sobreviventes PASSANDO caminhando pelo túnel (corpo inteiro coeso sem descolar pernas!)
	if not _sil_textures.is_empty():
		for wk: Dictionary in _walkers:
			var stex: Texture2D = _sil_textures[int(wk["tex_idx"]) % _sil_textures.size()]
			var sc: float = float(wk["scale"])
			var ph: float = float(wk["phase"])
			var sw: float = 248.0 * sc
			var sh_h: float = 386.0 * sc
			var bob_y: float = absf(sin(ph)) * -6.5 * sc
			var sway_x: float = sin(ph) * 2.8 * sc
			var wx: float = float(wk["x"]) + sh.x
			var wy: float = door_b - sh_h + float(wk["y_off"]) + bob_y + sh.y
			var alpha: float = float(wk["alpha"])
			# Sombra no chão pulsando sutilmente a cada passada
			c.draw_circle(Vector2(wx, door_b + float(wk["y_off"]) - 6.0 + sh.y), (38.0 + absf(sin(ph)) * 5.0) * sc, Color(0.0, 0.0, 0.0, 0.42 * alpha))
			# Silhueta inteira sólida e natural com leve balanço de caminhada (zero fenda no quadril!)
			var dst_x: float = wx - sw * 0.5 + sway_x
			var sil_col := Color(0.06, 0.08, 0.08, alpha)
			c.draw_texture_rect(stex, Rect2(dst_x, wy, sw, sh_h), false, sil_col)

	# Cinzas nucleares caindo
	for i in range(42):
		var ax: float = fmod(float(i) * 67.0 + sin(_time * 0.9 + float(i)) * 18.0, w)
		var ay: float = fmod(float(i) * 43.0 + _time * (32.0 + float(i % 4) * 14.0), 660.0)
		c.draw_rect(Rect2(ax, ay, 3, 4), Color(0.80, 0.76, 0.66, 0.30))

	if _blast_flash > 0.01:
		c.draw_rect(Rect2(0, 0, w, 660), Color(1.0, 0.82, 0.52, _blast_flash * 0.55))

	# Portas duplas (French Doors) deslizando simetricamente na metade superior!
	var half_w: float = door_w * 0.5
	var slide: float = _door_open * (half_w - 38.0)
	if _door_l_tex != null and _door_r_tex != null:
		c.draw_texture_rect(_door_l_tex, Rect2(door_l - slide + sh.x, door_t + sh.y, half_w, door_h), false)
		c.draw_texture_rect(_door_r_tex, Rect2(door_l + half_w + slide + sh.x, door_t + sh.y, half_w, door_h), false)

	# Moldura blindada pesada de aço rebitado preenchendo 100% da altura (1560px)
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

	var vu_r := Rect2(0, 2, 142, 108)
	c.draw_rect(Rect2(vu_r.position + Vector2(3, 3), vu_r.size), Color(0.0, 0.0, 0.0, 0.55))
	if _vu_tex != null:
		c.draw_texture_rect(_vu_tex, vu_r, false)
		var pivot := Vector2(vu_r.position.x + vu_r.size.x * 0.5, vu_r.position.y + vu_r.size.y * 0.78)
		var jitter: float = 0.28 + 0.14 * sin(_time * 2.4) + 0.06 * sin(_time * 15.0)
		var ang: float = lerpf(-PI * 0.5 - 0.65, -PI * 0.5 + 0.65, clampf(jitter, 0.0, 1.0))
		var tip := pivot + Vector2(cos(ang), sin(ang)) * 54.0
		c.draw_line(pivot, tip, Color(0.10, 0.08, 0.06), 2.8)
		c.draw_circle(pivot, 4.5, Color(0.18, 0.16, 0.14))

	var osc := Rect2(156, 6, 340, 100)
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
		var wave: float = sin(_time * 4.5 + t * 16.0) * 22.0 + sin(_time * 9.0 + t * 30.0) * 7.0
		var pt := Vector2(px, osc.position.y + osc.size.y * 0.5 + wave)
		c.draw_line(prev, pt, Color(0.36, 1.0, 0.52, 0.90), 2.4)
		prev = pt

	if _knob_tex != null:
		c.draw_texture_rect(_knob_tex, Rect2(512, 42, 62, 62), false)
		c.draw_texture_rect(_knob_tex, Rect2(582, 42, 62, 62), false)

	var l_g: bool = sin(_time * 3.0) > -0.3
	var l_a: bool = sin(_time * 4.7 + 1.0) > 0.0
	var l_r: bool = sin(_time * 6.5 + 2.0) > 0.2
	if _led_g_on != null:
		c.draw_texture_rect(_led_g_on, Rect2(520, 8, 24, 24), false, Color.WHITE if l_g else Color(0.35, 0.35, 0.35))
	if _led_a_on != null:
		c.draw_texture_rect(_led_a_on, Rect2(560, 8, 24, 24), false, Color.WHITE if l_a else Color(0.35, 0.35, 0.35))
	if _led_r_on != null:
		c.draw_texture_rect(_led_r_on, Rect2(600, 8, 24, 24), false, Color.WHITE if l_r else Color(0.35, 0.35, 0.35))
