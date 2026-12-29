extends Control

## Fase 1 — O Portão da Arca: estética sombria industrial inspirada em "The Last Elevator"
## com comporta blindada frontal à esquerda e painel metálico de controle + documentos à direita.

const GATE_TIME_SECONDS: float = 180.0

var _candidates: Array[ResidentData] = []
var _index: int = 0
var _time_left: float = GATE_TIME_SECONDS
var _phase_finished: bool = false
var _transition_lock: bool = false

var _geiger_checked: bool = false
var _dossier_checked: bool = false
var _interrogated: bool = false

# UI refs
var _led_header: Label
var _top_stats: Label
var _portrait: PortraitView
var _quote_label: RichTextLabel
var _doc_label: RichTextLabel
var _terminal_label: RichTextLabel
var _btn_geiger: Button
var _btn_dossier: Button
var _btn_interrogate: Button
var _btn_approve: Button
var _btn_reject: Button
var _end_overlay: ColorRect
var _end_summary: Label


func _ready() -> void:
	GameState.reset_run()
	_candidates = CandidatesFactory.create_mvp_candidates()
	_build_ui()
	_load_current_candidate()


func _process(delta: float) -> void:
	if _phase_finished:
		return
	_time_left = maxf(_time_left - delta, 0.0)
	_update_top_bar()
	if _time_left <= 0.0:
		_finish_gate_phase("SIRENE NUCLEAR! O TEMPO ACABOU — COMPORTAS SELANDO!")


func _build_ui() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)

	# Fundo metálico industrial escuro
	var bg := ColorRect.new()
	bg.color = Color(0.05, 0.05, 0.055)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	# Barra superior estilo painel LED industrial (como o display "50F / 41" das referências)
	var top_bar := ColorRect.new()
	top_bar.color = Color(0.09, 0.085, 0.08)
	top_bar.position = Vector2(0, 0)
	top_bar.size = Vector2(1280, 50)
	add_child(top_bar)

	var led_panel := _make_panel(Vector2(18, 7), Vector2(168, 36), Color(0.03, 0.03, 0.03), Color(0.36, 0.24, 0.16))
	add_child(led_panel)

	_led_header = _make_label(Vector2(24, 11), Vector2(156, 28), 20, Color(0.98, 0.48, 0.18))
	_led_header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_led_header)

	_top_stats = _make_label(Vector2(204, 13), Vector2(1056, 26), 17, Color(0.86, 0.84, 0.78))
	add_child(_top_stats)

	# ESQUERDA: Grande janela da comporta blindada (visão em 1ª pessoa do corredor!)
	_portrait = PortraitView.new()
	_portrait.position = Vector2(18, 62)
	_portrait.size = Vector2(676, 466)
	add_child(_portrait)

	# ESQUERDA INFERIOR: Legenda / fala do candidato na porta
	var quote_bg := _make_panel(Vector2(18, 536), Vector2(676, 168), Color(0.08, 0.08, 0.085), Color(0.30, 0.24, 0.20))
	add_child(quote_bg)

	_quote_label = RichTextLabel.new()
	_quote_label.position = Vector2(34, 548)
	_quote_label.size = Vector2(644, 144)
	_quote_label.bbcode_enabled = true
	_quote_label.add_theme_font_size_override("normal_font_size", 17)
	_quote_label.add_theme_color_override("default_color", Color(0.90, 0.89, 0.85))
	add_child(_quote_label)

	# DIREITA: Painel metálico lateral da Arca (como o painel de botões do elevador!)
	var right_shell := _make_panel(Vector2(708, 62), Vector2(554, 642), Color(0.11, 0.11, 0.115), Color(0.28, 0.24, 0.20))
	add_child(right_shell)

	# Ficha / Passaporte no topo do painel direito
	var doc_bg := _make_panel(Vector2(724, 78), Vector2(522, 224), Color(0.14, 0.13, 0.11), Color(0.46, 0.36, 0.24))
	add_child(doc_bg)

	_doc_label = RichTextLabel.new()
	_doc_label.position = Vector2(740, 90)
	_doc_label.size = Vector2(490, 200)
	_doc_label.bbcode_enabled = true
	_doc_label.add_theme_font_size_override("normal_font_size", 16)
	_doc_label.add_theme_color_override("default_color", Color(0.95, 0.91, 0.82))
	add_child(_doc_label)

	# Botões de inspeção industrial
	_btn_geiger = _make_button("GEIGER", Vector2(724, 314), Vector2(166, 48), Color(0.18, 0.28, 0.20), 15)
	_btn_geiger.pressed.connect(_on_geiger_pressed)
	add_child(_btn_geiger)

	_btn_dossier = _make_button("DOSSIÊ (-5s)", Vector2(902, 314), Vector2(166, 48), Color(0.18, 0.24, 0.32), 15)
	_btn_dossier.pressed.connect(_on_dossier_pressed)
	add_child(_btn_dossier)

	_btn_interrogate = _make_button("PERGUNTAR (-5s)", Vector2(1080, 314), Vector2(166, 48), Color(0.34, 0.24, 0.16), 14)
	_btn_interrogate.pressed.connect(_on_interrogate_pressed)
	add_child(_btn_interrogate)

	# Terminal de saída (estilo monitor verde-âmbar antigo)
	var term_bg := _make_panel(Vector2(724, 374), Vector2(522, 186), Color(0.04, 0.06, 0.05), Color(0.24, 0.42, 0.30))
	add_child(term_bg)

	_terminal_label = RichTextLabel.new()
	_terminal_label.position = Vector2(740, 386)
	_terminal_label.size = Vector2(490, 162)
	_terminal_label.bbcode_enabled = true
	_terminal_label.add_theme_font_size_override("normal_font_size", 16)
	_terminal_label.add_theme_color_override("default_color", Color(0.62, 0.90, 0.64))
	add_child(_terminal_label)

	# Botões táteis metálicos grandes de decisão (estilo OPEN / CLOSE do elevador)
	_btn_approve = _make_button("LIBERAR ENTRADA", Vector2(724, 578), Vector2(254, 108), Color(0.16, 0.40, 0.24), 18)
	_btn_approve.pressed.connect(_on_approve_pressed)
	add_child(_btn_approve)

	_btn_reject = _make_button("FECHAR PORTA\n(BARRAR)", Vector2(992, 578), Vector2(254, 108), Color(0.48, 0.16, 0.14), 18)
	_btn_reject.pressed.connect(_on_reject_pressed)
	add_child(_btn_reject)

	# Overlay final de transição para Fase 2
	_end_overlay = ColorRect.new()
	_end_overlay.color = Color(0.03, 0.035, 0.04, 0.95)
	_end_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_end_overlay.visible = false
	add_child(_end_overlay)

	_end_summary = _make_label(Vector2(100, 96), Vector2(1080, 390), 21, Color(0.96, 0.84, 0.52))
	_end_summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_end_summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_end_overlay.add_child(_end_summary)

	var btn_enter := _make_button("SELAR COMPORTA -> DESCER PARA A ARCA (FASE 2)", Vector2(310, 520), Vector2(660, 74), Color(0.22, 0.42, 0.28), 20)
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
	_transition_lock = false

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

	_terminal_label.text = "[color=#76b87f]> SENSORES DA COMPORTA ATIVOS.\n> Faça a checagem de radiação, consulte o dossiê ou interrogue antes de abrir.[/color]"
	_btn_geiger.disabled = false
	_btn_dossier.disabled = false
	_btn_interrogate.disabled = false
	_update_top_bar()


func _update_top_bar() -> void:
	var mins: int = int(_time_left) / 60
	var secs: int = int(_time_left) % 60
	_led_header.text = "PORTA %02d/%02d" % [mini(_index + 1, _candidates.size()), _candidates.size()]
	_top_stats.text = "VAGAS NA ARCA: %d/%d   |   SUPRIMENTOS: %d   |   MORAL INICIAL: %d   |   IMPACTO NUCLEAR: %02d:%02d" % [
		GameState.approved_residents.size(),
		GameState.MAX_ARK_SLOTS,
		GameState.supplies,
		GameState.morale,
		mins,
		secs
	]


func _on_geiger_pressed() -> void:
	if _phase_finished or _transition_lock or _geiger_checked:
		return
	var r: ResidentData = _candidates[_index]
	_geiger_checked = true
	_btn_geiger.disabled = true
	_portrait.trigger_geiger_scan()
	AudioManager.play_geiger(clampf(r.radiation_msv / 4.0, 0.1, 1.0))
	_refresh_terminal()


func _on_dossier_pressed() -> void:
	if _phase_finished or _transition_lock or _dossier_checked:
		return
	_dossier_checked = true
	_btn_dossier.disabled = true
	_time_left = maxf(_time_left - 5.0, 0.0)
	AudioManager.play_click()
	_refresh_terminal()


func _on_interrogate_pressed() -> void:
	if _phase_finished or _transition_lock or _interrogated:
		return
	var r: ResidentData = _candidates[_index]
	_interrogated = true
	_btn_interrogate.disabled = true
	_time_left = maxf(_time_left - 5.0, 0.0)
	AudioManager.play_click()
	_quote_label.text += "\n\n[color=#ffd166]RESPOSTA:[/color] \"%s\"" % r.interrogate_reply


func _refresh_terminal() -> void:
	var r: ResidentData = _candidates[_index]
	var lines: Array[String] = []
	if _geiger_checked:
		var status: String = "[color=#7ae582]SEGURO[/color]"
		if r.radiation_msv >= 2.5:
			status = "[color=#ff595e]PERIGO / CONTAMINADO![/color]"
		elif r.radiation_msv >= 1.0:
			status = "[color=#ffd166]EXPOSIÇÃO LEVE[/color]"
		lines.append("> GEIGER: %.1f mSv — %s" % [r.radiation_msv, status])
	if _dossier_checked:
		lines.append("\n> [color=#90e0ef]%s[/color]" % r.dossier_note)
	_terminal_label.text = "\n".join(lines)


func _on_approve_pressed() -> void:
	if _phase_finished or _transition_lock:
		return
	_transition_lock = true
	var r: ResidentData = _candidates[_index]
	GameState.approve_resident(r)
	_portrait.show_stamp(true)
	AudioManager.play_stamp_approve()
	_advance_after_delay()


func _on_reject_pressed() -> void:
	if _phase_finished or _transition_lock:
		return
	_transition_lock = true
	var r: ResidentData = _candidates[_index]
	GameState.reject_resident(r)
	_portrait.show_stamp(false)
	_portrait.close_doors()
	AudioManager.play_stamp_reject()
	_advance_after_delay()


func _advance_after_delay() -> void:
	_update_top_bar()
	var timer := get_tree().create_timer(0.55)
	await timer.timeout
	_index += 1
	_load_current_candidate()


func _finish_gate_phase(headline: String) -> void:
	_phase_finished = true
	_portrait.close_doors()
	AudioManager.play_alert()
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
