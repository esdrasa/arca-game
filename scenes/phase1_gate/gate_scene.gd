extends Control

## Fase 1 — O Portão da Arca (Layout HD 1280x720): inspeção sob pressão nuclear.

const GATE_TIME_SECONDS: float = 150.0

var _candidates: Array[ResidentData] = []
var _index: int = 0
var _time_left: float = GATE_TIME_SECONDS
var _phase_finished: bool = false
var _transition_lock: bool = false

var _geiger_checked: bool = false
var _dossier_checked: bool = false
var _interrogated: bool = false

# UI refs
var _top_label: Label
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
		_finish_gate_phase("SIRENE NUCLEAR! O TEMPO ACABOU — AS PORTAS ESTÃO SELANDO!")


func _build_ui() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)

	# Fundo geral
	var bg := ColorRect.new()
	bg.color = Color(0.08, 0.09, 0.10)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	# Barra superior
	var top_bar := ColorRect.new()
	top_bar.color = Color(0.12, 0.15, 0.14)
	top_bar.position = Vector2(0, 0)
	top_bar.size = Vector2(1280, 52)
	add_child(top_bar)

	_top_label = _make_label(Vector2(24, 13), Vector2(1232, 28), 18, Color(0.84, 0.96, 0.74))
	add_child(_top_label)

	# Esquerda: Retrato na cabine
	_portrait = PortraitView.new()
	_portrait.position = Vector2(24, 72)
	_portrait.size = Vector2(540, 310)
	add_child(_portrait)

	# Esquerda: Caixa de fala do candidato
	var quote_bg := _make_panel(Vector2(24, 396), Vector2(540, 224), Color(0.11, 0.13, 0.12), Color(0.28, 0.34, 0.30))
	add_child(quote_bg)

	_quote_label = RichTextLabel.new()
	_quote_label.position = Vector2(40, 410)
	_quote_label.size = Vector2(508, 196)
	_quote_label.bbcode_enabled = true
	_quote_label.add_theme_font_size_override("normal_font_size", 17)
	_quote_label.add_theme_color_override("default_color", Color(0.90, 0.92, 0.88))
	add_child(_quote_label)

	# Direita: Ficha / Passaporte
	var doc_bg := _make_panel(Vector2(588, 72), Vector2(668, 240), Color(0.15, 0.14, 0.12), Color(0.48, 0.42, 0.30))
	add_child(doc_bg)

	_doc_label = RichTextLabel.new()
	_doc_label.position = Vector2(608, 86)
	_doc_label.size = Vector2(628, 212)
	_doc_label.bbcode_enabled = true
	_doc_label.add_theme_font_size_override("normal_font_size", 18)
	_doc_label.add_theme_color_override("default_color", Color(0.96, 0.92, 0.82))
	add_child(_doc_label)

	# Direita: Botões de ferramentas de inspeção
	_btn_geiger = _make_button("CONTADOR GEIGER", Vector2(588, 326), Vector2(214, 52), Color(0.20, 0.35, 0.24), 15)
	_btn_geiger.pressed.connect(_on_geiger_pressed)
	add_child(_btn_geiger)

	_btn_dossier = _make_button("DOSSIÊ POLÍTICO (-5s)", Vector2(814, 326), Vector2(216, 52), Color(0.20, 0.28, 0.40), 15)
	_btn_dossier.pressed.connect(_on_dossier_pressed)
	add_child(_btn_dossier)

	_btn_interrogate = _make_button("INTERROGAR (-5s)", Vector2(1042, 326), Vector2(214, 52), Color(0.38, 0.28, 0.18), 15)
	_btn_interrogate.pressed.connect(_on_interrogate_pressed)
	add_child(_btn_interrogate)

	# Direita: Terminal de resultados (Geiger + Dossiê)
	var term_bg := _make_panel(Vector2(588, 396), Vector2(668, 224), Color(0.05, 0.10, 0.08), Color(0.24, 0.50, 0.34))
	add_child(term_bg)

	_terminal_label = RichTextLabel.new()
	_terminal_label.position = Vector2(608, 412)
	_terminal_label.size = Vector2(628, 192)
	_terminal_label.bbcode_enabled = true
	_terminal_label.add_theme_font_size_override("normal_font_size", 17)
	_terminal_label.add_theme_color_override("default_color", Color(0.55, 0.94, 0.64))
	add_child(_terminal_label)

	# Rodapé: Carimbos de decisão
	_btn_approve = _make_button("APROVAR ENTRADA NA ARCA", Vector2(24, 640), Vector2(604, 60), Color(0.16, 0.48, 0.26), 19)
	_btn_approve.pressed.connect(_on_approve_pressed)
	add_child(_btn_approve)

	_btn_reject = _make_button("BARRAR CANDIDATO", Vector2(652, 640), Vector2(604, 60), Color(0.54, 0.18, 0.18), 19)
	_btn_reject.pressed.connect(_on_reject_pressed)
	add_child(_btn_reject)

	# Overlay final de transição para Fase 2
	_end_overlay = ColorRect.new()
	_end_overlay.color = Color(0.04, 0.05, 0.05, 0.95)
	_end_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_end_overlay.visible = false
	add_child(_end_overlay)

	_end_summary = _make_label(Vector2(100, 120), Vector2(1080, 340), 22, Color(0.96, 0.86, 0.55))
	_end_summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_end_summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_end_overlay.add_child(_end_summary)

	var btn_enter := _make_button("SELAR ESCOTILHA -> INICIAR FASE 2 (A ARCA)", Vector2(340, 500), Vector2(600, 72), Color(0.20, 0.48, 0.34), 20)
	btn_enter.pressed.connect(_on_enter_ark_pressed)
	_end_overlay.add_child(btn_enter)


func _load_current_candidate() -> void:
	if GameState.approved_residents.size() >= GameState.MAX_ARK_SLOTS:
		_finish_gate_phase("TODAS AS 5 VAGAS PREENCHIDAS! PORTAS DA ARCA SELANDO...")
		return
	if _index >= _candidates.size():
		_finish_gate_phase("FILA ENCERRADA! PORTAS DA ARCA SELANDO COM OS SELECIONADOS...")
		return

	var r: ResidentData = _candidates[_index]
	_geiger_checked = false
	_dossier_checked = false
	_interrogated = false
	_transition_lock = false

	_portrait.set_resident(r)
	_quote_label.text = "[color=#c8d8b0]CANDIDATO DIZ:[/color]\n\"%s\"" % r.quote

	var doc_color: String = "#7ae582" if r.doc_status == "VÁLIDO" else "#f4a261"
	var bribe_txt: String = ""
	if r.bribe_supplies > 0:
		bribe_txt = "\n[color=#ffd166]* OFERTA POLÍTICA: +%d Suprimentos na entrada[/color]" % r.bribe_supplies

	_doc_label.text = (
		"[color=#f4d35e]PASSAPORTE DA ARCA #%02d[/color]\n\n" % (_index + 1) +
		"NOME: %s (%d anos)\n" % [r.display_name, r.age] +
		"PROFISSÃO: [color=#90e0ef]%s[/color]\n" % r.profession +
		"FACÇÃO: %s\n" % r.faction +
		"DOCUMENTO: [color=%s]%s[/color]%s" % [doc_color, r.doc_status, bribe_txt]
	)

	_terminal_label.text = "[color=#6abf7b]> TERMINAL DE TRIAGEM PRONTO.\n> Use CONTADOR GEIGER, DOSSIÊ POLÍTICO ou INTERROGAR antes de decidir.[/color]"
	_btn_geiger.disabled = false
	_btn_dossier.disabled = false
	_btn_interrogate.disabled = false
	_update_top_bar()


func _update_top_bar() -> void:
	var mins: int = int(_time_left) / 60
	var secs: int = int(_time_left) % 60
	_top_label.text = "FASE 1: PORTÃO DA ARCA   |   VAGAS: %d/%d   |   FILA: %d/%d   |   SUPRIMENTOS: %d   |   IMPACTO: %02d:%02d" % [
		GameState.approved_residents.size(),
		GameState.MAX_ARK_SLOTS,
		mini(_index + 1, _candidates.size()),
		_candidates.size(),
		GameState.supplies,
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
			status = "[color=#ffd166]ALERTA LEVE[/color]"
		lines.append("> LEITURA GEIGER: %.1f mSv — %s" % [r.radiation_msv, status])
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
	AudioManager.play_stamp_reject()
	_advance_after_delay()


func _advance_after_delay() -> void:
	_update_top_bar()
	var timer := get_tree().create_timer(0.45)
	await timer.timeout
	_index += 1
	_load_current_candidate()


func _finish_gate_phase(headline: String) -> void:
	_phase_finished = true
	AudioManager.play_alert()
	if GameState.approved_residents.is_empty():
		GameState.approve_resident(_candidates[0])
	var names: Array[String] = []
	for r: ResidentData in GameState.approved_residents:
		names.append("• %s (%s)" % [r.display_name, r.profession])
	_end_summary.text = "%s\n\nMORADORES DENTRO DA ARCA (%d):\n\n%s" % [
		headline,
		GameState.approved_residents.size(),
		"\n".join(names)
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
	normal.border_color = bg_col.lightened(0.3)
	normal.set_border_width_all(2)
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = bg_col.lightened(0.15)
	var disabled := normal.duplicate() as StyleBoxFlat
	disabled.bg_color = Color(0.15, 0.16, 0.17)
	disabled.border_color = Color(0.24, 0.25, 0.26)
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", hover)
	btn.add_theme_stylebox_override("disabled", disabled)
	return btn
