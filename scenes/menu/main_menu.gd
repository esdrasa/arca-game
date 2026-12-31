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

# Estado do testador interativo do Monitor Geiger dentro do modal de Opções
var _geiger_test_canvas: Control
var _geiger_test_readout: Label
var _geiger_test_active: bool = false
var _geiger_test_elapsed: float = 0.0
var _geiger_test_duration: float = 2.2
var _geiger_test_peak: float = 4.2
var _geiger_test_msv: float = 0.2
var _geiger_test_tick: float = 0.0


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
		"[color=#72efdd][b]CONTEXTO — O ÚLTIMO VAGÃO DA LINHA RESERVA #04[/b][/color]\n" +
		"Ataques nucleares não coordenados destruíram a Arca principal da cidade. Como ex-oficial da Inteligência, você assumiu o último vagão blindado nos trilhos: há [b]%d estações[/b] à frente, apenas [b]%d vagas[/b] e equipamentos danificados antes da onda de choque.\n\n" % [GameState.TOTAL_STATIONS, GameState.MAX_ARK_SLOTS] +

		"[color=#ffd166][b]FERRAMENTAS DE TRIAGEM (FASE 1 — TRILHOS)[/b][/color]\n" +
		"• [color=#72efdd][b]ZOOM ROSTO (Grátis):[/b][/color] Aproxima a câmera no rosto, olhos, pescoço e gola do candidato para detectar pistas físicas sem gastar bateria:\n" +
		"   - [color=#ff6b6b]Contaminados:[/color] olhos vermelhos, pele esverdeada, manchas no pescoço, sangue na boca ou tremor.\n" +
		"   - [color=#ffd166]Espiões:[/color] ponto eletrônico no ouvido, transmissor piscando no peito, olhar esquivo ou suor frio.\n" +
		"   - [color=#7ae582]Sinais benignos (falsos positivos):[/color] sardas, hematoma leve ou sangramento nasal simples.\n\n" +

		"• [color=#55ff7a][b]MONITOR GEIGER (6 cargas de bateria):[/b][/color] Aparelho analógico que mede radiação real em milisieverts ([b]mSv[/b]) para revelar contaminação invisível antes de contaminar a Arca inteira:\n" +
		"   - [color=#55ff7a][✔ < 1.2 mSv][/color] Seguro   |   [color=#ffd166][▲ 1.2–2.4 mSv][/color] Exposição leve   |   [color=#ff595e][☢ 2.5+ mSv][/color] PERIGO (Contaminado!).\n" +
		"   [i]A bateria do painel foi danificada no ataque — reserve o Geiger para quem levantar suspeita.[/i]\n\n" +

		"• [color=#90e0ef][b]DOSSIÊ (7 acessos ao servidor):[/b][/color] Consulta o banco militar avariado para cruzar biometria, antecedentes e passaportes rasurados ou falsificados. Principal forma de confirmar [b]Espiões[/b] infiltrados e validar especialistas essenciais.\n\n" +

		"• [color=#ffd166][b]PERGUNTAR (Grátis — consome tempo):[/b][/color] Faz um interrogatório rápido para checar contradições na história do sobrevivente sem gastar cargas, mas o relógio da onda de choque continua correndo.\n\n" +

		"• [color=#ff595e][b]EMBARCAR / BARRAR & FECHAR PORTA (DEFESA LETAL):[/b][/color] Define quem ocupa as %d vagas. Fique em alerta máximo: se um [b]Cachorro Radioativo[/b], [b]Rato Radioativo[/b] ou [b]Maníaco Armado[/b] investir contra a porta aberta, toque na hora em [b]FECHAR PORTA![/b] — se entrar, é FIM DE JOGO.\n\n" % GameState.MAX_ARK_SLOTS +

		"[color=#ffd166][b]FASE 2 — O CONFINAMENTO (%d CICLOS, 6 SALAS, 6 MINI-GAMES)[/b][/color]\n" % GameState.TOTAL_CYCLES +
		"• Quem você embarca define sua sobrevivência: [b]Físico/Engenheiro[/b] sustenta energia, [b]Médico[/b] combate doenças e radiação, [b]Biólogo[/b] mantém comida, [b]Cientista da Computação[/b] protege o sistema e [b]Artista[/b] preserva a moral.\n" +
		"• Resolva 6 mini-games táteis ([b]Fios, Osciloscópios, Teclado 3×3, Válvulas, Bio-Scanner e Sintonizador de Rádio[/b]). Com o especialista certo vivo, o painel fica mais acessível; perdê-lo eleva o desafio ao extremo!\n" +
		"• Após o 10º ciclo, cuidado com o que pode surgir de surpresa nas câmeras da Sala de Controle.\n\n" +

		"[color=#ffd166][b]FASE 3 — 6 FINAIS, GALERIA & PAUSA[/b][/color]\n" +
		"• Suas escolhas desbloqueiam [b]6 finais em 4 Atos[/b] (incluindo o [color=#55ff99]Final Secreto da Cura[/color]) salvos na Galeria. O botão [b]⏸[/b] ou o gesto Voltar pausam a partida com segurança."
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
	_options_modal.color = Color(0.02, 0.025, 0.025, 0.92)
	_options_modal.set_anchors_preset(Control.PRESET_FULL_RECT)
	_options_modal.visible = false
	add_child(_options_modal)

	var frame := SkeuoUI.make_panel(Vector2(26, 134), Vector2(668, 1270), "riveted")
	_options_modal.add_child(frame)
	frame.add_child(SkeuoUI.make_hazard_strip(Vector2(14, 8), Vector2(640, 8), 0.85))
	frame.add_child(SkeuoUI.make_hazard_strip(Vector2(14, 1254), Vector2(640, 8), 0.85))

	var crt := SkeuoUI.make_panel(Vector2(20, 26), Vector2(628, 1104), "crt_amber")
	frame.add_child(crt)

	var title := Label.new()
	title.position = Vector2(18, 16)
	title.size = Vector2(592, 42)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 27)
	title.add_theme_color_override("font_color", Color(0.98, 0.80, 0.34))
	title.text = "OPÇÕES, ÁUDIO & MONITOR GEIGER"
	crt.add_child(title)

	var vol_lbl := Label.new()
	vol_lbl.position = Vector2(30, 74)
	vol_lbl.size = Vector2(360, 32)
	vol_lbl.add_theme_font_size_override("font_size", 20)
	vol_lbl.add_theme_color_override("font_color", Color(0.94, 0.94, 0.88))
	vol_lbl.text = "VOLUME DOS EFEITOS:"
	crt.add_child(vol_lbl)

	_vol_value_lbl = Label.new()
	_vol_value_lbl.position = Vector2(460, 74)
	_vol_value_lbl.size = Vector2(138, 32)
	_vol_value_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_vol_value_lbl.add_theme_font_size_override("font_size", 21)
	_vol_value_lbl.add_theme_color_override("font_color", Color(0.56, 0.98, 0.66))
	crt.add_child(_vol_value_lbl)

	_vol_slider = HSlider.new()
	_vol_slider.position = Vector2(30, 114)
	_vol_slider.size = Vector2(568, 44)
	_vol_slider.min_value = 0.0
	_vol_slider.max_value = 100.0
	_vol_slider.step = 5.0
	_vol_slider.value = AudioManager.get_master_volume_percent()
	_vol_slider.value_changed.connect(func(v: float) -> void:
		AudioManager.set_master_volume_percent(v)
		_vol_value_lbl.text = "%d%%" % int(v)
	)
	crt.add_child(_vol_slider)

	_btn_mute = SkeuoUI.make_button("ÁUDIO: LIGADO", Vector2(30, 174), Vector2(568, 72), "green", Color(0.92, 1.0, 0.94), 21)
	_btn_mute.pressed.connect(func() -> void:
		AudioManager.set_muted(not AudioManager.is_muted())
		_refresh_options_ui()
		AudioManager.play_click()
	)
	crt.add_child(_btn_mute)

	_btn_vib = SkeuoUI.make_button("VIBRAÇÃO TÁTIL: LIGADA", Vector2(30, 260), Vector2(568, 72), "green", Color(0.92, 1.0, 0.94), 20)
	_btn_vib.pressed.connect(func() -> void:
		SaveManager.set_vibration(not SaveManager.vibration_enabled)
		_refresh_options_ui()
		AudioManager.play_click()
		AudioManager.vibrate(70, 1.0)
	)
	crt.add_child(_btn_vib)

	_btn_motion = SkeuoUI.make_button("REDUZIR TREMORES/FLASHES: NÃO", Vector2(30, 346), Vector2(568, 72), "steel", Color(0.92, 0.96, 0.94), 19)
	_btn_motion.pressed.connect(func() -> void:
		SaveManager.set_reduce_motion(not SaveManager.reduce_motion)
		_refresh_options_ui()
		AudioManager.play_click()
	)
	crt.add_child(_btn_motion)

	# === BANCADA INTERATIVA DO MONITOR GEIGER ANALÓGICO (VISUAL + SOM + HAPTICS!) ===
	var geiger_hdr := Label.new()
	geiger_hdr.position = Vector2(30, 444)
	geiger_hdr.size = Vector2(568, 30)
	geiger_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	geiger_hdr.add_theme_font_size_override("font_size", 18)
	geiger_hdr.add_theme_color_override("font_color", Color(0.56, 0.98, 0.66))
	geiger_hdr.text = "☢ CALIBRAÇÃO DO MONITOR GEIGER (SOM + VIBRAÇÃO)"
	crt.add_child(geiger_hdr)

	_geiger_test_canvas = Control.new()
	_geiger_test_canvas.position = Vector2(30, 480)
	_geiger_test_canvas.size = Vector2(568, 312)
	_geiger_test_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_geiger_test_canvas.draw.connect(_draw_geiger_tester)
	crt.add_child(_geiger_test_canvas)

	_geiger_test_readout = Label.new()
	_geiger_test_readout.position = Vector2(30, 800)
	_geiger_test_readout.size = Vector2(568, 42)
	_geiger_test_readout.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_geiger_test_readout.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_geiger_test_readout.add_theme_font_size_override("font_size", 22)
	_geiger_test_readout.add_theme_color_override("font_color", Color(0.52, 0.98, 0.58))
	_geiger_test_readout.text = "✔ STANDBY — 0.2 mSv (SEGURO)"
	crt.add_child(_geiger_test_readout)

	var btn_test := SkeuoUI.make_button("☢  TESTAR MONITOR GEIGER", Vector2(30, 856), Vector2(568, 86), "amber", Color(1.0, 0.96, 0.84), 22)
	btn_test.pressed.connect(_start_geiger_test)
	crt.add_child(btn_test)

	var save_note := Label.new()
	save_note.position = Vector2(30, 962)
	save_note.size = Vector2(568, 120)
	save_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	save_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	save_note.add_theme_font_size_override("font_size", 16)
	save_note.add_theme_color_override("font_color", Color(0.78, 0.92, 0.80))
	save_note.text = "Na Fase 1, valores a partir de 2.5 mSv indicam sobrevivente CONTAMINADO (ponteiro no vermelho + pulsos rápidos).\nPreferências e finais são salvos automaticamente no aparelho."
	crt.add_child(save_note)

	var btn_close := SkeuoUI.make_button("VOLTAR AO MENU", Vector2(134, 1154), Vector2(400, 84), "green", Color(0.94, 1.0, 0.96), 22)
	btn_close.pressed.connect(func() -> void:
		AudioManager.play_click()
		_geiger_test_active = false
		_options_modal.visible = false
	)
	frame.add_child(btn_close)
	_refresh_options_ui()


func _start_geiger_test() -> void:
	_geiger_test_active = true
	_geiger_test_elapsed = 0.0
	_geiger_test_tick = 0.0
	_geiger_test_peak = _rng.randf_range(3.6, 4.8)
	_geiger_test_msv = 0.2
	AudioManager.play_geiger(0.35)
	AudioManager.vibrate(45, 0.75)


func _draw_geiger_tester() -> void:
	var c: Control = _geiger_test_canvas
	var w: float = c.size.x
	var h: float = c.size.y

	# Chassi escuro do aparelho de teste com janela de varredura
	c.draw_rect(Rect2(0, 0, w, h), Color(0.05, 0.06, 0.055))
	var border_col: Color = Color(0.98, 0.28, 0.22) if _geiger_test_msv >= 2.5 else (Color(0.98, 0.78, 0.24) if _geiger_test_msv >= 1.2 else Color(0.26, 0.68, 0.42))
	c.draw_rect(Rect2(0, 0, w, h), border_col, false, 3.0)

	# Barra de varredura luminosa durante o teste
	if _geiger_test_active:
		var prog: float = clampf(_geiger_test_elapsed / _geiger_test_duration, 0.0, 1.0)
		var scan_x: float = 12.0 + absf(sin(prog * PI * 3.0)) * (w - 24.0)
		c.draw_line(Vector2(scan_x, 8), Vector2(scan_x, h - 8), Color(border_col.r, border_col.g, border_col.b, 0.55), 4.0)
		c.draw_rect(Rect2(scan_x - 14.0, 8, 28.0, h - 16), Color(border_col.r, border_col.g, border_col.b, 0.12))

	# Mostrador analógico real (mesmo VU Geiger usado na Fase 1!)
	var mw: float = 280.0
	var mh: float = 208.0
	var mx: float = w * 0.5 - mw * 0.5
	var my: float = 20.0
	c.draw_rect(Rect2(mx + 5, my + 7, mw, mh), Color(0.0, 0.0, 0.0, 0.65))
	if _vu_tex != null:
		c.draw_texture_rect(_vu_tex, Rect2(mx, my, mw, mh), false)
		var pivot := Vector2(mx + mw * 0.5, my + mh * 0.78)
		var norm: float = clampf(_geiger_test_msv / 5.0, 0.0, 1.0)
		var ang: float = lerpf(-PI * 0.5 - 0.66, -PI * 0.5 + 0.66, norm)
		var tip := pivot + Vector2(cos(ang), sin(ang)) * (mh * 0.52)
		c.draw_line(pivot + Vector2(2, 2), tip + Vector2(2, 2), Color(0.0, 0.0, 0.0, 0.40), 3.6)
		c.draw_line(pivot, tip, Color(0.10, 0.08, 0.06), 3.6)
		c.draw_circle(pivot, 7.0, Color(0.16, 0.14, 0.12))
		c.draw_circle(pivot, 3.2, Color(0.58, 0.52, 0.46))
	else:
		c.draw_rect(Rect2(mx, my, mw, mh), Color(0.12, 0.12, 0.10))

	# Knobs laterais decorativos
	if _knob_tex != null:
		c.draw_texture_rect(_knob_tex, Rect2(32, 82, 74, 74), false)
		c.draw_texture_rect(_knob_tex, Rect2(w - 106, 82, 74, 74), false)

	# 3 LEDs indicadores de faixa (Verde = Seguro | Âmbar = Leve | Vermelho = Perigo!)
	var led_y: float = 248.0
	var is_safe: bool = _geiger_test_msv < 1.2
	var is_warn: bool = _geiger_test_msv >= 1.2 and _geiger_test_msv < 2.5
	var is_danger: bool = _geiger_test_msv >= 2.5
	if _led_g_on != null:
		c.draw_texture_rect(_led_g_on, Rect2(146, led_y, 40, 40), false, Color.WHITE if is_safe else Color(0.28, 0.28, 0.28))
	if _led_a_on != null:
		c.draw_texture_rect(_led_a_on, Rect2(264, led_y, 40, 40), false, Color.WHITE if is_warn else Color(0.28, 0.28, 0.28))
	if _led_r_on != null:
		var pulse_r: bool = is_danger and (not _geiger_test_active or sin(_time * 22.0) > -0.2)
		c.draw_texture_rect(_led_r_on, Rect2(382, led_y, 40, 40), false, Color.WHITE if pulse_r else Color(0.28, 0.28, 0.28))

	# Barrinha de intensidade radioativa na base
	var bar_w: float = (w - 48.0) * clampf(_geiger_test_msv / 5.0, 0.02, 1.0)
	c.draw_rect(Rect2(24, h - 18, w - 48.0, 10), Color(0.09, 0.11, 0.10))
	c.draw_rect(Rect2(24, h - 18, bar_w, 10), border_col)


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

	if _options_modal != null and _options_modal.visible:
		if _geiger_test_active:
			_geiger_test_elapsed += delta
			_geiger_test_tick += delta
			var prog: float = clampf(_geiger_test_elapsed / _geiger_test_duration, 0.0, 1.0)
			# Sobe suavemente até o pico radioativo (0..0.72) e depois retorna ao repouso (0.72..1.0)
			var curve: float = sin(prog * PI * 1.15) if prog < 0.75 else lerpf(0.85, 0.0, (prog - 0.75) / 0.25)
			var jitter: float = _rng.randf_range(-0.28, 0.34) * clampf(curve + 0.2, 0.0, 1.0)
			_geiger_test_msv = clampf(0.2 + curve * _geiger_test_peak + jitter, 0.1, 5.0)

			var danger: float = clampf(_geiger_test_msv / 4.5, 0.15, 1.0)
			var tick_interval: float = lerpf(0.28, 0.14, danger)
			if _geiger_test_tick >= tick_interval:
				_geiger_test_tick = 0.0
				AudioManager.play_geiger(danger)
				AudioManager.vibrate(int(lerpf(32.0, 75.0, danger)), lerpf(0.55, 1.0, danger))

			if _geiger_test_elapsed >= _geiger_test_duration:
				_geiger_test_active = false
				_geiger_test_msv = 0.2

			if _geiger_test_readout != null:
				if not _geiger_test_active:
					_geiger_test_readout.text = "✔ STANDBY — 0.2 mSv (SEGURO)"
					_geiger_test_readout.add_theme_color_override("font_color", Color(0.52, 0.98, 0.58))
				elif _geiger_test_msv >= 2.5:
					_geiger_test_readout.text = "☢ %.1f mSv — PERIGO / CONTAMINADO!" % _geiger_test_msv
					_geiger_test_readout.add_theme_color_override("font_color", Color(0.98, 0.34, 0.26))
				elif _geiger_test_msv >= 1.2:
					_geiger_test_readout.text = "▲ %.1f mSv — EXPOSIÇÃO LEVE" % _geiger_test_msv
					_geiger_test_readout.add_theme_color_override("font_color", Color(0.98, 0.80, 0.28))
				else:
					_geiger_test_readout.text = "✔ %.1f mSv — NÍVEL SEGURO" % _geiger_test_msv
					_geiger_test_readout.add_theme_color_override("font_color", Color(0.52, 0.98, 0.58))
		else:
			_geiger_test_msv = 0.2 + sin(_time * 2.2) * 0.05
		if _geiger_test_canvas != null:
			_geiger_test_canvas.queue_redraw()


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
