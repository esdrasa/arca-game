extends Control

## Fase 1 — 36 Estações, Vagão Único Danificado (8 Vagas) — Fullscreen Mobile 720x1560:
## - Preenche 100% da tela do Galaxy S24+ sem barras pretas e com fontes grandes legíveis (18-23px)
## - Invasões rápidas e imprevisíveis (Cachorro, Rato e Maníaco) com 3 frames de ataque + fim de jogo letal
## - Falas apenas escritas (sem vozes sintéticas), incluindo reações atrás do vidro ao barrar e diálogo emocionante da família!

const GATE_TIME_SECONDS: float = 210.0
const MAX_GEIGER_CHARGES: int = 6
const MAX_DOSSIER_QUERIES: int = 7
const GEIGER_DURATION: float = 1.9
const DOSSIER_DURATION: float = 2.2
const INTERROGATE_DURATION: float = 1.3

var _stops: Array[Dictionary] = []
var _stop_idx: int = 0
var _person_in_stop_idx: int = 0
var _time_left: float = GATE_TIME_SECONDS
var _geiger_charges: int = MAX_GEIGER_CHARGES
var _dossier_queries: int = MAX_DOSSIER_QUERIES
var _phase_finished: bool = false
var _transition_lock: bool = false

# Estado de inspeção do candidato atual
var _geiger_checked: bool = false
var _dossier_checked: bool = false
var _interrogated: bool = false
var _inspect_active: bool = false
var _active_task: String = ""
var _task_elapsed: float = 0.0
var _task_tick_accum: float = 0.0

# Estado de invasão rápida (Maníaco / Cachorro / Rato Radioativo!)
var _rush_active: bool = false
var _rush_kind: String = ""
var _rush_elapsed: float = 0.0
var _rush_duration: float = 1.35

var _next_blast_timer: float = 17.0
var _heartbeat_timer: float = 0.0
var _rng := RandomNumberGenerator.new()

# UI refs
var _led_header: Label
var _top_stats: Label
var _shockwave_bar: ProgressBar
var _shockwave_lbl: Label
var _portrait: WagonDoorView
var _rail_view: RailCartView
var _rusty_panel: RustyPanelBackdrop
var _quote_label: RichTextLabel
var _doc_label: RichTextLabel
var _battery_label: Label
var _terminal_label: RichTextLabel
var _progress_bar: ProgressBar
var _btn_inspect: Button
var _btn_geiger: Button
var _btn_dossier: Button
var _btn_interrogate: Button
var _btn_approve: Button
var _btn_reject: Button
var _end_overlay: ColorRect
var _end_summary: Label
var _btn_end_continue: Button


func _ready() -> void:
	_rng.randomize()
	GameState.reset_run()
	_stops = CandidatesFactory.create_station_stops(GameState.run_seed)
	_build_ui()
	_rail_view.reset_track(_stops.size())
	_load_current_stop()


func _unhandled_input(event: InputEvent) -> void:
	if _phase_finished:
		return
	if _rush_active and event is InputEventKey and event.pressed and event.keycode == KEY_SPACE:
		_on_block_rush()
		get_viewport().set_input_as_handled()


func _current_resident() -> ResidentData:
	if _stop_idx >= _stops.size():
		return null
	var ppl: Array = _stops[_stop_idx]["people"]
	if _person_in_stop_idx >= ppl.size():
		return null
	return ppl[_person_in_stop_idx] as ResidentData


func _process(delta: float) -> void:
	if _phase_finished:
		return

	_time_left = maxf(_time_left - delta, 0.0)
	var urgency: float = clampf(1.0 - (_time_left / GATE_TIME_SECONDS), 0.0, 1.0)
	_portrait.urgency = urgency
	_rail_view.urgency = urgency
	_rusty_panel.urgency = urgency
	_rusty_panel.alert_active = _rush_active

	if _rush_active:
		_rush_elapsed += delta
		var rp: float = clampf(_rush_elapsed / _rush_duration, 0.0, 1.0)
		_portrait.update_rush_threat(rp)
		if rp >= 1.0:
			_on_rush_breached()

	_next_blast_timer -= delta
	if _next_blast_timer <= 0.0:
		_portrait.trigger_blast_flash(0.55 + urgency * 0.45)
		AudioManager.play_distant_explosion()
		_next_blast_timer = lerpf(21.0, 7.0, urgency)

	if _time_left <= 35.0 and _time_left > 0.0:
		_heartbeat_timer -= delta
		if _heartbeat_timer <= 0.0:
			AudioManager.play_heartbeat()
			_heartbeat_timer = lerpf(0.95, 0.42, clampf((35.0 - _time_left) / 35.0, 0.0, 1.0))

	if _active_task != "" and not _rush_active:
		_process_active_task(delta)

	_update_top_bar(urgency)

	if _time_left <= 0.0:
		_finish_gate_phase("ONDA DE CHOQUE ATINGIU O TÚNEL! VAGÃO DISPARANDO PARA A ARCA #04!")


func _process_active_task(delta: float) -> void:
	var r := _current_resident()
	if r == null:
		_active_task = ""
		return
	_task_elapsed += delta
	_task_tick_accum += delta

	if _active_task == "geiger":
		var p: float = clampf(_task_elapsed / GEIGER_DURATION, 0.0, 1.0)
		_progress_bar.visible = true
		_progress_bar.value = p * 100.0
		_portrait.update_geiger_animation(p)
		if _task_tick_accum >= 0.22:
			_task_tick_accum = 0.0
			var danger: float = clampf(r.radiation_msv / 4.2, 0.12, 1.0)
			AudioManager.play_geiger(danger)
			if r.radiation_msv >= 2.2:
				AudioManager.vibrate(45, 0.95)
			else:
				AudioManager.vibrate(28, 0.45)
		if p >= 1.0:
			_geiger_checked = true
			_active_task = ""
			_progress_bar.visible = false
			_portrait.finish_geiger_animation()
			_refresh_terminal()
			_refresh_tool_buttons()

	elif _active_task == "dossier":
		var p: float = clampf(_task_elapsed / DOSSIER_DURATION, 0.0, 1.0)
		_progress_bar.visible = true
		_progress_bar.value = p * 100.0
		if _task_tick_accum >= 0.18:
			_task_tick_accum = 0.0
			AudioManager.play_data_beep(0.85 + p * 0.5)
		var step_txt: String = "> ACESSANDO SERVIDOR DANIFICADO..."
		if p > 0.35:
			step_txt += "\n> DESCRIPTOGRAFANDO DOSSIÊ [%d%%]..." % int(p * 100.0)
		if p > 0.70:
			step_txt += "\n> CRUZANDO BIOMETRIA MILITAR..."
		_terminal_label.text = "[color=#72ff88]%s[/color]" % step_txt
		if p >= 1.0:
			_dossier_checked = true
			_active_task = ""
			_progress_bar.visible = false
			AudioManager.play_click()
			_refresh_terminal()
			_refresh_tool_buttons()

	elif _active_task == "interrogate":
		var p: float = clampf(_task_elapsed / INTERROGATE_DURATION, 0.0, 1.0)
		_progress_bar.visible = true
		_progress_bar.value = p * 100.0
		var chars: int = int(ceil(float(r.interrogate_reply.length()) * p))
		var partial: String = r.interrogate_reply.left(chars)
		_quote_label.text = "[color=#6aff84]%s:[/color] \"%s\"\n[color=#ffd166]RESPOSTA:[/color] \"%s\"" % [
			r.display_name.to_upper(), r.quote, partial
		]
		if _task_tick_accum >= 0.15:
			_task_tick_accum = 0.0
			AudioManager.play_data_beep(0.65)
		if p >= 1.0:
			_interrogated = true
			_active_task = ""
			_progress_bar.visible = false
			_portrait.set_talking(false)
			_refresh_tool_buttons()


func _build_ui() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)

	var bg := TextureRect.new()
	bg.texture = SkeuoUI.tex("tex_riveted_rust_steel.png")
	bg.stretch_mode = TextureRect.STRETCH_TILE
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.modulate = Color(0.32, 0.30, 0.28)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	# Barra superior metálica full-bleed (cobre topo seguro + barra de status + onda de choque)
	var top_bar := SkeuoUI.make_panel(Vector2(0, 0), Vector2(720, 134), "riveted", Color(0.92, 0.90, 0.88))
	add_child(top_bar)
	add_child(SkeuoUI.make_hazard_strip(Vector2(0, 130), Vector2(720, 5), 0.78))

	var led_panel := SkeuoUI.make_panel(Vector2(12, 34), Vector2(164, 46), "crt_green")
	add_child(led_panel)

	_led_header = _make_label(Vector2(16, 40), Vector2(156, 34), 20, Color(0.36, 0.98, 0.50))
	_led_header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_led_header.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(_led_header)

	_top_stats = _make_label(Vector2(182, 40), Vector2(464, 34), 18, Color(0.48, 0.98, 0.58))
	_top_stats.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(_top_stats)

	var btn_pause := SkeuoUI.make_button("⏸", Vector2(654, 34), Vector2(54, 46), "steel", Color(0.96, 0.98, 0.92), 20)
	btn_pause.pressed.connect(PauseManager.open_pause)
	add_child(btn_pause)

	_shockwave_lbl = _make_label(Vector2(16, 90), Vector2(316, 28), 17, Color(0.98, 0.54, 0.28))
	add_child(_shockwave_lbl)

	_shockwave_bar = ProgressBar.new()
	_shockwave_bar.position = Vector2(336, 92)
	_shockwave_bar.size = Vector2(370, 24)
	_shockwave_bar.min_value = 0.0
	_shockwave_bar.max_value = 100.0
	_shockwave_bar.show_percentage = false
	SkeuoUI.style_progress_bar(_shockwave_bar, Color(0.90, 0.28, 0.16), Color(0.08, 0.05, 0.04))
	add_child(_shockwave_bar)

	# TOPO CENTRAL: Janela ALTA do Vagão com French Doors e Personagens PS2 articulados (696x536)!
	_portrait = WagonDoorView.new()
	_portrait.position = Vector2(12, 140)
	_portrait.size = Vector2(696, 536)
	add_child(_portrait)

	# MEIO/INFERIOR: Console Skeuomórfico Vertical Expandido (696x728)
	_rusty_panel = RustyPanelBackdrop.new()
	_rusty_panel.position = Vector2(12, 682)
	_rusty_panel.size = Vector2(696, 728)
	add_child(_rusty_panel)

	# Display CRT 1: Passaporte com fonte GRANDE (18px)
	var doc_bg := SkeuoUI.make_panel(Vector2(26, 708), Vector2(668, 134), "crt_green")
	add_child(doc_bg)

	_doc_label = RichTextLabel.new()
	_doc_label.position = Vector2(42, 718)
	_doc_label.size = Vector2(636, 114)
	_doc_label.bbcode_enabled = true
	_doc_label.add_theme_font_size_override("normal_font_size", 18)
	_doc_label.add_theme_color_override("default_color", Color(0.56, 0.98, 0.66))
	add_child(_doc_label)

	# Display CRT 2: Fala do Sobrevivente com fonte GRANDE (18px)
	var quote_bg := SkeuoUI.make_panel(Vector2(26, 848), Vector2(668, 126), "crt_green")
	add_child(quote_bg)

	_quote_label = RichTextLabel.new()
	_quote_label.position = Vector2(42, 858)
	_quote_label.size = Vector2(636, 108)
	_quote_label.bbcode_enabled = true
	_quote_label.add_theme_font_size_override("normal_font_size", 18)
	_quote_label.add_theme_color_override("default_color", Color(0.80, 0.98, 0.84))
	add_child(_quote_label)

	_battery_label = _make_label(Vector2(26, 984), Vector2(668, 24), 16, Color(0.50, 0.98, 0.58))
	_battery_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_battery_label)

	# 4 Botões de ferramentas grandes para polegar (60px de altura, fonte 16px!)
	_btn_inspect = SkeuoUI.make_button("ZOOM ROSTO", Vector2(26, 1012), Vector2(162, 60), "steel", Color(0.86, 1.0, 0.96), 16)
	_btn_inspect.pressed.connect(_on_inspect_pressed)
	add_child(_btn_inspect)

	_btn_geiger = SkeuoUI.make_button("GEIGER (6)", Vector2(194, 1012), Vector2(162, 60), "green", Color(0.88, 1.0, 0.90), 16)
	_btn_geiger.pressed.connect(_on_geiger_pressed)
	add_child(_btn_geiger)

	_btn_dossier = SkeuoUI.make_button("DOSSIÊ (7)", Vector2(362, 1012), Vector2(162, 60), "steel", Color(0.88, 0.96, 1.0), 16)
	_btn_dossier.pressed.connect(_on_dossier_pressed)
	add_child(_btn_dossier)

	_btn_interrogate = SkeuoUI.make_button("PERGUNTAR", Vector2(530, 1012), Vector2(162, 60), "amber", Color(1.0, 0.96, 0.84), 16)
	_btn_interrogate.pressed.connect(_on_interrogate_pressed)
	add_child(_btn_interrogate)

	# Display CRT 3: Terminal de Inteligência / Geiger / Alertas (fonte 18px!)
	var term_bg := SkeuoUI.make_panel(Vector2(26, 1086), Vector2(668, 148), "crt_green")
	add_child(term_bg)

	_terminal_label = RichTextLabel.new()
	_terminal_label.position = Vector2(42, 1096)
	_terminal_label.size = Vector2(636, 108)
	_terminal_label.bbcode_enabled = true
	_terminal_label.add_theme_font_size_override("normal_font_size", 18)
	_terminal_label.add_theme_color_override("default_color", Color(0.52, 0.98, 0.62))
	add_child(_terminal_label)

	_progress_bar = ProgressBar.new()
	_progress_bar.position = Vector2(42, 1210)
	_progress_bar.size = Vector2(636, 16)
	_progress_bar.min_value = 0.0
	_progress_bar.max_value = 100.0
	_progress_bar.visible = false
	SkeuoUI.style_progress_bar(_progress_bar, Color(0.32, 0.96, 0.48), Color(0.03, 0.08, 0.05))
	add_child(_progress_bar)

	# 2 Botões GIGANTES na zona do polegar ocupando toda a largura do console (326x142 cada, fonte 23px!)
	_btn_approve = SkeuoUI.make_button("EMBARCAR\nNO VAGÃO", Vector2(26, 1254), Vector2(326, 142), "green", Color(0.92, 1.0, 0.94), 23)
	_btn_approve.pressed.connect(_on_approve_pressed)
	add_child(_btn_approve)

	_btn_reject = SkeuoUI.make_button("BARRAR /\nFECHAR PORTA", Vector2(368, 1254), Vector2(326, 142), "red", Color(1.0, 0.94, 0.92), 23)
	_btn_reject.pressed.connect(_on_reject_pressed)
	add_child(_btn_reject)

	# RODAPÉ: Túnel Ferroviário Grunge Deslizante (36 Estações) ocupando toda a base!
	_rail_view = RailCartView.new()
	_rail_view.position = Vector2(12, 1418)
	_rail_view.size = Vector2(696, 128)
	add_child(_rail_view)

	# Overlay final vertical em aço rebitado + tela CRT (720x1560)
	_end_overlay = ColorRect.new()
	_end_overlay.color = Color(0.02, 0.025, 0.025, 0.92)
	_end_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_end_overlay.visible = false
	add_child(_end_overlay)

	var end_frame := SkeuoUI.make_panel(Vector2(20, 110), Vector2(680, 1320), "riveted")
	_end_overlay.add_child(end_frame)
	var end_crt := SkeuoUI.make_panel(Vector2(22, 28), Vector2(636, 1126), "crt_green")
	end_frame.add_child(end_crt)

	_end_summary = _make_label(Vector2(22, 24), Vector2(592, 1078), 22, Color(0.62, 0.98, 0.70))
	_end_summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_end_summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	end_crt.add_child(_end_summary)

	_btn_end_continue = SkeuoUI.make_button("SELAR ESCOTILHA -> ENTRAR NA ARCA #04", Vector2(22, 1180), Vector2(636, 108), "green", Color(0.92, 1.0, 0.94), 21)
	_btn_end_continue.pressed.connect(_on_enter_ark_pressed)
	end_frame.add_child(_btn_end_continue)


func _load_current_stop() -> void:
	if GameState.approved_residents.size() >= GameState.MAX_ARK_SLOTS:
		_finish_gate_phase("VAGÃO LOTADO (%d/%d)! PARTINDO DIRETO PARA A PORTA DA ARCA RESERVA #04!" % [GameState.MAX_ARK_SLOTS, GameState.MAX_ARK_SLOTS])
		return
	if _stop_idx >= _stops.size():
		_finish_gate_phase("ESTAÇÃO 36/36 CONCLUÍDA! VAGÃO ENTRANDO NA ARCA RESERVA #04!")
		return

	var stop: Dictionary = _stops[_stop_idx]
	var ppl: Array = stop["people"]
	var r: ResidentData = _current_resident()
	if r == null:
		_stop_idx += 1
		_person_in_stop_idx = 0
		_load_current_stop()
		return

	_geiger_checked = false
	_dossier_checked = false
	_interrogated = false
	_inspect_active = false
	_active_task = ""
	_transition_lock = false
	_progress_bar.visible = false
	_portrait.clear_rush_threat()

	_portrait.set_resident_arriving(r, _stop_idx, 0)
	_rail_view.set_current_gate(_stop_idx, r)

	SkeuoUI.style_progress_bar(_progress_bar, Color(0.32, 0.96, 0.48), Color(0.03, 0.08, 0.05))
	_quote_label.text = "[color=#6aff84]%s:[/color]\n\"%s\"" % [r.display_name.to_upper(), r.quote]

	var doc_color: String = "#55ff7a" if r.doc_status == "VÁLIDO" else "#ffb703"
	var extra_txt: String = ""
	if r.bribe_supplies > 0:
		extra_txt = "  [color=#ffd166](+%d Sup.)[/color]" % r.bribe_supplies
	elif r.has_trait("terminal_illness"):
		extra_txt = "  [color=#ff8a8a](Criança doente)[/color]"

	_doc_label.text = (
		"NOME: [color=#ffffff]%s[/color] (%d anos)\n" % [r.display_name, r.age] +
		"FUNÇÃO: [color=#72efdd]%s[/color]  |  %s\n" % [r.profession, r.faction] +
		"PASSAPORTE: [color=%s]%s[/color]%s" % [doc_color, r.doc_status, extra_txt]
	)

	if _stop_idx == 0 and not SaveManager.tutorial_seen:
		_terminal_label.text = (
			"[color=#72efdd]> GUIA RÁPIDO (ESTAÇÃO 01):[/color]\n" +
			"[color=#4ef570]> 1) Toque em [ZOOM ROSTO] (grátis) para checar olhos/pele/fios.\n" +
			"> 2) Economize GEIGER e DOSSIÊ — e feche a porta rápido contra invasores![/color]"
		)
	else:
		_terminal_label.text = "[color=#4ef570]> TERMINAL ATIVO // ESTAÇÃO E%02d.\n> Use [ZOOM ROSTO] (grátis), gerencie Geiger/Dossiê e vigie invasores![/color]" % (_stop_idx + 1)

	_refresh_battery_ui()
	_refresh_tool_buttons()
	_update_top_bar(clampf(1.0 - (_time_left / GATE_TIME_SECONDS), 0.0, 1.0))

	var threat: String = String(stop.get("rush_threat", ""))
	if threat != "":
		stop["rush_threat"] = ""
		_schedule_rush_threat(threat)


func _schedule_rush_threat(threat: String) -> void:
	var stop_snapshot: int = _stop_idx
	var delay: float = _rng.randf_range(0.35, 2.10)
	await get_tree().create_timer(delay, false).timeout
	if not is_inside_tree() or _phase_finished or _transition_lock or _stop_idx != stop_snapshot:
		return
	_cancel_active_task()
	_rush_active = true
	_rush_kind = threat
	_rush_elapsed = 0.0
	var urgency: float = clampf(1.0 - (_time_left / GATE_TIME_SECONDS), 0.0, 1.0)
	var base_dur: float = 1.45 if threat == "maniac" else (1.35 if threat == "rad_dog" else 1.20)
	var min_dur: float = 1.15 if threat == "maniac" else (1.05 if threat == "rad_dog" else 0.95)
	_rush_duration = lerpf(base_dur, min_dur, urgency)
	_portrait.start_rush_threat(threat)
	if threat == "maniac":
		_quote_label.text = "[color=#ff4d4d]⚠ MANÍACO ARMADO NA PLATAFORMA:[/color]\n\"VOCÊ NÃO VAI ME DEIXAR AQUI! EU VOU ENTRAR À FORÇA!!\""
		_terminal_label.text = "[color=#ff595e]> ALERTA FATAL: MANÍACO INVESTINDO CONTRA A PORTA!\n> FECHE AS PORTAS AGORA OU MORRA![/color]"
	elif threat == "rad_dog":
		_quote_label.text = "[color=#a7f432]☢ FERA RADIOATIVA NA ESTAÇÃO:[/color]\n\"*ROSNADO* — Cachorro radioativo pulando para o vagão!\""
		_terminal_label.text = "[color=#ff595e]> ALERTA FATAL: CACHORRO RADIOATIVO AVANÇANDO!\n> SE ENTRAR É FIM DE JOGO — FECHE A PORTA AGORA![/color]"
	else:
		_quote_label.text = "[color=#a7f432]☢ ALERTA BIOLÓGICO NA ESTAÇÃO:[/color]\n\"*GUINCHO* — Rato radioativo gigante disparando para a porta!\""
		_terminal_label.text = "[color=#ff595e]> ALERTA FATAL: RATO RADIOATIVO AVANÇANDO!\n> SE ENTRAR É FIM DE JOGO — FECHE A PORTA AGORA![/color]"
	_btn_reject.text = "⚠ FECHAR\nPORTA AGORA!"
	_refresh_tool_buttons()


func _on_block_rush() -> void:
	if not _rush_active:
		return
	_rush_active = false
	_transition_lock = true
	SaveManager.record_threat_blocked()
	AudioManager.vibrate(50)
	_portrait.block_rush_threat()
	if _rush_kind == "maniac":
		_terminal_label.text = "[color=#55ff7a]> REFLEXO RÁPIDO! Você bateu as portas na cara do maníaco armado!\n> O vagão escapa para a próxima estação...[/color]"
	elif _rush_kind == "rad_dog":
		_terminal_label.text = "[color=#55ff7a]> POR UM TRIZ! Portas seladas antes de o cachorro radioativo pular!\n> O vagão avança pelos trilhos...[/color]"
	else:
		_terminal_label.text = "[color=#55ff7a]> REFLEXO RÁPIDO! Você fechou as portas e barrou o rato radioativo!\n> O vagão avança pelos trilhos...[/color]"
	await get_tree().create_timer(0.90, false).timeout
	if not is_inside_tree():
		return
	_portrait.clear_rush_threat()
	_btn_reject.text = "BARRAR /\nFECHAR PORTA"
	_rail_view.animate_reject_and_advance(_stop_idx + 1)
	await _portrait.play_reject_and_drive_sequence("", false)
	if not is_inside_tree():
		return
	_stop_idx += 1
	_person_in_stop_idx = 0
	_load_current_stop()


func _on_rush_breached() -> void:
	_rush_active = false
	_transition_lock = true
	_portrait.trigger_blast_flash(1.0)
	AudioManager.play_distant_explosion()
	AudioManager.vibrate(380)

	_phase_finished = true
	GameState.phase1_breach_defeat = _rush_kind
	if _rush_kind == "rad_dog":
		GameState.defeat_reason = "O cachorro radioativo invadiu o vagão aberto."
		_terminal_label.text = "[color=#ff3b30]> ☠ FIM DE JOGO: O CACHORRO RADIOATIVO INVADIU O VAGÃO!\n> PERDA TOTAL DA CABINE...[/color]"
	elif _rush_kind == "rad_rat":
		GameState.defeat_reason = "O rato radioativo invadiu o vagão aberto."
		_terminal_label.text = "[color=#ff3b30]> ☠ FIM DE JOGO: O RATO RADIOATIVO INVADIU O VAGÃO!\n> CONTAMINAÇÃO FATAL NA CABINE...[/color]"
	else:
		GameState.defeat_reason = "O maníaco armado forçou entrada no vagão."
		_terminal_label.text = "[color=#ff3b30]> ☠ FIM DE JOGO: O MANÍACO ARMADO FORÇOU ENTRADA!\n> OPERADOR ABATIDO...[/color]"
	_refresh_tool_buttons()
	await get_tree().create_timer(1.35, false).timeout
	if not is_inside_tree():
		return
	get_tree().change_scene_to_file("res://scenes/phase3_ending/defeat_scene.tscn")


func _refresh_battery_ui() -> void:
	_battery_label.text = "GEIGER: %d/%d   |   LINK DOSSIÊS: %d/%d" % [
		_geiger_charges, MAX_GEIGER_CHARGES, _dossier_queries, MAX_DOSSIER_QUERIES
	]
	if _geiger_charges == 0 and _dossier_queries == 0:
		_battery_label.add_theme_color_override("font_color", Color(0.98, 0.30, 0.24))
	elif _geiger_charges <= 1 or _dossier_queries <= 1:
		_battery_label.add_theme_color_override("font_color", Color(0.98, 0.78, 0.24))
	else:
		_battery_label.add_theme_color_override("font_color", Color(0.42, 0.96, 0.52))


func _refresh_tool_buttons() -> void:
	var busy: bool = _active_task != "" or _transition_lock or _phase_finished or _rush_active
	_btn_inspect.disabled = _transition_lock or _phase_finished or _rush_active
	_btn_inspect.text = "SAIR ZOOM" if _inspect_active else "ZOOM ROSTO"
	_btn_geiger.disabled = busy or _geiger_checked or _geiger_charges <= 0
	_btn_geiger.text = "SEM BAT." if _geiger_charges <= 0 else ("GEIGER OK" if _geiger_checked else "GEIGER (%d)" % _geiger_charges)
	_btn_dossier.disabled = busy or _dossier_checked or _dossier_queries <= 0
	_btn_dossier.text = "SEM LINK" if _dossier_queries <= 0 else ("DOSSIÊ OK" if _dossier_checked else "DOSSIÊ (%d)" % _dossier_queries)
	_btn_interrogate.disabled = busy or _interrogated
	_btn_interrogate.text = "PERG. OK" if _interrogated else "PERGUNTAR"
	_btn_approve.disabled = _transition_lock or _phase_finished or _rush_active


func _update_top_bar(urgency: float) -> void:
	var mins: int = int(_time_left) / 60
	var secs: int = int(_time_left) % 60
	_led_header.text = "EST. %02d/%02d" % [mini(_stop_idx + 1, _stops.size()), _stops.size()]
	_top_stats.text = "VAGAS: %d/%d | SUP: %d | RAD: %d%% | %02d:%02d" % [
		GameState.approved_residents.size(),
		GameState.MAX_ARK_SLOTS,
		GameState.supplies,
		GameState.internal_contamination,
		mins,
		secs
	]
	if _time_left <= 35.0:
		_top_stats.add_theme_color_override("font_color", Color(0.98, 0.34, 0.26))
	elif _time_left <= 65.0:
		_top_stats.add_theme_color_override("font_color", Color(0.98, 0.78, 0.32))
	else:
		_top_stats.add_theme_color_override("font_color", Color(0.45, 0.96, 0.56))

	var dist_km: float = maxf(0.1, lerpf(28.0, 0.2, urgency))
	_shockwave_lbl.text = "⚠ ONDA DE CHOQUE: %.1f km" % dist_km
	_shockwave_bar.value = urgency * 100.0


func _on_inspect_pressed() -> void:
	if _phase_finished or _transition_lock or _rush_active:
		return
	_inspect_active = not _inspect_active
	AudioManager.play_click()
	_portrait.set_inspect_zoom(_inspect_active)
	_refresh_tool_buttons()


func _on_geiger_pressed() -> void:
	if _phase_finished or _transition_lock or _rush_active or _geiger_checked or _geiger_charges <= 0 or _active_task != "":
		return
	var r := _current_resident()
	if r == null:
		return
	_geiger_charges -= 1
	_refresh_battery_ui()
	_active_task = "geiger"
	_task_elapsed = 0.0
	_task_tick_accum = 0.0
	_portrait.start_geiger_animation(r.radiation_msv)
	_terminal_label.text = "[color=#55ff7a]> DETECTOR GEIGER ATIVO... VARRENDO...[/color]"
	_refresh_tool_buttons()


func _on_dossier_pressed() -> void:
	if _phase_finished or _transition_lock or _rush_active or _dossier_checked or _dossier_queries <= 0 or _active_task != "":
		return
	_dossier_queries -= 1
	_refresh_battery_ui()
	_active_task = "dossier"
	_task_elapsed = 0.0
	_task_tick_accum = 0.0
	AudioManager.play_click()
	_refresh_tool_buttons()


func _on_interrogate_pressed() -> void:
	if _phase_finished or _transition_lock or _rush_active or _interrogated or _active_task != "":
		return
	_active_task = "interrogate"
	_task_elapsed = 0.0
	_task_tick_accum = 0.0
	_portrait.set_talking(true)
	AudioManager.play_click()
	_refresh_tool_buttons()


func _refresh_terminal() -> void:
	var r := _current_resident()
	if r == null:
		return
	var lines: Array[String] = []
	if _geiger_checked:
		var status: String = "[color=#55ff7a][✔ SEGURO][/color]"
		if r.radiation_msv >= 2.5:
			status = "[color=#ff595e][☢ PERIGO / CONTAMINADO!][/color]"
		elif r.radiation_msv >= 1.2:
			status = "[color=#ffd166][▲ EXPOSIÇÃO LEVE][/color]"
		lines.append("> GEIGER: %.1f mSv — %s" % [r.radiation_msv, status])
	if _dossier_checked:
		lines.append("> [color=#72efdd]%s[/color]" % r.dossier_note)
	if lines.is_empty():
		lines.append("> Nenhuma verificação concluída.")
	_terminal_label.text = "\n".join(lines)


func _on_approve_pressed() -> void:
	if _phase_finished or _transition_lock or _rush_active:
		return
	var r := _current_resident()
	if r == null:
		return
	_cancel_active_task()
	_transition_lock = true
	if _stop_idx == 0:
		SaveManager.mark_tutorial_seen()
	GameState.approve_resident(r)
	_portrait.show_stamp(true)
	AudioManager.play_stamp_approve()
	AudioManager.vibrate(20)
	_refresh_tool_buttons()

	if GameState.approved_residents.size() >= GameState.MAX_ARK_SLOTS:
		_rail_view.animate_board_and_advance(r, _stop_idx)
		await get_tree().create_timer(0.45, false).timeout
		if not is_inside_tree():
			return
		_load_current_stop()
		return

	_rail_view.animate_board_and_advance(r, _stop_idx + 1)
	await _portrait.play_board_and_drive_sequence()
	if not is_inside_tree():
		return
	_stop_idx += 1
	_person_in_stop_idx = 0
	_load_current_stop()


func _build_reject_line(r: ResidentData) -> String:
	if r.has_trait("terminal_illness") or r.is_pair:
		if r.display_name.contains("Sofia"):
			return "Sofia: \"Vai ficar tudo bem, pai?... Eu tô com frio...\"\nMarcos: \"Vai sim, filha... segura minha mão, não olha pra trás...\""
		return "Pedro: \"Vai ficar tudo bem, pai?... Tá doendo...\"\nCarlos: \"Vai sim, filho... o papai tá aqui com você, segura firme...\""
	if r.profession_tag == "politician" or r.has_trait("corrupt"):
		return "\"Você vai se arrepender de barrar alguém do Conselho! Abra esta porta!\""
	if r.has_trait("contaminated"):
		return "\"Por favor! É só cansaço, eu juro que não estou contaminado! Não fecha!\""
	if r.has_trait("spy"):
		return "\"Maldito... você não faz ideia de quem acabou de deixar para fora!\""
	if r.has_trait("future_despot"):
		return "\"Sem minha visão, vocês vão se destruir dentro dessa Arca!\""
	if r.profession_tag == "medic" or r.profession_tag == "scientist" or r.profession_tag == "engineer":
		return "\"Vocês vão precisar do meu conhecimento lá dentro! Abre essa porta!\""
	if r.profession_tag == "religious":
		return "\"Que Deus perdoe a dureza do seu coração neste último dia...\""
	var generic_lines: Array[String] = [
		"\"EI! ABRE ESSA PORTA! Ainda tem vaga aí dentro, não me abandona!\"",
		"\"POR FAVOR! A onda de choque já está vindo! Não me deixa aqui no escuro!\"",
		"\"Não fecha! Eu trabalho em qualquer coisa, só me deixa entrar!\"",
		"\"Você vai mesmo me deixar morrer nesta plataforma?! Abre!!\""
	]
	return generic_lines[absi(r.id.hash() + _stop_idx) % generic_lines.size()]


func _on_reject_pressed() -> void:
	if _phase_finished:
		return
	if _rush_active:
		_on_block_rush()
		return
	if _transition_lock:
		return
	var r := _current_resident()
	if r == null:
		return
	_cancel_active_task()
	_transition_lock = true
	if _stop_idx == 0:
		SaveManager.mark_tutorial_seen()
	var is_child_family: bool = r.has_trait("terminal_illness") or r.is_pair
	if r.has_trait("spy"):
		SaveManager.record_spy_rejected()
	var reject_line: String = _build_reject_line(r)
	GameState.reject_resident(r)
	_portrait.show_stamp(false)
	AudioManager.vibrate(28)
	_refresh_tool_buttons()

	if is_child_family:
		_quote_label.text = "[color=#ffd6c2]FAMÍLIA (ATRÁS DO VIDRO):[/color]\n%s" % reject_line
		_terminal_label.text = "[color=#ff9f9f]> Você fechou a porta para o pai e a criança doente.\n> O olhar assustado dela permanece colado no vidro blindado enquanto o vagão parte...[/color]"
	else:
		_quote_label.text = "[color=#ff9e7d]%s (ATRÁS DO VIDRO):[/color]\n%s" % [r.display_name.to_upper(), reject_line]
		_terminal_label.text = "[color=#ffaa77]> Porta selada. %s ficou para trás na estação E%02d.[/color]" % [r.display_name, _stop_idx + 1]

	_rail_view.animate_reject_and_advance(_stop_idx + 1)
	await _portrait.play_reject_and_drive_sequence(reject_line, is_child_family)
	if not is_inside_tree():
		return
	_stop_idx += 1
	_person_in_stop_idx = 0
	_load_current_stop()


func _cancel_active_task() -> void:
	if _active_task == "geiger":
		_portrait.finish_geiger_animation()
	_portrait.set_talking(false)
	_active_task = ""
	_progress_bar.visible = false


func _finish_gate_phase(headline: String) -> void:
	_phase_finished = true
	_rush_active = false
	_cancel_active_task()
	_portrait.close_doors()
	_rail_view.animate_final_dash_into_ark()
	AudioManager.play_distant_explosion()
	await get_tree().create_timer(0.85, false).timeout
	if not is_inside_tree():
		return

	if GameState.approved_residents.is_empty():
		GameState.empty_ark_defeat = true
		GameState.defeat_reason = "Nenhum sobrevivente embarcou no vagão antes do impacto."
		_end_summary.text = "VAGÃO VAZIO! VOCÊ NÃO DEIXOU NINGUÉM EMBARCAR!\n\nA Arca Reserva #04 foi selada sem nenhum sobrevivente."
		_btn_end_continue.text = "VER RELATÓRIO DE DERROTA"
		_end_overlay.visible = true
		return

	var names: Array[String] = []
	var anomaly_count: int = 0
	for r: ResidentData in GameState.approved_residents:
		names.append("• %s (%s)" % [r.display_name, r.profession])
		if r.has_trait("contaminated") or r.has_trait("spy"):
			anomaly_count += 1
	var extra_notes: String = ""
	if anomaly_count > 0:
		extra_notes += "\n\n⚠ SENSORES DO VAGÃO: %d leitura(s) biológica(s) ou de rádio anômala(s) detectada(s) a bordo!" % anomaly_count
	if GameState.rejected_terminal_family:
		extra_notes += "\n\n(Você deixou a família com a criança doente para trás na estação.)"
	_end_summary.text = "%s\n\nEMBARCADOS NA ARCA RESERVA #04 (%d/%d) — SEED #%06d:\n\n%s%s" % [
		headline,
		GameState.approved_residents.size(),
		GameState.MAX_ARK_SLOTS,
		GameState.run_seed,
		"\n".join(names),
		extra_notes
	]
	_btn_end_continue.text = "SELAR ESCOTILHA -> ENTRAR NA ARCA #04 (FASE 2)"
	_end_overlay.visible = true


func _on_enter_ark_pressed() -> void:
	AudioManager.play_click()
	if GameState.approved_residents.is_empty():
		get_tree().change_scene_to_file("res://scenes/phase3_ending/defeat_scene.tscn")
	else:
		get_tree().change_scene_to_file("res://scenes/phase2_ark/ark_scene.tscn")


func _make_label(pos: Vector2, sz: Vector2, font_sz: int, col: Color) -> Label:
	var lbl := Label.new()
	lbl.position = pos
	lbl.size = sz
	lbl.add_theme_font_size_override("font_size", font_sz)
	lbl.add_theme_color_override("font_color", col)
	return lbl
