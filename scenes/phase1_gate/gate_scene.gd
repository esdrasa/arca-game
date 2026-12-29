extends Control

## Fase 1 — O Portão da Arca sob iminência nuclear:
## - Cronômetro regressivo contínuo com onda de choque se aproximando e explosões distantes
## - Bateria limitada no Detector Geiger (4 cargas) + animação lenta de varredura (~2.2s)
## - Animação de descriptografia do Dossiê (~2.6s) e digitação do Interrogatório (~1.6s)
##   enquanto o relógio nuclear continua correndo!

const GATE_TIME_SECONDS: float = 110.0
const MAX_GEIGER_CHARGES: int = 4
const GEIGER_DURATION: float = 2.2
const DOSSIER_DURATION: float = 2.6
const INTERROGATE_DURATION: float = 1.6

var _candidates: Array[ResidentData] = []
var _index: int = 0
var _time_left: float = GATE_TIME_SECONDS
var _geiger_charges: int = MAX_GEIGER_CHARGES
var _phase_finished: bool = false
var _transition_lock: bool = false

# Estado de inspeção do candidato atual
var _geiger_checked: bool = false
var _dossier_checked: bool = false
var _interrogated: bool = false
var _active_task: String = "" # "", "geiger", "dossier", "interrogate"
var _task_elapsed: float = 0.0
var _task_tick_accum: float = 0.0

# Escalada de urgência
var _next_blast_timer: float = 18.0
var _heartbeat_timer: float = 0.0
var _rng := RandomNumberGenerator.new()

# UI refs
var _led_header: Label
var _top_stats: Label
var _shockwave_bar: ProgressBar
var _shockwave_lbl: Label
var _portrait: PortraitView
var _quote_label: RichTextLabel
var _doc_label: RichTextLabel
var _battery_label: Label
var _terminal_label: RichTextLabel
var _progress_bar: ProgressBar
var _btn_geiger: Button
var _btn_dossier: Button
var _btn_interrogate: Button
var _btn_approve: Button
var _btn_reject: Button
var _end_overlay: ColorRect
var _end_summary: Label


func _ready() -> void:
	_rng.randomize()
	GameState.reset_run()
	_candidates = CandidatesFactory.create_mvp_candidates()
	_build_ui()
	_load_current_candidate()


func _process(delta: float) -> void:
	if _phase_finished:
		return

	_time_left = maxf(_time_left - delta, 0.0)
	var urgency: float = clampf(1.0 - (_time_left / GATE_TIME_SECONDS), 0.0, 1.0)
	_portrait.urgency = urgency

	# Explosões nucleares distantes cada vez mais frequentes
	_next_blast_timer -= delta
	if _next_blast_timer <= 0.0:
		_portrait.trigger_blast_flash(0.55 + urgency * 0.45)
		AudioManager.play_distant_explosion()
		_next_blast_timer = lerpf(21.0, 7.5, urgency)

	# Batimento cardíaco acelerando nos últimos 35 segundos!
	if _time_left <= 35.0 and _time_left > 0.0:
		_heartbeat_timer -= delta
		if _heartbeat_timer <= 0.0:
			AudioManager.play_heartbeat()
			_heartbeat_timer = lerpf(0.95, 0.42, clampf((35.0 - _time_left) / 35.0, 0.0, 1.0))

	# Atualiza animações demoradas (Geiger / Dossiê / Interrogatório) com o relógio correndo!
	if _active_task != "":
		_process_active_task(delta)

	_update_top_bar(urgency)

	if _time_left <= 0.0:
		_finish_gate_phase("ONDA DE CHOQUE ATINGIU O SETOR! COMPORTA SELADA DE EMERGÊNCIA!")


func _process_active_task(delta: float) -> void:
	if _index >= _candidates.size():
		_active_task = ""
		return
	var r: ResidentData = _candidates[_index]
	_task_elapsed += delta
	_task_tick_accum += delta

	if _active_task == "geiger":
		var p: float = clampf(_task_elapsed / GEIGER_DURATION, 0.0, 1.0)
		_progress_bar.visible = true
		_progress_bar.value = p * 100.0
		_portrait.update_geiger_animation(p)
		if _task_tick_accum >= 0.24:
			_task_tick_accum = 0.0
			AudioManager.play_geiger(clampf(r.radiation_msv / 4.2, 0.12, 1.0))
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
		if _task_tick_accum >= 0.20:
			_task_tick_accum = 0.0
			AudioManager.play_data_beep(0.85 + p * 0.5)
		var step_txt: String = "> CONECTANDO REDE FEDERAL..."
		if p > 0.35:
			step_txt += "\n> DESCRIPTOGRAFANDO ARQUIVO CONFIDENCIAL [%d%%]..." % int(p * 100.0)
		if p > 0.70:
			step_txt += "\n> CRUZANDO BIOMETRIA E HISTÓRICO POLÍTICO..."
		_terminal_label.text = "[color=#ffd166]%s[/color]" % step_txt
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
		_quote_label.text = "[color=#e9c46a]%s NA PORTA:[/color]\n\"%s\"\n\n[color=#ffd166]RESPOSTA:[/color] \"%s\"" % [
			r.display_name.to_upper(), r.quote, partial
		]
		if _task_tick_accum >= 0.16:
			_task_tick_accum = 0.0
			AudioManager.play_data_beep(0.65)
		if p >= 1.0:
			_interrogated = true
			_active_task = ""
			_progress_bar.visible = false
			_refresh_tool_buttons()


func _build_ui() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)

	var bg := ColorRect.new()
	bg.color = Color(0.045, 0.045, 0.05)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	# Barra superior com display LED + proximidade da onda de choque
	var top_bar := ColorRect.new()
	top_bar.color = Color(0.085, 0.08, 0.075)
	top_bar.position = Vector2(0, 0)
	top_bar.size = Vector2(1280, 56)
	add_child(top_bar)

	var led_panel := _make_panel(Vector2(18, 8), Vector2(168, 40), Color(0.03, 0.03, 0.03), Color(0.42, 0.24, 0.16))
	add_child(led_panel)

	_led_header = _make_label(Vector2(24, 13), Vector2(156, 30), 20, Color(0.98, 0.48, 0.18))
	_led_header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_led_header)

	_top_stats = _make_label(Vector2(200, 8), Vector2(680, 24), 16, Color(0.90, 0.88, 0.82))
	add_child(_top_stats)

	_shockwave_lbl = _make_label(Vector2(200, 32), Vector2(680, 20), 13, Color(0.98, 0.42, 0.30))
	add_child(_shockwave_lbl)

	_shockwave_bar = ProgressBar.new()
	_shockwave_bar.position = Vector2(900, 14)
	_shockwave_bar.size = Vector2(362, 28)
	_shockwave_bar.min_value = 0.0
	_shockwave_bar.max_value = 100.0
	_shockwave_bar.show_percentage = false
	var bar_bg := StyleBoxFlat.new()
	bar_bg.bg_color = Color(0.14, 0.08, 0.08)
	bar_bg.border_color = Color(0.55, 0.22, 0.18)
	bar_bg.set_border_width_all(2)
	var bar_fill := StyleBoxFlat.new()
	bar_fill.bg_color = Color(0.88, 0.24, 0.18)
	_shockwave_bar.add_theme_stylebox_override("background", bar_bg)
	_shockwave_bar.add_theme_stylebox_override("fill", bar_fill)
	add_child(_shockwave_bar)

	# ESQUERDA: Janela da comporta blindada
	_portrait = PortraitView.new()
	_portrait.position = Vector2(18, 66)
	_portrait.size = Vector2(676, 460)
	add_child(_portrait)

	# ESQUERDA INFERIOR: Fala do candidato
	var quote_bg := _make_panel(Vector2(18, 534), Vector2(676, 170), Color(0.08, 0.08, 0.085), Color(0.30, 0.24, 0.20))
	add_child(quote_bg)

	_quote_label = RichTextLabel.new()
	_quote_label.position = Vector2(34, 546)
	_quote_label.size = Vector2(644, 146)
	_quote_label.bbcode_enabled = true
	_quote_label.add_theme_font_size_override("normal_font_size", 16)
	_quote_label.add_theme_color_override("default_color", Color(0.90, 0.89, 0.85))
	add_child(_quote_label)

	# DIREITA: Painel metálico de controle
	var right_shell := _make_panel(Vector2(708, 66), Vector2(554, 638), Color(0.11, 0.11, 0.115), Color(0.28, 0.24, 0.20))
	add_child(right_shell)

	var doc_bg := _make_panel(Vector2(724, 80), Vector2(522, 204), Color(0.14, 0.13, 0.11), Color(0.46, 0.36, 0.24))
	add_child(doc_bg)

	_doc_label = RichTextLabel.new()
	_doc_label.position = Vector2(740, 90)
	_doc_label.size = Vector2(490, 184)
	_doc_label.bbcode_enabled = true
	_doc_label.add_theme_font_size_override("normal_font_size", 16)
	_doc_label.add_theme_color_override("default_color", Color(0.95, 0.91, 0.82))
	add_child(_doc_label)

	# Indicador de Bateria do Geiger
	_battery_label = _make_label(Vector2(724, 290), Vector2(522, 24), 14, Color(0.55, 0.94, 0.58))
	add_child(_battery_label)

	# Botões de inspeção (agora com tempo real de execução + bateria no Geiger!)
	_btn_geiger = _make_button("GEIGER (2.2s)", Vector2(724, 318), Vector2(166, 48), Color(0.18, 0.30, 0.20), 14)
	_btn_geiger.pressed.connect(_on_geiger_pressed)
	add_child(_btn_geiger)

	_btn_dossier = _make_button("DOSSIÊ (2.6s)", Vector2(902, 318), Vector2(166, 48), Color(0.18, 0.24, 0.34), 14)
	_btn_dossier.pressed.connect(_on_dossier_pressed)
	add_child(_btn_dossier)

	_btn_interrogate = _make_button("PERGUNTAR (1.6s)", Vector2(1080, 318), Vector2(166, 48), Color(0.36, 0.24, 0.16), 14)
	_btn_interrogate.pressed.connect(_on_interrogate_pressed)
	add_child(_btn_interrogate)

	# Terminal de resultados + barra de progresso de operação
	var term_bg := _make_panel(Vector2(724, 376), Vector2(522, 186), Color(0.04, 0.06, 0.05), Color(0.24, 0.42, 0.30))
	add_child(term_bg)

	_terminal_label = RichTextLabel.new()
	_terminal_label.position = Vector2(740, 386)
	_terminal_label.size = Vector2(490, 140)
	_terminal_label.bbcode_enabled = true
	_terminal_label.add_theme_font_size_override("normal_font_size", 15)
	_terminal_label.add_theme_color_override("default_color", Color(0.62, 0.90, 0.64))
	add_child(_terminal_label)

	_progress_bar = ProgressBar.new()
	_progress_bar.position = Vector2(740, 534)
	_progress_bar.size = Vector2(490, 18)
	_progress_bar.min_value = 0.0
	_progress_bar.max_value = 100.0
	_progress_bar.visible = false
	var pbg := StyleBoxFlat.new()
	pbg.bg_color = Color(0.08, 0.14, 0.10)
	var pfill := StyleBoxFlat.new()
	pfill.bg_color = Color(0.32, 0.88, 0.46)
	_progress_bar.add_theme_stylebox_override("background", pbg)
	_progress_bar.add_theme_stylebox_override("fill", pfill)
	add_child(_progress_bar)

	# Botões de decisão (sempre acessíveis mesmo se quiser abortar uma checagem lenta por desespero!)
	_btn_approve = _make_button("LIBERAR ENTRADA", Vector2(724, 578), Vector2(254, 108), Color(0.16, 0.40, 0.24), 18)
	_btn_approve.pressed.connect(_on_approve_pressed)
	add_child(_btn_approve)

	_btn_reject = _make_button("FECHAR PORTA\n(BARRAR)", Vector2(992, 578), Vector2(254, 108), Color(0.48, 0.16, 0.14), 18)
	_btn_reject.pressed.connect(_on_reject_pressed)
	add_child(_btn_reject)

	# Overlay final
	_end_overlay = ColorRect.new()
	_end_overlay.color = Color(0.03, 0.035, 0.04, 0.95)
	_end_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_end_overlay.visible = false
	add_child(_end_overlay)

	_end_summary = _make_label(Vector2(100, 92), Vector2(1080, 398), 20, Color(0.96, 0.84, 0.52))
	_end_summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_end_summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_end_overlay.add_child(_end_summary)

	var btn_enter := _make_button("SELAR COMPORTA -> DESCER PARA A ARCA (FASE 2)", Vector2(310, 524), Vector2(660, 74), Color(0.22, 0.42, 0.28), 20)
	btn_enter.pressed.connect(_on_enter_ark_pressed)
	_end_overlay.add_child(btn_enter)


func _load_current_candidate() -> void:
	if GameState.approved_residents.size() >= GameState.MAX_ARK_SLOTS:
		_finish_gate_phase("TODAS AS %d VAGAS PREENCHIDAS! COMPORTAS SELANDO..." % GameState.MAX_ARK_SLOTS)
		return
	if _index >= _candidates.size():
		_finish_gate_phase("FILA ENCERRADA! COMPORTAS SELANDO COM OS SELECIONADOS...")
		return

	var r: ResidentData = _candidates[_index]
	_geiger_checked = false
	_dossier_checked = false
	_interrogated = false
	_active_task = ""
	_transition_lock = false
	_progress_bar.visible = false

	_portrait.set_resident(r)
	_quote_label.text = "[color=#e9c46a]%s NA PORTA:[/color]\n\"%s\"" % [r.display_name.to_upper(), r.quote]

	var doc_color: String = "#7ae582" if r.doc_status == "VÁLIDO" else "#f4a261"
	var extra_txt: String = ""
	if r.bribe_supplies > 0:
		extra_txt = "\n[color=#ffd166]* ACORDO POLÍTICO: +%d Suprimentos imediatos[/color]" % r.bribe_supplies
	elif r.has_trait("terminal_illness"):
		extra_txt = "\n[color=#ff9f9f]* ALERTA HUMANO: Criança em estado terminal (não contagioso)[/color]"

	_doc_label.text = (
		"[color=#f4a261]REGISTRO DE ACESSO — ARCA COMPACTA #04[/color]\n" +
		"NOME: [color=#ffffff]%s[/color] (%d anos)\n" % [r.display_name, r.age] +
		"FUNÇÃO: [color=#90e0ef]%s[/color]\n" % r.profession +
		"FACÇÃO: %s\n" % r.faction +
		"PASSAPORTE: [color=%s]%s[/color]%s" % [doc_color, r.doc_status, extra_txt]
	)

	_terminal_label.text = "[color=#76b87f]> EQUIPAMENTO PRONTO.\n> Cada verificação consome tempo real enquanto a onda de choque avança![/color]"
	_refresh_battery_ui()
	_refresh_tool_buttons()
	_update_top_bar(clampf(1.0 - (_time_left / GATE_TIME_SECONDS), 0.0, 1.0))


func _refresh_battery_ui() -> void:
	var blocks: String = ""
	for i in range(MAX_GEIGER_CHARGES):
		blocks += "█ " if i < _geiger_charges else "░ "
	var pct: int = int((float(_geiger_charges) / float(MAX_GEIGER_CHARGES)) * 100.0)
	_battery_label.text = "BATERIA DO DETECTOR GEIGER:  %s (%d/%d cargas — %d%%)" % [blocks, _geiger_charges, MAX_GEIGER_CHARGES, pct]
	if _geiger_charges == 0:
		_battery_label.add_theme_color_override("font_color", Color(0.96, 0.30, 0.24))
	elif _geiger_charges == 1:
		_battery_label.add_theme_color_override("font_color", Color(0.98, 0.76, 0.24))
	else:
		_battery_label.add_theme_color_override("font_color", Color(0.55, 0.94, 0.58))


func _refresh_tool_buttons() -> void:
	var busy: bool = _active_task != "" or _transition_lock or _phase_finished
	_btn_geiger.disabled = busy or _geiger_checked or _geiger_charges <= 0
	_btn_geiger.text = "SEM BATERIA" if _geiger_charges <= 0 else ("GEIGER OK" if _geiger_checked else "GEIGER (-25%)")
	_btn_dossier.disabled = busy or _dossier_checked
	_btn_dossier.text = "DOSSIÊ OK" if _dossier_checked else "DOSSIÊ (2.6s)"
	_btn_interrogate.disabled = busy or _interrogated
	_btn_interrogate.text = "INTERROGADO" if _interrogated else "PERGUNTAR (1.6s)"


func _update_top_bar(urgency: float) -> void:
	var mins: int = int(_time_left) / 60
	var secs: int = int(_time_left) % 60
	_led_header.text = "PORTA %02d/%02d" % [mini(_index + 1, _candidates.size()), _candidates.size()]
	_top_stats.text = "VAGAS: %d/%d   |   SUPRIMENTOS: %d   |   IMPACTO EM: %02d:%02d" % [
		GameState.approved_residents.size(),
		GameState.MAX_ARK_SLOTS,
		GameState.supplies,
		mins,
		secs
	]
	if _time_left <= 35.0:
		_top_stats.add_theme_color_override("font_color", Color(0.98, 0.34, 0.26))
	elif _time_left <= 65.0:
		_top_stats.add_theme_color_override("font_color", Color(0.98, 0.78, 0.32))
	else:
		_top_stats.add_theme_color_override("font_color", Color(0.90, 0.88, 0.82))

	var dist_km: float = maxf(0.1, lerpf(24.0, 0.2, urgency))
	_shockwave_lbl.text = "⚠ ONDA DE CHOQUE NUCLEAR APROXIMANDO: %.1f km" % dist_km
	_shockwave_bar.value = urgency * 100.0


func _on_geiger_pressed() -> void:
	if _phase_finished or _transition_lock or _geiger_checked or _geiger_charges <= 0 or _active_task != "":
		return
	var r: ResidentData = _candidates[_index]
	_geiger_charges -= 1
	_refresh_battery_ui()
	_active_task = "geiger"
	_task_elapsed = 0.0
	_task_tick_accum = 0.0
	_portrait.start_geiger_animation(r.radiation_msv)
	_terminal_label.text = "[color=#76b87f]> LIGANDO DETECTOR GEIGER... MANTENHA O CANDIDATO PARADO...[/color]"
	_refresh_tool_buttons()


func _on_dossier_pressed() -> void:
	if _phase_finished or _transition_lock or _dossier_checked or _active_task != "":
		return
	_active_task = "dossier"
	_task_elapsed = 0.0
	_task_tick_accum = 0.0
	AudioManager.play_click()
	_refresh_tool_buttons()


func _on_interrogate_pressed() -> void:
	if _phase_finished or _transition_lock or _interrogated or _active_task != "":
		return
	_active_task = "interrogate"
	_task_elapsed = 0.0
	_task_tick_accum = 0.0
	AudioManager.play_click()
	_refresh_tool_buttons()


func _refresh_terminal() -> void:
	var r: ResidentData = _candidates[_index]
	var lines: Array[String] = []
	if _geiger_checked:
		var status: String = "[color=#7ae582]SEGURO[/color]"
		if r.radiation_msv >= 2.5:
			status = "[color=#ff595e]PERIGO / CONTAMINADO![/color]"
		elif r.radiation_msv >= 1.2:
			status = "[color=#ffd166]EXPOSIÇÃO LEVE[/color]"
		lines.append("> GEIGER: %.1f mSv — %s" % [r.radiation_msv, status])
	if _dossier_checked:
		lines.append("\n> [color=#90e0ef]%s[/color]" % r.dossier_note)
	if lines.is_empty():
		lines.append("> Nenhuma verificação concluída ainda.")
	_terminal_label.text = "\n".join(lines)


func _on_approve_pressed() -> void:
	if _phase_finished or _transition_lock:
		return
	_cancel_active_task()
	_transition_lock = true
	var r: ResidentData = _candidates[_index]
	GameState.approve_resident(r)
	_portrait.show_stamp(true)
	AudioManager.play_stamp_approve()
	_advance_after_delay()


func _on_reject_pressed() -> void:
	if _phase_finished or _transition_lock:
		return
	_cancel_active_task()
	_transition_lock = true
	var r: ResidentData = _candidates[_index]
	GameState.reject_resident(r)
	_portrait.show_stamp(false)
	_portrait.close_doors()
	AudioManager.play_door_slam()
	_advance_after_delay()


func _cancel_active_task() -> void:
	if _active_task == "geiger":
		_portrait.finish_geiger_animation()
	_active_task = ""
	_progress_bar.visible = false


func _advance_after_delay() -> void:
	_refresh_tool_buttons()
	var timer := get_tree().create_timer(0.50)
	await timer.timeout
	_index += 1
	_load_current_candidate()


func _finish_gate_phase(headline: String) -> void:
	_phase_finished = true
	_cancel_active_task()
	_portrait.close_doors()
	AudioManager.play_distant_explosion()
	if GameState.approved_residents.is_empty():
		GameState.approve_resident(_candidates[0])
	var names: Array[String] = []
	for r: ResidentData in GameState.approved_residents:
		names.append("• %s — %s" % [r.display_name, r.profession])
	var extra_guilt: String = ""
	if GameState.rejected_terminal_family:
		extra_guilt = "\n\n(Você barrou Marcos e a pequena Sofia no portão. O silêncio pesa.)"
	_end_summary.text = "%s\n\nSOBREVIVENTES SELECIONADOS (%d):\n\n%s%s" % [
		headline,
		GameState.approved_residents.size(),
		"\n".join(names),
		extra_guilt
	]
	_end_overlay.visible = true


func _on_enter_ark_pressed() -> void:
	AudioManager.play_click()
	get_tree().change_scene_to_file("res://scenes/phase2_ark/ark_scene.tscn")


func _make_panel(pos: Vector2, sz: Vector2, fill: Color, border: Color) -> Panel:
	var p := Panel.new()
	p.position = pos
	p.size = sz
	var sb := StyleBoxFlat.new()
	sb.bg_color = fill
	sb.border_color = border
	sb.set_border_width_all(2)
	p.add_theme_stylebox_override("panel", sb)
	return p


func _make_label(pos: Vector2, sz: Vector2, font_sz: int, col: Color) -> Label:
	var lbl := Label.new()
	lbl.position = pos
	lbl.size = sz
	lbl.add_theme_font_size_override("font_size", font_sz)
	lbl.add_theme_color_override("font_color", col)
	return lbl


func _make_button(txt: String, pos: Vector2, sz: Vector2, bg_col: Color, font_sz: int = 16) -> Button:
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
	var disabled := normal.duplicate() as StyleBoxFlat
	disabled.bg_color = Color(0.13, 0.13, 0.14)
	disabled.border_color = Color(0.22, 0.22, 0.23)
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", hover)
	btn.add_theme_stylebox_override("disabled", disabled)
	return btn
