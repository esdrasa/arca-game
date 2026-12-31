class_name ArkMinigamePanel
extends Panel

## Painel Skeuomórfico PS1/PS2 Fullscreen Mobile (684x1172) de 4 mini-games físicos de emergência:
## Fontes grandes (18-26px) e controles táteis amplos para telas modernas (720x1560).

signal minigame_finished(success: bool, summary: String)

var _kind: String = ""
var _active: bool = false
var _time_left: float = 20.0
var _max_time: float = 20.0
var _has_specialist: bool = false
var _specialist_name: String = ""
var _cycle_num: int = 1
var _rng := RandomNumberGenerator.new()
var _beep_accum: float = 0.0
var _time: float = 0.0

var _console_tex: Texture2D
var _junction_tex: Texture2D
var _clipboard_tex: Texture2D
var _vu_tex: Texture2D
var _knob_tex: Texture2D
var _led_g_on: Texture2D
var _led_g_off: Texture2D
var _led_r_on: Texture2D
var _led_r_off: Texture2D
var _led_a_on: Texture2D

var _title_lbl: Label
var _assist_lbl: Label
var _timer_lbl: Label
var _timer_bar: ProgressBar
var _status_lbl: Label
var _body: Control

var _wire_colors: Array[String] = []
var _wire_cut: Array[bool] = []
var _wire_serial: String = ""
var _wire_led_red: bool = false
var _wire_correct_idx: int = 0
var _wire_strikes: int = 0
var _wire_canvas: Control

var _dist_angles: Array[float] = [0.0, 1.8, 3.6]
var _dist_speeds: Array[float] = [2.6, 3.3, 4.0]
var _dist_locked: Array[bool] = [false, false, false]
var _dist_current: int = 0
var _dist_zone_half: float = 0.42
var _dist_canvas: Control
var _dist_lock_btn: Button

var _seq_pattern: Array[int] = []
var _seq_target_len: int = 4
var _seq_round_len: int = 2
var _seq_input_idx: int = 0
var _seq_showing: bool = false
var _seq_buttons: Array[Button] = []
var _seq_lcd_lbl: Label
var _seq_canvas: Control

var _valve_vals: Array[float] = [18.0, 84.0, 22.0]
var _valve_drifts: Array[float] = [-8.0, 9.0, -7.5]
var _valve_safe_min: float = 40.0
var _valve_safe_max: float = 65.0
var _valve_hold_time: float = 0.0
var _valve_hold_goal: float = 2.6
var _valve_canvas: Control

# Mini-game 5: Bio-Scanner de Descontaminação (12 setores corporais + proximidade Geiger!)
var _decon_hotspots: Array[bool] = []
var _decon_cleared: Array[bool] = []
var _decon_scanned: Array[bool] = []
var _decon_buttons: Array[Button] = []
var _decon_total_spots: int = 3
var _decon_found: int = 0
var _decon_mistakes: int = 0
var _decon_max_mistakes: int = 3
var _decon_canvas: Control

# Mini-game 6: Sintonizador de Rádio / Osciloscópio de Onda Dupla (FREQ + AMP!)
var _sig_target_freq: float = 3.0
var _sig_target_amp: float = 0.7
var _sig_cur_freq: float = 1.5
var _sig_cur_amp: float = 0.35
var _sig_drift_dir: float = 1.0
var _sig_tol: float = 0.24
var _sig_sync_pct: float = 0.0
var _sig_canvas: Control
var _sig_lock_btn: Button
var _sig_info_lbl: Label


func _ready() -> void:
	_rng.randomize()
	_console_tex = SkeuoUI.tex("tex_brushed_console_metal.png")
	_junction_tex = SkeuoUI.tex("junction_box_bg.png")
	_clipboard_tex = SkeuoUI.tex("clipboard_manual.png")
	_vu_tex = SkeuoUI.tex("tex_vu_geiger_face.png")
	_knob_tex = SkeuoUI.tex("knob_rotary.png")
	_led_g_on = SkeuoUI.tex("led_green_on.png")
	_led_g_off = SkeuoUI.tex("led_green_off.png")
	_led_r_on = SkeuoUI.tex("led_red_on.png")
	_led_r_off = SkeuoUI.tex("led_red_off.png")
	_led_a_on = SkeuoUI.tex("led_amber_on.png")

	position = Vector2(18, 136)
	size = Vector2(684, 1172)
	visible = false
	add_theme_stylebox_override("panel", SkeuoUI.make_9slice("panel_riveted.png", 20.0, 10.0))
	_build_frame()


func _build_frame() -> void:
	add_child(SkeuoUI.make_hazard_strip(Vector2(14, 6), Vector2(656, 7), 0.85))

	var hdr_crt := SkeuoUI.make_panel(Vector2(18, 18), Vector2(496, 48), "crt_amber")
	add_child(hdr_crt)
	_title_lbl = Label.new()
	_title_lbl.position = Vector2(12, 8)
	_title_lbl.size = Vector2(472, 32)
	_title_lbl.add_theme_font_size_override("font_size", 20)
	_title_lbl.add_theme_color_override("font_color", Color(0.98, 0.78, 0.30))
	hdr_crt.add_child(_title_lbl)

	var timer_crt := SkeuoUI.make_panel(Vector2(522, 18), Vector2(144, 48), "crt_amber")
	add_child(timer_crt)
	_timer_lbl = Label.new()
	_timer_lbl.position = Vector2(8, 6)
	_timer_lbl.size = Vector2(128, 36)
	_timer_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_timer_lbl.add_theme_font_size_override("font_size", 26)
	_timer_lbl.add_theme_color_override("font_color", Color(1.0, 0.34, 0.24))
	timer_crt.add_child(_timer_lbl)

	_timer_bar = ProgressBar.new()
	_timer_bar.position = Vector2(18, 74)
	_timer_bar.size = Vector2(648, 14)
	_timer_bar.min_value = 0.0
	_timer_bar.max_value = 100.0
	_timer_bar.show_percentage = false
	SkeuoUI.style_progress_bar(_timer_bar, Color(0.94, 0.34, 0.18), Color(0.08, 0.05, 0.04))
	add_child(_timer_bar)

	_assist_lbl = Label.new()
	_assist_lbl.position = Vector2(18, 92)
	_assist_lbl.size = Vector2(648, 30)
	_assist_lbl.add_theme_font_size_override("font_size", 17)
	_assist_lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.02, 0.9))
	_assist_lbl.add_theme_constant_override("outline_size", 2)
	add_child(_assist_lbl)

	_body = Control.new()
	_body.position = Vector2(20, 128)
	_body.size = Vector2(644, 968)
	add_child(_body)

	var st_crt := SkeuoUI.make_panel(Vector2(18, 1106), Vector2(648, 52), "crt_green")
	add_child(st_crt)
	_status_lbl = Label.new()
	_status_lbl.position = Vector2(12, 6)
	_status_lbl.size = Vector2(624, 40)
	_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_status_lbl.add_theme_font_size_override("font_size", 18)
	_status_lbl.add_theme_color_override("font_color", Color(0.60, 0.98, 0.68))
	st_crt.add_child(_status_lbl)


func start_minigame(kind: String, has_specialist: bool, specialist_name: String, cycle_num: int = 1) -> void:
	_kind = kind
	_has_specialist = has_specialist
	_specialist_name = specialist_name
	_cycle_num = clampi(cycle_num, 1, 12)
	_active = true
	_beep_accum = 0.0
	visible = true

	for c in _body.get_children():
		c.queue_free()

	var tier_txt: String = "NÍVEL III (EXTREMO)" if _cycle_num >= 9 else ("NÍVEL II (TENSO)" if _cycle_num >= 5 else "NÍVEL I")
	if _has_specialist:
		_assist_lbl.text = "★ %s — %s ajuda no módulo (%s)" % [tier_txt, _specialist_name, "Fácil/Médio" if _cycle_num < 9 else "Difícil"]
		_assist_lbl.add_theme_color_override("font_color", Color(0.46, 0.98, 0.66))
	else:
		_assist_lbl.text = "⚠ %s — SEM ESPECIALISTA! Tempo crítico e precisão máxima!" % tier_txt
		_assist_lbl.add_theme_color_override("font_color", Color(1.0, 0.40, 0.24))

	match _kind:
		"wires":
			_setup_wires()
		"distributor":
			_setup_distributor()
		"reactor_seq":
			_setup_reactor_seq()
		"valves":
			_setup_valves()
		"decon_scan":
			_setup_decon_scan()
		"signal_tune":
			_setup_signal_tune()
		_:
			_finish(true, "Painel estabilizado.")


func _process(delta: float) -> void:
	_time += delta
	if not _active:
		return

	_time_left = maxf(_time_left - delta, 0.0)
	_timer_lbl.text = "%.1fs" % _time_left
	_timer_bar.value = (_time_left / maxf(_max_time, 1.0)) * 100.0

	if _time_left <= 6.0 and _time_left > 0.0:
		_beep_accum += delta
		if _beep_accum >= 0.45:
			_beep_accum = 0.0
			AudioManager.play_data_beep(1.35)

	if _time_left <= 0.0:
		AudioManager.play_distant_explosion()
		_finish(false, "TEMPO ESGOTADO! O módulo entrou em falha crítica!")
		return

	match _kind:
		"wires":
			if _wire_canvas != null:
				_wire_canvas.queue_redraw()
		"distributor":
			_update_distributor(delta)
		"reactor_seq":
			if _seq_canvas != null:
				_seq_canvas.queue_redraw()
		"valves":
			_update_valves(delta)
		"decon_scan":
			if _decon_canvas != null:
				_decon_canvas.queue_redraw()
		"signal_tune":
			_update_signal_tune(delta)


func _unhandled_input(event: InputEvent) -> void:
	if not _active:
		return
	if _kind == "distributor" and event is InputEventKey and event.pressed and event.keycode == KEY_SPACE:
		_on_distributor_lock_pressed()
		get_viewport().set_input_as_handled()


func _finish(success: bool, summary: String) -> void:
	if not _active:
		return
	_active = false
	visible = false
	AudioManager.vibrate(45 if success else 200)
	minigame_finished.emit(success, summary)


# ==============================================================================
# MINI-GAME 1: CAIXA DE JUNÇÃO ELÉTRICA & PRANCHETA MANUAL (644x968)
# ==============================================================================
func _setup_wires() -> void:
	_title_lbl.text = "⚡ CAIXA DE JUNÇÃO — FIOS"
	var scale_t: float = clampf(float(_cycle_num - 1) / 11.0, 0.0, 1.0)
	_max_time = lerpf(24.0, 15.0, scale_t) if _has_specialist else lerpf(13.0, 9.5, scale_t)
	_time_left = _max_time
	_wire_strikes = 0

	var wire_count: int = 4 if (_has_specialist and _cycle_num <= 6) else 5
	var palette: Array[String] = ["VERMELHO", "AZUL", "AMARELO", "BRANCO"]
	_wire_colors.clear()
	_wire_cut.clear()
	for i in range(wire_count):
		_wire_colors.append(palette[_rng.randi_range(0, palette.size() - 1)])
		_wire_cut.append(false)

	var last_digit: int = _rng.randi_range(1, 9)
	_wire_serial = "ARC-%d%d" % [_rng.randi_range(1, 9), last_digit]
	_wire_led_red = _rng.randf() < 0.5

	var red_count: int = 0
	var last_red: int = -1
	var blue_count: int = 0
	var first_blue: int = -1
	var first_yellow: int = -1
	for i in range(wire_count):
		if _wire_colors[i] == "VERMELHO":
			red_count += 1
			last_red = i
		elif _wire_colors[i] == "AZUL":
			blue_count += 1
			if first_blue == -1:
				first_blue = i
		elif _wire_colors[i] == "AMARELO" and first_yellow == -1:
			first_yellow = i

	var rule_used: int = 4
	if red_count >= 2 and (last_digit % 2 == 1):
		_wire_correct_idx = last_red
		rule_used = 1
	elif _wire_led_red and first_yellow != -1:
		_wire_correct_idx = first_yellow
		rule_used = 2
	elif blue_count == 1:
		_wire_correct_idx = first_blue
		rule_used = 3
	else:
		_wire_correct_idx = 2
		rule_used = 4

	_wire_canvas = Control.new()
	_wire_canvas.position = Vector2(0, 0)
	_wire_canvas.size = Vector2(644, 448)
	_wire_canvas.draw.connect(_draw_wires_box)
	_body.add_child(_wire_canvas)

	var serial_lbl := Label.new()
	serial_lbl.position = Vector2(32, 24)
	serial_lbl.size = Vector2(280, 30)
	serial_lbl.add_theme_font_size_override("font_size", 20)
	serial_lbl.add_theme_color_override("font_color", Color(0.95, 0.90, 0.72))
	serial_lbl.text = "SERIAL: %s" % _wire_serial
	_body.add_child(serial_lbl)

	var step_y: float = 68.0 if wire_count == 5 else 82.0
	for i in range(wire_count):
		var c_name: String = _wire_colors[i]
		var wy: float = 96.0 + float(i) * step_y
		var btn := SkeuoUI.make_button("✂ #%d %s" % [i + 1, c_name], Vector2(422, wy - 20.0), Vector2(202, 54), "steel", Color(0.96, 0.94, 0.86), 17)
		btn.pressed.connect(_on_wire_cut.bind(i, btn))
		_body.add_child(btn)

	var clip_bg := TextureRect.new()
	clip_bg.position = Vector2(0, 460)
	clip_bg.size = Vector2(644, 504)
	clip_bg.texture = _clipboard_tex
	clip_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	clip_bg.stretch_mode = TextureRect.STRETCH_SCALE
	_body.add_child(clip_bg)

	var m_txt := RichTextLabel.new()
	m_txt.position = Vector2(36, 500)
	m_txt.size = Vector2(572, 444)
	m_txt.bbcode_enabled = true
	m_txt.add_theme_font_size_override("normal_font_size", 19)
	m_txt.add_theme_color_override("default_color", Color(0.14, 0.12, 0.10))

	var hint_txt: String = ""
	if _has_specialist:
		hint_txt = "\n\n[color=#136f33][b]★ ANOTAÇÃO DE %s: Use a REGRA %d -> Fio #%d![/b][/color]" % [_specialist_name.to_upper(), rule_used, _wire_correct_idx + 1]

	m_txt.text = (
		"[color=#8b1e14][b]MANUAL TÉCNICO — REATOR (%d FIOS)[/b][/color]\nSiga a 1ª regra verdadeira:\n\n" % wire_count +
		"[b]1.[/b] Se há 2+ fios VERMELHOS e serial termina em ÍMPAR -> corte o ÚLTIMO VERMELHO.\n\n" +
		"[b]2.[/b] Senão, se o LED da caixa está VERMELHO e há fio AMARELO -> corte o 1º AMARELO.\n\n" +
		"[b]3.[/b] Senão, se há exatamente 1 fio AZUL -> corte o FIO AZUL.\n\n" +
		"[b]4.[/b] Caso contrário -> corte o 3º FIO.%s" % hint_txt
	)
	_body.add_child(m_txt)
	_status_lbl.text = "Leia a prancheta abaixo e corte o cabo exato!"


func _draw_wires_box() -> void:
	var c: Control = _wire_canvas
	if _junction_tex != null:
		c.draw_texture_rect(_junction_tex, Rect2(0, 0, c.size.x, c.size.y), false)
	else:
		c.draw_rect(Rect2(0, 0, c.size.x, c.size.y), Color(0.12, 0.13, 0.14))

	c.draw_rect(Rect2(24, 18, 286, 40), Color(0.14, 0.14, 0.13))
	c.draw_rect(Rect2(24, 18, 286, 40), Color(0.45, 0.42, 0.36), false, 1.8)
	var led_t: Texture2D = _led_r_on if _wire_led_red else _led_g_on
	if led_t != null:
		c.draw_texture_rect(led_t, Rect2(574, 16, 46, 46), false)

	var color_map: Dictionary = {
		"VERMELHO": Color(0.86, 0.18, 0.16),
		"AZUL": Color(0.20, 0.50, 0.92),
		"AMARELO": Color(0.94, 0.78, 0.18),
		"BRANCO": Color(0.86, 0.86, 0.82)
	}
	var step_y: float = 68.0 if _wire_colors.size() == 5 else 82.0
	for i in range(_wire_colors.size()):
		var col: Color = color_map[_wire_colors[i]]
		var wy: float = 104.0 + float(i) * step_y
		var p_left := Vector2(36.0, wy)
		var p_right := Vector2(406.0, wy)
		var sag: float = 14.0 + float((i * 7) % 10)

		c.draw_rect(Rect2(24, wy - 11, 18, 22), Color(0.32, 0.30, 0.28))
		c.draw_circle(p_left, 5.5, Color(0.62, 0.60, 0.56))
		c.draw_rect(Rect2(396, wy - 11, 16, 22), Color(0.32, 0.30, 0.28))

		if not _wire_cut[i]:
			var prev := p_left
			for s in range(1, 17):
				var t: float = float(s) / 16.0
				var cur := Vector2(lerpf(p_left.x, p_right.x, t), wy + sin(t * PI) * sag)
				c.draw_line(prev + Vector2(0, 4), cur + Vector2(0, 4), Color(0.0, 0.0, 0.0, 0.55), 13.0)
				c.draw_line(prev, cur, col.darkened(0.30), 12.0)
				c.draw_line(prev, cur, col, 9.0)
				c.draw_line(prev + Vector2(0, -2), cur + Vector2(0, -2), col.lightened(0.38), 2.8)
				prev = cur
		else:
			var mid_l := Vector2(174.0, wy + sag * 0.9)
			var mid_r := Vector2(264.0, wy + sag * 0.7)
			c.draw_line(p_left, mid_l, col.darkened(0.35), 10.0)
			c.draw_line(mid_r, p_right, col.darkened(0.35), 10.0)
			c.draw_circle(mid_l, 4.0, Color(0.85, 0.56, 0.24))
			c.draw_circle(mid_r, 4.0, Color(0.85, 0.56, 0.24))
			if fmod(_time + float(i) * 0.4, 1.2) < 0.14:
				c.draw_circle(mid_l, 8.0, Color(1.0, 0.92, 0.50, 0.85))


func _on_wire_cut(idx: int, btn: Button) -> void:
	if not _active or _wire_cut[idx]:
		return
	_wire_cut[idx] = true
	btn.disabled = true
	btn.text = "✕ CORTADO"

	if idx == _wire_correct_idx:
		AudioManager.play_stamp_approve()
		_finish(true, "Fio correto cortado! O núcleo do reator estabilizou com segurança.")
	else:
		_wire_strikes += 1
		AudioManager.play_distant_explosion()
		var max_strikes: int = 2 if _has_specialist else 1
		if _wire_strikes >= max_strikes:
			_finish(false, "CURTO-CIRCUITO FATAL! Fio errado cortado no núcleo do reator!")
		else:
			_time_left = maxf(_time_left - 5.0, 1.0)
			_status_lbl.text = "⚠ FIO ERRADO! (-5s) — Mais um erro e explode!"
			_status_lbl.add_theme_color_override("font_color", Color(1.0, 0.34, 0.24))


# ==============================================================================
# MINI-GAME 2: OSCILOSCÓPIO CALIBRADOR DE ENERGIA (644x968)
# ==============================================================================
func _setup_distributor() -> void:
	_title_lbl.text = "⚙ CALIBRADOR DE ROTORES"
	var scale_t: float = clampf(float(_cycle_num - 1) / 11.0, 0.0, 1.0)
	_max_time = lerpf(24.0, 15.5, scale_t) if _has_specialist else lerpf(13.5, 10.0, scale_t)
	_time_left = _max_time
	_dist_locked = [false, false, false]
	_dist_current = 0
	_dist_zone_half = lerpf(0.56, 0.34, scale_t) if _has_specialist else lerpf(0.28, 0.20, scale_t)
	var speed_mult: float = lerpf(0.72, 1.15, scale_t) if _has_specialist else lerpf(1.25, 1.62, scale_t)
	_dist_speeds = [2.4 * speed_mult, 3.1 * speed_mult, 3.8 * speed_mult]
	_dist_angles = [_rng.randf_range(1.2, 5.0), _rng.randf_range(1.2, 5.0), _rng.randf_range(1.2, 5.0)]

	_dist_canvas = Control.new()
	_dist_canvas.position = Vector2(0, 0)
	_dist_canvas.size = Vector2(644, 780)
	_dist_canvas.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_dist_canvas.draw.connect(_draw_distributor)
	_body.add_child(_dist_canvas)

	_dist_lock_btn = SkeuoUI.make_button("⚡ TRAVAR MÓDULO 1", Vector2(22, 804), Vector2(600, 140), "green", Color(0.84, 1.0, 0.88), 28)
	_dist_lock_btn.pressed.connect(_on_distributor_lock_pressed)
	_body.add_child(_dist_lock_btn)

	_status_lbl.text = "Toque em TRAVAR quando o ponteiro entrar na ZONA VERDE!"


func _update_distributor(delta: float) -> void:
	for i in range(3):
		if not _dist_locked[i]:
			_dist_angles[i] = wrapf(_dist_angles[i] + _dist_speeds[i] * delta, -PI, PI)
	if _dist_canvas != null:
		_dist_canvas.queue_redraw()


func _draw_distributor() -> void:
	var c: Control = _dist_canvas
	if _console_tex != null:
		c.draw_texture_rect_region(_console_tex, Rect2(0, 0, c.size.x, c.size.y), Rect2(0, 0, c.size.x, c.size.y), Color(0.68, 0.70, 0.64))
	else:
		c.draw_rect(Rect2(0, 0, c.size.x, c.size.y), Color(0.24, 0.25, 0.22))
	c.draw_rect(Rect2(0, 0, c.size.x, c.size.y), Color(0.06, 0.06, 0.06), false, 3.0)
	c.draw_rect(Rect2(12, 12, c.size.x - 24, c.size.y - 24), Color(0.10, 0.11, 0.10, 0.65), false, 2.0)

	for i in range(3):
		var center := Vector2(116.0 + float(i) * 206.0, 380.0)
		var is_cur: bool = (i == _dist_current)
		var locked: bool = _dist_locked[i]
		var r: float = 82.0

		c.draw_circle(center + Vector2(4, 6), r + 13.0, Color(0.0, 0.0, 0.0, 0.45))
		c.draw_circle(center, r + 12.0, Color(0.14, 0.15, 0.15))
		c.draw_arc(center, r + 12.0, 0.0, TAU, 48, Color(0.36, 0.36, 0.34), 2.5)
		c.draw_circle(center, r, Color(0.03, 0.09, 0.055))
		c.draw_line(center + Vector2(-r + 8, 0), center + Vector2(r - 8, 0), Color(0.18, 0.42, 0.24, 0.35), 1.0)
		c.draw_line(center + Vector2(0, -r + 8), center + Vector2(0, r - 8), Color(0.18, 0.42, 0.24, 0.35), 1.0)

		for tk in range(16):
			var ta: float = float(tk) * TAU / 16.0
			c.draw_line(center + Vector2(cos(ta), sin(ta)) * (r - 6.0), center + Vector2(cos(ta), sin(ta)) * r, Color(0.55, 0.80, 0.58, 0.5), 1.5)

		var ring_col: Color = Color(0.34, 0.98, 0.52) if locked else (Color(0.98, 0.74, 0.24) if is_cur else Color(0.24, 0.32, 0.28))
		c.draw_arc(center, r, 0.0, TAU, 48, ring_col, 4.0 if is_cur else 2.2)
		c.draw_arc(center, r - 11.0, -_dist_zone_half, _dist_zone_half, 24, Color(0.32, 0.98, 0.48), 13.0)

		var ang: float = 0.0 if locked else _dist_angles[i]
		var tip: Vector2 = center + Vector2(cos(ang), sin(ang)) * (r - 8.0)
		var ptr_col: Color = Color(0.45, 1.0, 0.60) if absf(ang) <= _dist_zone_half else Color(1.0, 0.36, 0.24)
		c.draw_line(center + Vector2(2, 2), tip + Vector2(2, 2), Color(0.0, 0.0, 0.0, 0.55), 5.5)
		c.draw_line(center, tip, ptr_col, 5.2)
		c.draw_circle(center, 12.0, Color(0.18, 0.19, 0.18))
		c.draw_circle(center, 6.5, ring_col)

		var led_t: Texture2D = _led_g_on if locked else (_led_a_on if is_cur else _led_g_off)
		if led_t != null:
			c.draw_texture_rect(led_t, Rect2(center.x - 26.0, 174.0, 52.0, 52.0), false)

		if _knob_tex != null:
			c.draw_texture_rect(_knob_tex, Rect2(center.x - 38.0, 540.0, 76.0, 76.0), false)


func _on_distributor_lock_pressed() -> void:
	if not _active or _kind != "distributor":
		return
	var ang: float = _dist_angles[_dist_current]
	if absf(ang) <= _dist_zone_half:
		_dist_locked[_dist_current] = true
		AudioManager.play_stamp_approve()
		_dist_current += 1
		if _dist_current >= 3:
			_finish(true, "Todos os 3 módulos calibrados! Energia restaurada na Arca.")
		else:
			_dist_lock_btn.text = "⚡ TRAVAR MÓDULO %d" % (_dist_current + 1)
			_status_lbl.text = "Módulo travado! Sincronize o Módulo %d!" % (_dist_current + 1)
			_status_lbl.add_theme_color_override("font_color", Color(0.55, 0.98, 0.65))
	else:
		AudioManager.play_stamp_reject()
		_dist_locked = [false, false, false]
		_dist_current = 0
		_dist_lock_btn.text = "⚡ TRAVAR MÓDULO 1"
		_status_lbl.text = "✕ FORA DE SINCRONIA! Rotores reiniciados!"
		_status_lbl.add_theme_color_override("font_color", Color(1.0, 0.36, 0.28))


# ==============================================================================
# MINI-GAME 3: TECLADO INDUSTRIAL 3x3 GIGANTE PARA TOQUE (644x968)
# ==============================================================================
func _setup_reactor_seq() -> void:
	_title_lbl.text = "💻 FIREWALL DE ACESSO 3×3"
	var scale_t: float = clampf(float(_cycle_num - 1) / 11.0, 0.0, 1.0)
	_max_time = lerpf(28.0, 19.0, scale_t) if _has_specialist else lerpf(20.0, 14.5, scale_t)
	_time_left = _max_time
	_seq_target_len = (3 if _cycle_num <= 5 else 4) if _has_specialist else (5 if _cycle_num <= 7 else 6)
	_seq_round_len = 2
	_seq_input_idx = 0
	_seq_pattern.clear()
	for i in range(_seq_target_len):
		_seq_pattern.append(_rng.randi_range(0, 8))

	_seq_canvas = Control.new()
	_seq_canvas.position = Vector2(0, 0)
	_seq_canvas.size = Vector2(644, 968)
	_seq_canvas.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_seq_canvas.draw.connect(_draw_keypad_housing)
	_body.add_child(_seq_canvas)

	var lcd := SkeuoUI.make_panel(Vector2(66, 36), Vector2(412, 68), "crt_green")
	_body.add_child(lcd)
	_seq_lcd_lbl = Label.new()
	_seq_lcd_lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	_seq_lcd_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_seq_lcd_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_seq_lcd_lbl.add_theme_font_size_override("font_size", 23)
	_seq_lcd_lbl.add_theme_color_override("font_color", Color(0.56, 1.0, 0.66))
	_seq_lcd_lbl.text = "// AGUARDANDO CÓDIGO \\\\"
	lcd.add_child(_seq_lcd_lbl)

	_seq_buttons.clear()
	var grid_origin := Vector2(72, 146)
	var cell: float = 158.0
	var gap: float = 14.0
	for i in range(9):
		var col: int = i % 3
		var row: int = i / 3
		var pos := grid_origin + Vector2(col * (cell + gap), row * (cell + gap))
		var variant: String = "keycap_amber" if i == 7 else "keycap"
		var btn := SkeuoUI.make_button("%d" % (i + 1), pos, Vector2(cell, cell), variant, Color(0.10, 0.10, 0.09), 42)
		btn.add_theme_color_override("font_outline_color", Color(0.85, 0.84, 0.78, 0.35))
		btn.add_theme_constant_override("outline_size", 1)
		btn.pressed.connect(_on_seq_tile_pressed.bind(i))
		_body.add_child(btn)
		_seq_buttons.append(btn)

	_play_seq_demonstration()


func _draw_keypad_housing() -> void:
	var c: Control = _seq_canvas
	var box := Rect2(36, 12, 572, 944)
	if _console_tex != null:
		c.draw_texture_rect_region(_console_tex, box, Rect2(0, 0, box.size.x, box.size.y), Color(0.64, 0.66, 0.62))
	else:
		c.draw_rect(box, Color(0.24, 0.26, 0.24))
	c.draw_rect(box, Color(0.05, 0.05, 0.05), false, 3.0)

	c.draw_rect(Rect2(490, 36, 92, 68), Color(0.16, 0.17, 0.16))
	c.draw_rect(Rect2(490, 36, 92, 68), Color(0.05, 0.05, 0.05), false, 2.5)
	c.draw_rect(Rect2(496, 42, 80, 56), Color(0.06, 0.06, 0.07))
	var blink: bool = sin(_time * 7.0) > 0.0
	var top_led: Texture2D = _led_r_on if (_seq_showing or blink) else _led_r_off
	var bot_led: Texture2D = _led_g_on if not _seq_showing else _led_r_on
	if top_led != null:
		c.draw_texture_rect(top_led, Rect2(500, 54, 32, 32), false)
	if bot_led != null:
		c.draw_texture_rect(bot_led, Rect2(538, 54, 32, 32), false)

	c.draw_rect(Rect2(60, 134, 524, 524), Color(0.08, 0.085, 0.08))
	c.draw_rect(Rect2(60, 134, 524, 524), Color(0.22, 0.24, 0.22), false, 2.5)

	c.draw_rect(Rect2(80, 712, 484, 44), Color(0.04, 0.04, 0.05))
	c.draw_line(Vector2(90, 734), Vector2(554, 724), Color(0.20, 0.45, 0.85), 4.5)
	c.draw_line(Vector2(90, 722), Vector2(554, 740), Color(0.24, 0.72, 0.34), 4.0)
	c.draw_line(Vector2(90, 742), Vector2(554, 732), Color(0.14, 0.14, 0.14), 5.0)
	c.draw_rect(Rect2(80, 712, 484, 44), Color(0.32, 0.34, 0.32), false, 2.5)

	if _knob_tex != null:
		c.draw_texture_rect(_knob_tex, Rect2(114, 804, 84, 84), false)
		c.draw_texture_rect(_knob_tex, Rect2(446, 804, 84, 84), false)


func _play_seq_demonstration() -> void:
	_seq_showing = true
	_seq_input_idx = 0
	_set_seq_buttons_disabled(true)
	if _seq_lcd_lbl != null:
		_seq_lcd_lbl.text = "// PADRÃO %d/%d \\\\" % [_seq_round_len, _seq_target_len]
	_status_lbl.text = "OBSERVE A SEQUÊNCIA (%d/%d)..." % [_seq_round_len, _seq_target_len]
	_status_lbl.add_theme_color_override("font_color", Color(0.98, 0.86, 0.42))

	await get_tree().create_timer(0.45, false).timeout
	for step in range(_seq_round_len):
		if not is_inside_tree() or not _active or _kind != "reactor_seq":
			return
		var idx: int = _seq_pattern[step]
		_highlight_seq_button(idx, "keycap_lit_cyan.png")
		AudioManager.play_data_beep(0.75 + float(idx) * 0.08)
		await get_tree().create_timer(0.52 if _has_specialist else 0.25, false).timeout
		if not is_inside_tree() or not _active or _kind != "reactor_seq":
			return
		_reset_seq_button(idx)
		await get_tree().create_timer(0.18, false).timeout

	if not is_inside_tree() or not _active or _kind != "reactor_seq":
		return
	_seq_showing = false
	_set_seq_buttons_disabled(false)
	if _seq_lcd_lbl != null:
		_seq_lcd_lbl.text = "// DIGITE O CÓDIGO \\\\"
	_status_lbl.text = "SUA VEZ! Toque nas %d teclas na ordem exata." % _seq_round_len
	_status_lbl.add_theme_color_override("font_color", Color(0.55, 0.98, 0.65))


func _on_seq_tile_pressed(idx: int) -> void:
	if not _active or _seq_showing or _kind != "reactor_seq":
		return
	if idx == _seq_pattern[_seq_input_idx]:
		_highlight_seq_button(idx, "keycap_lit_green.png")
		AudioManager.play_data_beep(0.85 + float(idx) * 0.08)
		_seq_input_idx += 1
		var captured_idx: int = idx
		get_tree().create_timer(0.16).timeout.connect(func() -> void:
			if _active and _kind == "reactor_seq":
				_reset_seq_button(captured_idx)
		)
		if _seq_input_idx >= _seq_round_len:
			if _seq_round_len >= _seq_target_len:
				AudioManager.play_stamp_approve()
				_finish(true, "Firewall destravado! Logs auditados e sistema central restaurado.")
			else:
				_seq_round_len += 1
				_play_seq_demonstration()
	else:
		_highlight_seq_button(idx, "keycap_lit_red.png")
		AudioManager.play_stamp_reject()
		if _seq_lcd_lbl != null:
			_seq_lcd_lbl.text = "// ERRO DE ACESSO \\\\"
		_status_lbl.text = "✕ SEQUÊNCIA INCORRETA! Repetindo..."
		_status_lbl.add_theme_color_override("font_color", Color(1.0, 0.34, 0.26))
		_set_seq_buttons_disabled(true)
		await get_tree().create_timer(0.45).timeout
		if _active and _kind == "reactor_seq":
			_reset_seq_button(idx)
			_play_seq_demonstration()


func _highlight_seq_button(idx: int, keycap_file: String) -> void:
	if idx < 0 or idx >= _seq_buttons.size():
		return
	var sb := SkeuoUI.make_9slice(keycap_file, 14.0, 6.0)
	_seq_buttons[idx].add_theme_stylebox_override("normal", sb)
	_seq_buttons[idx].add_theme_stylebox_override("disabled", sb)


func _reset_seq_button(idx: int) -> void:
	if idx < 0 or idx >= _seq_buttons.size():
		return
	var base_f: String = "keycap_amber.png" if idx == 7 else "keycap_normal.png"
	var sb := SkeuoUI.make_9slice(base_f, 14.0, 6.0)
	_seq_buttons[idx].add_theme_stylebox_override("normal", sb)
	_seq_buttons[idx].add_theme_stylebox_override("disabled", sb)


func _set_seq_buttons_disabled(dis: bool) -> void:
	for b: Button in _seq_buttons:
		b.disabled = dis


# ==============================================================================
# MINI-GAME 4: RACK DE VÁLVULAS, FADERS ALTOS E MEDIDOR VU ÂMBAR (644x968)
# ==============================================================================
func _setup_valves() -> void:
	_title_lbl.text = "☢ PRESSÃO & FILTROS BIO"
	var scale_t: float = clampf(float(_cycle_num - 1) / 11.0, 0.0, 1.0)
	_max_time = lerpf(26.0, 17.5, scale_t) if _has_specialist else lerpf(16.5, 12.5, scale_t)
	_time_left = _max_time
	_valve_safe_min = lerpf(32.0, 40.0, scale_t) if _has_specialist else lerpf(42.0, 45.0, scale_t)
	_valve_safe_max = lerpf(72.0, 64.0, scale_t) if _has_specialist else lerpf(62.0, 58.0, scale_t)
	_valve_hold_goal = lerpf(1.8, 2.5, scale_t) if _has_specialist else lerpf(2.8, 3.5, scale_t)
	_valve_hold_time = 0.0
	_valve_vals = [18.0, 86.0, 20.0]
	var mult: float = lerpf(0.60, 1.08, scale_t) if _has_specialist else lerpf(1.25, 1.65, scale_t)
	_valve_drifts = [-9.5 * mult, 10.5 * mult, -8.5 * mult]

	_valve_canvas = Control.new()
	_valve_canvas.position = Vector2(0, 0)
	_valve_canvas.size = Vector2(644, 780)
	_valve_canvas.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_valve_canvas.draw.connect(_draw_valves)
	_body.add_child(_valve_canvas)

	var names: Array[String] = ["PRESSÃO", "FILTRO BIO", "VENTILAÇÃO"]
	for i in range(3):
		var bx: float = 26.0 + float(i) * 204.0
		var lbl := Label.new()
		lbl.position = Vector2(bx, 790)
		lbl.size = Vector2(184, 30)
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.add_theme_font_size_override("font_size", 19)
		lbl.add_theme_color_override("font_color", Color(0.92, 0.90, 0.80))
		lbl.text = names[i]
		_body.add_child(lbl)

		var btn_minus := SkeuoUI.make_button("-", Vector2(bx, 828), Vector2(86, 122), "keycap_amber", Color(0.10, 0.08, 0.06), 40)
		btn_minus.pressed.connect(func() -> void:
			_valve_vals[i] = clampf(_valve_vals[i] - 13.0, 0.0, 100.0)
			AudioManager.play_click()
		)
		_body.add_child(btn_minus)

		var btn_plus := SkeuoUI.make_button("+", Vector2(bx + 98, 828), Vector2(86, 122), "keycap", Color(0.08, 0.14, 0.08), 40)
		btn_plus.pressed.connect(func() -> void:
			_valve_vals[i] = clampf(_valve_vals[i] + 13.0, 0.0, 100.0)
			AudioManager.play_click()
		)
		_body.add_child(btn_plus)

	_status_lbl.text = "Equilibre os 3 faders na FAIXA VERDE até o VU estabilizar!"


func _update_valves(delta: float) -> void:
	var all_safe: bool = true
	for i in range(3):
		_valve_vals[i] = clampf(_valve_vals[i] + _valve_drifts[i] * delta, 0.0, 100.0)
		if _valve_vals[i] <= 2.0 or _valve_vals[i] >= 98.0:
			_valve_drifts[i] = -_valve_drifts[i]
		if _valve_vals[i] < _valve_safe_min or _valve_vals[i] > _valve_safe_max:
			all_safe = false

	if all_safe:
		_valve_hold_time += delta
		_status_lbl.text = "ESTABILIZANDO... SEGURE! (%.0f%%)" % clampf((_valve_hold_time / _valve_hold_goal) * 100.0, 0.0, 100.0)
		_status_lbl.add_theme_color_override("font_color", Color(0.46, 0.98, 0.58))
		if _valve_hold_time >= _valve_hold_goal:
			AudioManager.play_stamp_approve()
			_finish(true, "Pressão e filtros estabilizados! Contaminação contida.")
	else:
		_valve_hold_time = maxf(_valve_hold_time - delta * 0.8, 0.0)
		_status_lbl.text = "Toque em [-] e [+] para manter TODOS na faixa verde!"
		_status_lbl.add_theme_color_override("font_color", Color(0.98, 0.84, 0.42))

	if _valve_canvas != null:
		_valve_canvas.queue_redraw()


func _draw_valves() -> void:
	var c: Control = _valve_canvas
	if _console_tex != null:
		c.draw_texture_rect_region(_console_tex, Rect2(0, 0, c.size.x, c.size.y), Rect2(0, 0, c.size.x, c.size.y), Color(0.70, 0.72, 0.65))
	else:
		c.draw_rect(Rect2(0, 0, c.size.x, c.size.y), Color(0.24, 0.25, 0.22))
	c.draw_rect(Rect2(0, 0, c.size.x, c.size.y), Color(0.06, 0.06, 0.06), false, 3.0)

	var hold_ratio: float = clampf(_valve_hold_time / _valve_hold_goal, 0.0, 1.0)
	var vr := Rect2(240, 20, 164, 164)
	c.draw_rect(Rect2(vr.position + Vector2(3, 4), vr.size), Color(0.0, 0.0, 0.0, 0.45))
	if _vu_tex != null:
		c.draw_texture_rect(_vu_tex, vr, false)
		var pivot := Vector2(vr.position.x + vr.size.x * 0.5, vr.position.y + vr.size.y * 0.78)
		var ang: float = lerpf(-PI * 0.5 - 0.66, -PI * 0.5 + 0.66, hold_ratio)
		var tip := pivot + Vector2(cos(ang), sin(ang)) * (vr.size.y * 0.50)
		c.draw_line(pivot, tip, Color(0.10, 0.08, 0.06), 3.4)
		c.draw_circle(pivot, 5.5, Color(0.18, 0.16, 0.14))

	if _knob_tex != null:
		c.draw_texture_rect(_knob_tex, Rect2(92, 56, 84, 84), false)
		c.draw_texture_rect(_knob_tex, Rect2(468, 56, 84, 84), false)

	for i in range(3):
		var gx: float = 80.0 + float(i) * 204.0
		var gy: float = 248.0
		var gw: float = 80.0
		var gh: float = 502.0

		for tk in range(11):
			var ty: float = gy + float(tk) * (gh / 10.0)
			var tw: float = 16.0 if tk % 2 == 0 else 9.0
			c.draw_line(Vector2(gx - tw - 5.0, ty), Vector2(gx - 5.0, ty), Color(0.12, 0.12, 0.11), 2.2)

		c.draw_rect(Rect2(gx - 4, gy - 4, gw + 8, gh + 8), Color(0.08, 0.08, 0.08))
		c.draw_rect(Rect2(gx, gy, gw, gh), Color(0.04, 0.06, 0.05))

		var safe_top: float = gy + gh * (1.0 - _valve_safe_max / 100.0)
		var safe_bot: float = gy + gh * (1.0 - _valve_safe_min / 100.0)
		c.draw_rect(Rect2(gx, safe_top, gw, safe_bot - safe_top), Color(0.18, 0.62, 0.30, 0.52))
		c.draw_line(Vector2(gx, safe_top), Vector2(gx + gw, safe_top), Color(0.42, 0.98, 0.52), 2.8)
		c.draw_line(Vector2(gx, safe_bot), Vector2(gx + gw, safe_bot), Color(0.42, 0.98, 0.52), 2.8)

		var val: float = _valve_vals[i]
		var in_safe: bool = val >= _valve_safe_min and val <= _valve_safe_max
		var fill_h: float = gh * (val / 100.0)
		var fill_col: Color = Color(0.32, 0.96, 0.52) if in_safe else Color(0.96, 0.36, 0.22)
		c.draw_rect(Rect2(gx + 10, gy + gh - fill_h, gw - 20, fill_h), Color(fill_col.r, fill_col.g, fill_col.b, 0.78))
		c.draw_rect(Rect2(gx + 5, gy + 5, 7, gh - 10), Color(1.0, 1.0, 1.0, 0.10))

		var thumb_y: float = gy + gh - fill_h
		c.draw_rect(Rect2(gx - 5, thumb_y - 10, gw + 10, 20), Color(0.24, 0.25, 0.24))
		c.draw_line(Vector2(gx - 3, thumb_y), Vector2(gx + gw + 3, thumb_y), Color(0.95, 0.95, 0.90), 2.8)
		c.draw_rect(Rect2(gx - 5, thumb_y - 10, gw + 10, 20), Color(0.05, 0.05, 0.05), false, 1.8)

		var lt: Texture2D = _led_g_on if in_safe else _led_r_on
		if lt != null:
			c.draw_texture_rect(lt, Rect2(gx + gw * 0.5 - 17.0, 204.0, 34.0, 34.0), false)


# ==============================================================================
# MINI-GAME 5: BIO-SCANNER DE DESCONTAMINAÇÃO (644x968 — 12 SETORES)
# ==============================================================================
func _setup_decon_scan() -> void:
	_title_lbl.text = "☢ BIO-SCANNER — DESCONTAMINAÇÃO"
	var scale_t: float = clampf(float(_cycle_num - 1) / 11.0, 0.0, 1.0)
	_max_time = lerpf(24.0, 17.0, scale_t) if _has_specialist else lerpf(16.0, 12.0, scale_t)
	_time_left = _max_time
	_decon_total_spots = 3 if (_has_specialist and _cycle_num < 8) else (4 if _cycle_num < 9 else 5)
	_decon_max_mistakes = 4 if _has_specialist else 2
	_decon_found = 0
	_decon_mistakes = 0
	_decon_hotspots.clear()
	_decon_cleared.clear()
	_decon_scanned.clear()
	_decon_buttons.clear()

	for i in range(12):
		_decon_hotspots.append(false)
		_decon_cleared.append(false)
		_decon_scanned.append(false)

	var indices: Array[int] = [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11]
	for i in range(indices.size() - 1, 0, -1):
		var j: int = _rng.randi_range(0, i)
		var tmp: int = indices[i]
		indices[i] = indices[j]
		indices[j] = tmp
	for k in range(_decon_total_spots):
		_decon_hotspots[indices[k]] = true

	_decon_canvas = Control.new()
	_decon_canvas.size = _body.size
	_decon_canvas.draw.connect(_draw_decon_scan)
	_body.add_child(_decon_canvas)

	var sector_names: Array[String] = [
		"A1\nCRÂNIO-E", "A2\nROSTO", "A3\nCRÂNIO-D",
		"B1\nOMBRO-E", "B2\nTÓRAX", "B3\nOMBRO-D",
		"C1\nBRAÇO-E", "C2\nABDÔMEN", "C3\nBRAÇO-D",
		"D1\nPERNA-E", "D2\nPELVE", "D3\nPERNA-D"
	]

	for i in range(12):
		var col: int = i % 3
		var row: int = i / 3
		var bx: float = 34.0 + float(col) * 198.0
		var by: float = 176.0 + float(row) * 184.0
		var btn := SkeuoUI.make_button(sector_names[i], Vector2(bx, by), Vector2(180, 164), "steel", Color(0.86, 0.98, 0.90), 17)
		if _has_specialist and _decon_hotspots[i]:
			# Com Médico/Biólogo, o scanner pré-destaca o brilho radioativo dos focos!
			btn.text = sector_names[i] + "\n[☢ PULSO]"
			SkeuoUI.style_button(btn, "amber", Color(1.0, 0.96, 0.80), 16)
		var idx := i
		btn.pressed.connect(func() -> void:
			_on_decon_sector_pressed(idx)
		)
		_decon_buttons.append(btn)
		_body.add_child(btn)

	_status_lbl.text = "Neutralize os %d focos radioativos! (Erros: 0/%d)" % [_decon_total_spots, _decon_max_mistakes]
	_status_lbl.add_theme_color_override("font_color", Color(0.58, 0.98, 0.72))


func _count_adjacent_hotspots(idx: int) -> int:
	var col: int = idx % 3
	var row: int = idx / 3
	var n: int = 0
	for dr in [-1, 0, 1]:
		for dc in [-1, 0, 1]:
			if dr == 0 and dc == 0:
				continue
			var nr: int = row + dr
			var nc: int = col + dc
			if nr >= 0 and nr < 4 and nc >= 0 and nc < 3:
				var ni: int = nr * 3 + nc
				if _decon_hotspots[ni] and not _decon_cleared[ni]:
					n += 1
	return n


func _on_decon_sector_pressed(idx: int) -> void:
	if not _active or _kind != "decon_scan" or _decon_scanned[idx]:
		return
	_decon_scanned[idx] = true
	var btn: Button = _decon_buttons[idx]
	btn.disabled = true

	if _decon_hotspots[idx]:
		_decon_cleared[idx] = true
		_decon_found += 1
		btn.text = "✔ PURGADO\n0.1 mSv"
		SkeuoUI.style_button(btn, "green", Color(0.92, 1.0, 0.94), 17)
		AudioManager.play_stamp_approve()
		AudioManager.vibrate(25)
		if _decon_found >= _decon_total_spots:
			_finish(true, "Todos os %d focos radioativos purgados! Descontaminação 100%% concluída." % _decon_total_spots)
			return
		_status_lbl.text = "Foco purgado (%d/%d)! Continue varrendo..." % [_decon_found, _decon_total_spots]
		_status_lbl.add_theme_color_override("font_color", Color(0.52, 0.98, 0.66))
	else:
		var adj: int = _count_adjacent_hotspots(idx)
		var est_msv: float = 0.2 + float(adj) * 1.1
		btn.text = "LIMPO\n%.1f mSv (%d adj)" % [est_msv, adj]
		SkeuoUI.style_button(btn, "red" if adj == 0 else "amber", Color(1.0, 0.94, 0.88), 15)
		AudioManager.play_geiger(clampf(est_msv / 3.5, 0.15, 0.95))
		AudioManager.vibrate(55)
		if not _has_specialist or adj == 0:
			_decon_mistakes += 1
		if _decon_mistakes >= _decon_max_mistakes:
			AudioManager.play_distant_explosion()
			_finish(false, "SOBRECARGA DO SCANNER! Excesso de disparos em áreas limpas agravou a exposição!")
			return
		_status_lbl.text = "Área limpa (%.1f mSv, %d foco(s) ao redor). Erros: %d/%d" % [est_msv, adj, _decon_mistakes, _decon_max_mistakes]
		_status_lbl.add_theme_color_override("font_color", Color(0.98, 0.78, 0.36))


func _draw_decon_scan() -> void:
	var c: Control = _decon_canvas
	if _console_tex != null:
		c.draw_texture_rect_region(_console_tex, Rect2(0, 0, c.size.x, c.size.y), Rect2(0, 0, c.size.x, c.size.y), Color(0.55, 0.62, 0.56))
	else:
		c.draw_rect(Rect2(0, 0, c.size.x, c.size.y), Color(0.14, 0.18, 0.15))

	# Cabeçalho de telemetria CRT no topo do Bio-Scanner
	c.draw_rect(Rect2(24, 16, 596, 138), Color(0.03, 0.08, 0.06))
	c.draw_rect(Rect2(24, 16, 596, 138), Color(0.28, 0.82, 0.52), false, 2.5)
	var scan_x: float = 34.0 + (0.5 + 0.5 * sin(_time * 3.4)) * 576.0
	c.draw_line(Vector2(scan_x, 22), Vector2(scan_x, 148), Color(0.42, 0.98, 0.56, 0.65), 3.0)

	# Silhueta médica central estilizada atrás dos botões
	var cx: float = 322.0
	c.draw_circle(Vector2(cx, 256), 44.0, Color(0.20, 0.65, 0.42, 0.24))
	c.draw_rect(Rect2(cx - 78, 326, 156, 260), Color(0.20, 0.65, 0.42, 0.20))
	c.draw_rect(Rect2(cx - 64, 606, 52, 240), Color(0.20, 0.65, 0.42, 0.20))
	c.draw_rect(Rect2(cx + 12, 606, 52, 240), Color(0.20, 0.65, 0.42, 0.20))

	# Progresso em LEDs de focos encontrados
	for k in range(_decon_total_spots):
		var lx: float = 220.0 + float(k) * 52.0
		var lt: Texture2D = _led_g_on if k < _decon_found else _led_r_on
		if lt != null:
			c.draw_texture_rect(lt, Rect2(lx, 64, 38, 38), false)


# ==============================================================================
# MINI-GAME 6: SINTONIZADOR DE RÁDIO / OSCILOSCÓPIO DUPLO (644x968)
# ==============================================================================
func _setup_signal_tune() -> void:
	_title_lbl.text = "📡 SINTONIZADOR — DECIFRAR SINAL"
	var scale_t: float = clampf(float(_cycle_num - 1) / 11.0, 0.0, 1.0)
	_max_time = lerpf(24.0, 16.5, scale_t) if _has_specialist else lerpf(17.0, 12.5, scale_t)
	_time_left = _max_time
	_sig_tol = 0.24 if _has_specialist else 0.14
	_sig_target_freq = snappedf(_rng.randf_range(1.6, 5.2), 0.2)
	_sig_target_amp = snappedf(_rng.randf_range(0.35, 0.90), 0.05)
	_sig_cur_freq = snappedf(_rng.randf_range(1.2, 5.4), 0.2)
	_sig_cur_amp = snappedf(_rng.randf_range(0.25, 0.95), 0.05)
	if absf(_sig_cur_freq - _sig_target_freq) < 0.8:
		_sig_cur_freq = clampf(_sig_target_freq + (1.4 if _sig_target_freq < 3.5 else -1.4), 1.0, 5.6)
	_sig_drift_dir = 1.0 if _rng.randf() < 0.5 else -1.0
	_sig_sync_pct = 0.0

	_sig_canvas = Control.new()
	_sig_canvas.size = _body.size
	_sig_canvas.draw.connect(_draw_signal_tune)
	_body.add_child(_sig_canvas)

	_sig_info_lbl = Label.new()
	_sig_info_lbl.position = Vector2(28, 434)
	_sig_info_lbl.size = Vector2(588, 36)
	_sig_info_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sig_info_lbl.add_theme_font_size_override("font_size", 20)
	_sig_info_lbl.add_theme_color_override("font_color", Color(0.72, 0.98, 0.80))
	_body.add_child(_sig_info_lbl)

	# Controles de FREQUÊNCIA
	var f_lbl := Label.new()
	f_lbl.position = Vector2(28, 488)
	f_lbl.size = Vector2(588, 30)
	f_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	f_lbl.add_theme_font_size_override("font_size", 19)
	f_lbl.add_theme_color_override("font_color", Color(0.98, 0.82, 0.36))
	f_lbl.text = "FREQUÊNCIA DA PORTADORA (kHz)"
	_body.add_child(f_lbl)

	var btn_f_dec := SkeuoUI.make_button("- FREQ", Vector2(36, 524), Vector2(272, 86), "steel", Color(0.92, 0.98, 0.94), 22)
	btn_f_dec.pressed.connect(func() -> void:
		_sig_cur_freq = clampf(_sig_cur_freq - 0.25, 0.8, 6.0)
		AudioManager.play_data_beep(0.82)
	)
	_body.add_child(btn_f_dec)

	var btn_f_inc := SkeuoUI.make_button("+ FREQ", Vector2(336, 524), Vector2(272, 86), "steel", Color(0.92, 0.98, 0.94), 22)
	btn_f_inc.pressed.connect(func() -> void:
		_sig_cur_freq = clampf(_sig_cur_freq + 0.25, 0.8, 6.0)
		AudioManager.play_data_beep(1.12)
	)
	_body.add_child(btn_f_inc)

	# Controles de AMPLITUDE
	var a_lbl := Label.new()
	a_lbl.position = Vector2(28, 632)
	a_lbl.size = Vector2(588, 30)
	a_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	a_lbl.add_theme_font_size_override("font_size", 19)
	a_lbl.add_theme_color_override("font_color", Color(0.98, 0.82, 0.36))
	a_lbl.text = "AMPLITUDE / GANHO (dB)"
	_body.add_child(a_lbl)

	var btn_a_dec := SkeuoUI.make_button("- AMP", Vector2(36, 668), Vector2(272, 86), "steel", Color(0.92, 0.98, 0.94), 22)
	btn_a_dec.pressed.connect(func() -> void:
		_sig_cur_amp = clampf(_sig_cur_amp - 0.08, 0.15, 1.0)
		AudioManager.play_data_beep(0.90)
	)
	_body.add_child(btn_a_dec)

	var btn_a_inc := SkeuoUI.make_button("+ AMP", Vector2(336, 668), Vector2(272, 86), "steel", Color(0.92, 0.98, 0.94), 22)
	btn_a_inc.pressed.connect(func() -> void:
		_sig_cur_amp = clampf(_sig_cur_amp + 0.08, 0.15, 1.0)
		AudioManager.play_data_beep(1.06)
	)
	_body.add_child(btn_a_inc)

	_sig_lock_btn = SkeuoUI.make_button("📡  TRAVAR TRANSMISSÃO", Vector2(36, 796), Vector2(572, 114), "green", Color(0.94, 1.0, 0.96), 24)
	_sig_lock_btn.pressed.connect(_on_signal_lock_pressed)
	_body.add_child(_sig_lock_btn)

	_status_lbl.text = "Alinhe a onda VERDE sobre a AMARELA e toque em TRAVAR!"
	_status_lbl.add_theme_color_override("font_color", Color(0.58, 0.98, 0.70))


func _update_signal_tune(delta: float) -> void:
	# Sem especialista, a interferência faz a frequência oscilar levemente!
	if not _has_specialist:
		_sig_cur_freq += _sig_drift_dir * delta * 0.16
		if _sig_cur_freq >= 5.8 or _sig_cur_freq <= 1.0:
			_sig_drift_dir = -_sig_drift_dir

	var f_err: float = absf(_sig_cur_freq - _sig_target_freq) / 2.6
	var a_err: float = absf(_sig_cur_amp - _sig_target_amp) / 0.55
	_sig_sync_pct = clampf(100.0 * (1.0 - (f_err * 0.60 + a_err * 0.40)), 0.0, 100.0)
	var ready_thresh: float = 86.0 if _has_specialist else 92.0
	var is_ready: bool = _sig_sync_pct >= ready_thresh

	if _sig_info_lbl != null:
		_sig_info_lbl.text = "SINCRONIA: %d%% %s  |  FREQ %.1f  |  AMP %.2f" % [
			int(_sig_sync_pct), "[TRAVAR!]" if is_ready else "", _sig_cur_freq, _sig_cur_amp
		]
		_sig_info_lbl.add_theme_color_override("font_color", Color(0.42, 0.98, 0.58) if is_ready else Color(0.98, 0.80, 0.36))
	if _sig_canvas != null:
		_sig_canvas.queue_redraw()


func _on_signal_lock_pressed() -> void:
	if not _active or _kind != "signal_tune":
		return
	var ready_thresh: float = 86.0 if _has_specialist else 92.0
	if _sig_sync_pct >= ready_thresh:
		AudioManager.play_stamp_approve()
		_finish(true, "Sinal decifrado com %d%% de precisão! Transmissão recuperada." % int(_sig_sync_pct))
	else:
		AudioManager.play_alert()
		AudioManager.vibrate(70)
		_time_left = maxf(_time_left - 2.0, 0.1)
		_status_lbl.text = "SINAL DESALINHADO (%d%% < %d%%)! -2.0s — ajuste FREQ e AMP!" % [int(_sig_sync_pct), int(ready_thresh)]
		_status_lbl.add_theme_color_override("font_color", Color(1.0, 0.42, 0.28))


func _draw_signal_tune() -> void:
	var c: Control = _sig_canvas
	if _console_tex != null:
		c.draw_texture_rect_region(_console_tex, Rect2(0, 0, c.size.x, c.size.y), Rect2(0, 0, c.size.x, c.size.y), Color(0.60, 0.64, 0.58))
	else:
		c.draw_rect(Rect2(0, 0, c.size.x, c.size.y), Color(0.18, 0.20, 0.18))

	# Tela CRT do Osciloscópio (x=24..620, y=18..418)
	var sr := Rect2(24, 18, 596, 396)
	c.draw_rect(sr, Color(0.02, 0.07, 0.05))
	c.draw_rect(sr, Color(0.24, 0.72, 0.44), false, 3.0)

	# Grade do osciloscópio
	for gx in range(1, 10):
		var lx: float = sr.position.x + sr.size.x * float(gx) / 10.0
		c.draw_line(Vector2(lx, sr.position.y), Vector2(lx, sr.position.y + sr.size.y), Color(0.14, 0.36, 0.22, 0.45), 1.0)
	for gy in range(1, 6):
		var ly: float = sr.position.y + sr.size.y * float(gy) / 6.0
		c.draw_line(Vector2(sr.position.x, ly), Vector2(sr.position.x + sr.size.x, ly), Color(0.14, 0.36, 0.22, 0.45), 1.0)

	var mid_y: float = sr.position.y + sr.size.y * 0.5
	var max_a: float = sr.size.y * 0.38
	var pts_target := PackedVector2Array()
	var pts_cur := PackedVector2Array()
	for i in range(96):
		var t: float = float(i) / 95.0
		var px: float = sr.position.x + 12.0 + t * (sr.size.x - 24.0)
		var ty: float = mid_y + sin(t * TAU * _sig_target_freq + _time * 3.0) * max_a * _sig_target_amp
		var cy: float = mid_y + sin(t * TAU * _sig_cur_freq + _time * 3.0) * max_a * _sig_cur_amp
		pts_target.append(Vector2(px, ty))
		pts_cur.append(Vector2(px, cy))

	c.draw_polyline(pts_target, Color(0.98, 0.78, 0.26, 0.85), 4.0)
	var synced_col: Color = Color(0.32, 1.0, 0.56, 0.96) if _sig_sync_pct >= 86.0 else Color(0.42, 0.94, 0.88, 0.92)
	c.draw_polyline(pts_cur, synced_col, 3.6)

	var lt: Texture2D = _led_g_on if _sig_sync_pct >= 86.0 else _led_a_on
	if lt != null:
		c.draw_texture_rect(lt, Rect2(sr.position.x + sr.size.x - 46.0, sr.position.y + 12.0, 32.0, 32.0), false)
