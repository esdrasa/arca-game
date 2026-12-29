class_name ArkMinigamePanel
extends Panel

## Painel Skeuomórfico PS1/PS2 de 4 mini-games físicos de emergência da Fase 2:
## 1) "wires"       — Caixa de Junção Elétrica com cabos 3D curvados + Prancheta Manual KTANE
## 2) "distributor" — Placa Escovada com 3 Osciloscópios Rotativos CRT + LEDs físicos (Among Us)
## 3) "reactor_seq" — Teclado Industrial Desgastado 3x3 com teclas moldadas + LCD verde + LEDs
## 4) "valves"      — Rack Militar com 3 Colunas de Pressão + Medidor VU Âmbar + Teclas [-]/[+]

signal minigame_finished(success: bool, summary: String)

var _kind: String = ""
var _active: bool = false
var _time_left: float = 20.0
var _max_time: float = 20.0
var _has_specialist: bool = false
var _specialist_name: String = ""
var _rng := RandomNumberGenerator.new()
var _beep_accum: float = 0.0
var _time: float = 0.0

# Texturas skeuomórficas cacheadas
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

# Header UI
var _title_lbl: Label
var _assist_lbl: Label
var _timer_lbl: Label
var _timer_bar: ProgressBar
var _status_lbl: Label
var _body: Control

# --- Estado: WIRES (KTANE) ---
var _wire_colors: Array[String] = []
var _wire_cut: Array[bool] = []
var _wire_serial: String = ""
var _wire_led_red: bool = false
var _wire_correct_idx: int = 0
var _wire_strikes: int = 0
var _wire_canvas: Control

# --- Estado: DISTRIBUTOR (Among Us) ---
var _dist_angles: Array[float] = [0.0, 1.8, 3.6]
var _dist_speeds: Array[float] = [2.6, 3.3, 4.0]
var _dist_locked: Array[bool] = [false, false, false]
var _dist_current: int = 0
var _dist_zone_half: float = 0.42
var _dist_canvas: Control
var _dist_lock_btn: Button

# --- Estado: REACTOR_SEQ (Among Us Start Reactor) ---
var _seq_pattern: Array[int] = []
var _seq_target_len: int = 4
var _seq_round_len: int = 2
var _seq_input_idx: int = 0
var _seq_showing: bool = false
var _seq_buttons: Array[Button] = []
var _seq_lcd_lbl: Label
var _seq_canvas: Control

# --- Estado: VALVES (Pressão / Descontaminação) ---
var _valve_vals: Array[float] = [18.0, 84.0, 22.0]
var _valve_drifts: Array[float] = [-8.0, 9.0, -7.5]
var _valve_safe_min: float = 40.0
var _valve_safe_max: float = 65.0
var _valve_hold_time: float = 0.0
var _valve_hold_goal: float = 2.6
var _valve_canvas: Control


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

	position = Vector2(648, 62)
	size = Vector2(614, 574)
	visible = false
	add_theme_stylebox_override("panel", SkeuoUI.make_9slice("panel_riveted.png", 20.0, 10.0))
	_build_frame()


func _build_frame() -> void:
	add_child(SkeuoUI.make_hazard_strip(Vector2(14, 6), Vector2(586, 7), 0.85))

	var hdr_crt := SkeuoUI.make_panel(Vector2(18, 16), Vector2(448, 36), "crt_amber")
	add_child(hdr_crt)
	_title_lbl = Label.new()
	_title_lbl.position = Vector2(12, 4)
	_title_lbl.size = Vector2(424, 28)
	_title_lbl.add_theme_font_size_override("font_size", 17)
	_title_lbl.add_theme_color_override("font_color", Color(0.98, 0.78, 0.30))
	hdr_crt.add_child(_title_lbl)

	var timer_crt := SkeuoUI.make_panel(Vector2(472, 16), Vector2(124, 36), "crt_amber")
	add_child(timer_crt)
	_timer_lbl = Label.new()
	_timer_lbl.position = Vector2(8, 3)
	_timer_lbl.size = Vector2(108, 28)
	_timer_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_timer_lbl.add_theme_font_size_override("font_size", 20)
	_timer_lbl.add_theme_color_override("font_color", Color(1.0, 0.34, 0.24))
	timer_crt.add_child(_timer_lbl)

	_timer_bar = ProgressBar.new()
	_timer_bar.position = Vector2(18, 56)
	_timer_bar.size = Vector2(578, 11)
	_timer_bar.min_value = 0.0
	_timer_bar.max_value = 100.0
	_timer_bar.show_percentage = false
	SkeuoUI.style_progress_bar(_timer_bar, Color(0.94, 0.34, 0.18), Color(0.08, 0.05, 0.04))
	add_child(_timer_bar)

	_assist_lbl = Label.new()
	_assist_lbl.position = Vector2(18, 70)
	_assist_lbl.size = Vector2(578, 24)
	_assist_lbl.add_theme_font_size_override("font_size", 13)
	_assist_lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.02, 0.9))
	_assist_lbl.add_theme_constant_override("outline_size", 2)
	add_child(_assist_lbl)

	_body = Control.new()
	_body.position = Vector2(20, 96)
	_body.size = Vector2(574, 424)
	add_child(_body)

	var st_crt := SkeuoUI.make_panel(Vector2(18, 526), Vector2(578, 34), "crt_green")
	add_child(st_crt)
	_status_lbl = Label.new()
	_status_lbl.position = Vector2(12, 5)
	_status_lbl.size = Vector2(554, 24)
	_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_lbl.add_theme_font_size_override("font_size", 14)
	_status_lbl.add_theme_color_override("font_color", Color(0.60, 0.98, 0.68))
	st_crt.add_child(_status_lbl)


func start_minigame(kind: String, has_specialist: bool, specialist_name: String) -> void:
	_kind = kind
	_has_specialist = has_specialist
	_specialist_name = specialist_name
	_active = true
	_beep_accum = 0.0
	visible = true

	for c in _body.get_children():
		c.queue_free()

	if _has_specialist:
		_assist_lbl.text = "★ MODO FÁCIL — %s está operando o módulo com você!" % _specialist_name
		_assist_lbl.add_theme_color_override("font_color", Color(0.46, 0.98, 0.66))
	else:
		_assist_lbl.text = "⚠ MODO DIFÍCIL — Sem especialista! Tempo reduzido e precisão máxima!"
		_assist_lbl.add_theme_color_override("font_color", Color(1.0, 0.44, 0.28))

	match _kind:
		"wires":
			_setup_wires()
		"distributor":
			_setup_distributor()
		"reactor_seq":
			_setup_reactor_seq()
		"valves":
			_setup_valves()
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
	minigame_finished.emit(success, summary)


# ==============================================================================
# MINI-GAME 1: CAIXA DE JUNÇÃO ELÉTRICA & MANUAL EM PRANCHETA (KTANE)
# ==============================================================================
func _setup_wires() -> void:
	_title_lbl.text = "⚡ CAIXA DE JUNÇÃO — CORTE DE FIOS"
	_max_time = 28.0 if _has_specialist else 13.5
	_time_left = _max_time
	_wire_strikes = 0

	var wire_count: int = 4 if _has_specialist else 5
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

	# Esquerda: Caixa de Junção Elétrica texturizada com cabos 3D curvados e faíscas!
	_wire_canvas = Control.new()
	_wire_canvas.position = Vector2(0, 0)
	_wire_canvas.size = Vector2(276, 412)
	_wire_canvas.draw.connect(_draw_wires_box)
	_body.add_child(_wire_canvas)

	# Placa serial + LED indicador no topo da caixa
	var serial_lbl := Label.new()
	serial_lbl.position = Vector2(24, 24)
	serial_lbl.size = Vector2(180, 24)
	serial_lbl.add_theme_font_size_override("font_size", 14)
	serial_lbl.add_theme_color_override("font_color", Color(0.95, 0.90, 0.72))
	serial_lbl.text = "SERIAL: %s" % _wire_serial
	_body.add_child(serial_lbl)

	var step_y: float = 64.0 if wire_count == 5 else 76.0
	for i in range(wire_count):
		var c_name: String = _wire_colors[i]
		var wy: float = 78.0 + float(i) * step_y
		var btn := SkeuoUI.make_button("✂ #%d %s" % [i + 1, c_name.left(4)], Vector2(166, wy), Vector2(92, 38), "steel", Color(0.96, 0.94, 0.86), 12)
		btn.pressed.connect(_on_wire_cut.bind(i, btn))
		_body.add_child(btn)

	# Direita: Prancheta física suja com Manual Técnico impresso!
	var clip_bg := TextureRect.new()
	clip_bg.position = Vector2(284, 0)
	clip_bg.size = Vector2(290, 412)
	clip_bg.texture = _clipboard_tex
	clip_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	clip_bg.stretch_mode = TextureRect.STRETCH_SCALE
	_body.add_child(clip_bg)

	var m_txt := RichTextLabel.new()
	m_txt.position = Vector2(302, 32)
	m_txt.size = Vector2(254, 362)
	m_txt.bbcode_enabled = true
	m_txt.add_theme_font_size_override("normal_font_size", 13)
	m_txt.add_theme_color_override("default_color", Color(0.14, 0.12, 0.10))

	var hint_txt: String = ""
	if _has_specialist:
		hint_txt = "\n\n[color=#136f33][b]★ ANOTAÇÃO DE %s:\nUse a REGRA %d -> Fio #%d![/b][/color]" % [_specialist_name.to_upper(), rule_used, _wire_correct_idx + 1]

	m_txt.text = (
		"[color=#8b1e14][b]MANUAL TÉCNICO — REATOR (%d FIOS)[/b][/color]\nSiga a 1ª regra verdadeira:\n\n" % wire_count +
		"[b]1.[/b] Se há 2+ fios VERMELHOS e serial termina em ÍMPAR -> corte o ÚLTIMO VERMELHO.\n\n" +
		"[b]2.[/b] Senão, se LED está VERMELHO e há fio AMARELO -> corte o 1º AMARELO.\n\n" +
		"[b]3.[/b] Senão, se há exatamente 1 fio AZUL -> corte o FIO AZUL.\n\n" +
		"[b]4.[/b] Caso contrário -> corte o 3º FIO.%s" % hint_txt
	)
	_body.add_child(m_txt)
	_status_lbl.text = "Leia o manual na prancheta e corte o cabo exato na caixa de junção!"


func _draw_wires_box() -> void:
	var c: Control = _wire_canvas
	if _junction_tex != null:
		c.draw_texture_rect(_junction_tex, Rect2(0, 0, c.size.x, c.size.y), false)
	else:
		c.draw_rect(Rect2(0, 0, c.size.x, c.size.y), Color(0.12, 0.13, 0.14))

	# Plaquinha metálica do Serial + LED Joia físico no canto superior direito!
	c.draw_rect(Rect2(20, 20, 178, 30), Color(0.14, 0.14, 0.13))
	c.draw_rect(Rect2(20, 20, 178, 30), Color(0.45, 0.42, 0.36), false, 1.5)
	var led_t: Texture2D = _led_r_on if _wire_led_red else _led_g_on
	if led_t != null:
		c.draw_texture_rect(led_t, Rect2(214, 20, 32, 32), false)

	var color_map: Dictionary = {
		"VERMELHO": Color(0.86, 0.18, 0.16),
		"AZUL": Color(0.20, 0.50, 0.92),
		"AMARELO": Color(0.94, 0.78, 0.18),
		"BRANCO": Color(0.86, 0.86, 0.82)
	}
	var step_y: float = 64.0 if _wire_colors.size() == 5 else 76.0
	for i in range(_wire_colors.size()):
		var col: Color = color_map[_wire_colors[i]]
		var wy: float = 96.0 + float(i) * step_y
		var p_left := Vector2(26.0, wy)
		var p_right := Vector2(162.0, wy)
		var sag: float = 12.0 + float((i * 7) % 10)

		# Terminais metálicos aparafusados
		c.draw_rect(Rect2(18, wy - 9, 14, 18), Color(0.32, 0.30, 0.28))
		c.draw_circle(p_left, 4.5, Color(0.62, 0.60, 0.56))
		c.draw_rect(Rect2(154, wy - 9, 12, 18), Color(0.32, 0.30, 0.28))

		if not _wire_cut[i]:
			# Cabo 3D curvado (sombra + borracha + brilho especular!)
			var prev := p_left
			for s in range(1, 13):
				var t: float = float(s) / 12.0
				var cur := Vector2(lerpf(p_left.x, p_right.x, t), wy + sin(t * PI) * sag)
				c.draw_line(prev + Vector2(0, 4), cur + Vector2(0, 4), Color(0.0, 0.0, 0.0, 0.55), 11.0)
				c.draw_line(prev, cur, col.darkened(0.30), 10.0)
				c.draw_line(prev, cur, col, 7.0)
				c.draw_line(prev + Vector2(0, -2), cur + Vector2(0, -2), col.lightened(0.38), 2.2)
				prev = cur
		else:
			# Cabo cortado ao meio com fios de cobre soltos e faíscas!
			var mid_l := Vector2(74.0, wy + sag * 0.9)
			var mid_r := Vector2(114.0, wy + sag * 0.7)
			c.draw_line(p_left, mid_l, col.darkened(0.35), 8.0)
			c.draw_line(mid_r, p_right, col.darkened(0.35), 8.0)
			c.draw_circle(mid_l, 3.0, Color(0.85, 0.56, 0.24))
			c.draw_circle(mid_r, 3.0, Color(0.85, 0.56, 0.24))
			if fmod(_time + float(i) * 0.4, 1.2) < 0.14:
				c.draw_circle(mid_l, 6.0, Color(1.0, 0.92, 0.50, 0.85))


func _on_wire_cut(idx: int, btn: Button) -> void:
	if not _active or _wire_cut[idx]:
		return
	_wire_cut[idx] = true
	btn.disabled = true
	btn.text = "✕ CORT."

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
			_status_lbl.text = "⚠ FIO ERRADO! (-5s) — Mais um erro e o módulo explode!"
			_status_lbl.add_theme_color_override("font_color", Color(1.0, 0.34, 0.24))


# ==============================================================================
# MINI-GAME 2: OSCILOSCÓPIO CALIBRADOR DE ENERGIA (Among Us + Conar 255)
# ==============================================================================
func _setup_distributor() -> void:
	_title_lbl.text = "⚙ CALIBRADOR DE ROTORES — OSCILOSCÓPIO"
	_max_time = 28.0 if _has_specialist else 14.0
	_time_left = _max_time
	_dist_locked = [false, false, false]
	_dist_current = 0
	_dist_zone_half = 0.68 if _has_specialist else 0.26
	var speed_mult: float = 0.55 if _has_specialist else 1.28
	_dist_speeds = [2.4 * speed_mult, 3.1 * speed_mult, 3.8 * speed_mult]
	_dist_angles = [_rng.randf_range(1.2, 5.0), _rng.randf_range(1.2, 5.0), _rng.randf_range(1.2, 5.0)]

	_dist_canvas = Control.new()
	_dist_canvas.position = Vector2(0, 0)
	_dist_canvas.size = Vector2(574, 336)
	_dist_canvas.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_dist_canvas.draw.connect(_draw_distributor)
	_body.add_child(_dist_canvas)

	_dist_lock_btn = SkeuoUI.make_button("⚡ TRAVAR MÓDULO 1  (ou ESPAÇO)", Vector2(87, 348), Vector2(400, 68), "green", Color(0.80, 1.0, 0.84), 18)
	_dist_lock_btn.pressed.connect(_on_distributor_lock_pressed)
	_body.add_child(_dist_lock_btn)

	_status_lbl.text = "Pressione TRAVAR (ou ESPAÇO) quando o ponteiro entrar na ZONA VERDE!"


func _update_distributor(delta: float) -> void:
	for i in range(3):
		if not _dist_locked[i]:
			_dist_angles[i] = wrapf(_dist_angles[i] + _dist_speeds[i] * delta, -PI, PI)
	if _dist_canvas != null:
		_dist_canvas.queue_redraw()


func _draw_distributor() -> void:
	var c: Control = _dist_canvas
	# Faceplate militar de alumínio escovado (estilo Conar / Sennheiser!)
	if _console_tex != null:
		c.draw_texture_rect_region(_console_tex, Rect2(0, 0, c.size.x, c.size.y), Rect2(0, 0, c.size.x, c.size.y), Color(0.68, 0.70, 0.64))
	else:
		c.draw_rect(Rect2(0, 0, c.size.x, c.size.y), Color(0.24, 0.25, 0.22))
	c.draw_rect(Rect2(0, 0, c.size.x, c.size.y), Color(0.06, 0.06, 0.06), false, 3.0)
	c.draw_rect(Rect2(10, 10, c.size.x - 20, c.size.y - 20), Color(0.10, 0.11, 0.10, 0.65), false, 2.0)

	for i in range(3):
		var center := Vector2(107.0 + float(i) * 180.0, 168.0)
		var is_cur: bool = (i == _dist_current)
		var locked: bool = _dist_locked[i]
		var r: float = 70.0

		# Caixa preta moldada do osciloscópio circular + sombra
		c.draw_circle(center + Vector2(4, 5), r + 12.0, Color(0.0, 0.0, 0.0, 0.45))
		c.draw_circle(center, r + 11.0, Color(0.14, 0.15, 0.15))
		c.draw_arc(center, r + 11.0, 0.0, TAU, 48, Color(0.36, 0.36, 0.34), 2.5)
		# Interior CRT fósforo verde escuro + retículo
		c.draw_circle(center, r, Color(0.03, 0.09, 0.055))
		c.draw_line(center + Vector2(-r + 8, 0), center + Vector2(r - 8, 0), Color(0.18, 0.42, 0.24, 0.35), 1.0)
		c.draw_line(center + Vector2(0, -r + 8), center + Vector2(0, r - 8), Color(0.18, 0.42, 0.24, 0.35), 1.0)

		# Graduações radiais impressas ao redor do dial
		for tk in range(16):
			var ta: float = float(tk) * TAU / 16.0
			c.draw_line(center + Vector2(cos(ta), sin(ta)) * (r - 5.0), center + Vector2(cos(ta), sin(ta)) * r, Color(0.55, 0.80, 0.58, 0.5), 1.5)

		# Aro de foco ativo / travado
		var ring_col: Color = Color(0.34, 0.98, 0.52) if locked else (Color(0.98, 0.74, 0.24) if is_cur else Color(0.24, 0.32, 0.28))
		c.draw_arc(center, r, 0.0, TAU, 48, ring_col, 3.5 if is_cur else 2.0)

		# Zona verde alvo luminosa
		c.draw_arc(center, r - 10.0, -_dist_zone_half, _dist_zone_half, 24, Color(0.32, 0.98, 0.48), 11.0)

		# Ponteiro físico com sombra
		var ang: float = 0.0 if locked else _dist_angles[i]
		var tip: Vector2 = center + Vector2(cos(ang), sin(ang)) * (r - 7.0)
		var ptr_col: Color = Color(0.45, 1.0, 0.60) if absf(ang) <= _dist_zone_half else Color(1.0, 0.36, 0.24)
		c.draw_line(center + Vector2(2, 2), tip + Vector2(2, 2), Color(0.0, 0.0, 0.0, 0.55), 5.0)
		c.draw_line(center, tip, ptr_col, 4.5)
		c.draw_circle(center, 11.0, Color(0.18, 0.19, 0.18))
		c.draw_circle(center, 6.0, ring_col)

		# LED tipo joia físico acima do mostrador
		var led_t: Texture2D = _led_g_on if locked else (_led_a_on if is_cur else _led_g_off)
		if led_t != null:
			c.draw_texture_rect(led_t, Rect2(center.x - 16.0, 28.0, 32.0, 32.0), false)

		# Knob giratório decorativo abaixo de cada osciloscópio (Conar Model 255!)
		if _knob_tex != null:
			c.draw_texture_rect(_knob_tex, Rect2(center.x - 22.0, 266.0, 44.0, 44.0), false)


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
			_dist_lock_btn.text = "⚡ TRAVAR MÓDULO %d  (ou ESPAÇO)" % (_dist_current + 1)
			_status_lbl.text = "Módulo travado! Agora sincronize o Módulo %d!" % (_dist_current + 1)
			_status_lbl.add_theme_color_override("font_color", Color(0.55, 0.98, 0.65))
	else:
		AudioManager.play_stamp_reject()
		_dist_locked = [false, false, false]
		_dist_current = 0
		_dist_lock_btn.text = "⚡ TRAVAR MÓDULO 1  (ou ESPAÇO)"
		_status_lbl.text = "✕ FORA DE SINCRONIA! Rotores reiniciados — tente de novo!"
		_status_lbl.add_theme_color_override("font_color", Color(1.0, 0.36, 0.28))


# ==============================================================================
# MINI-GAME 3: TECLADO INDUSTRIAL 3x3 (40694a4a + b6e5c2d7 — Among Us Firewall)
# ==============================================================================
func _setup_reactor_seq() -> void:
	_title_lbl.text = "💻 TERMINAL DE ACESSO — FIREWALL 3×3"
	_max_time = 32.0 if _has_specialist else 22.0
	_time_left = _max_time
	_seq_target_len = 3 if _has_specialist else 5
	_seq_round_len = 2
	_seq_input_idx = 0
	_seq_pattern.clear()
	for i in range(_seq_target_len):
		_seq_pattern.append(_rng.randi_range(0, 8))

	# Fundo do terminal metálico aparafusado com LEDs duplos laterais e slot de fios inferior!
	_seq_canvas = Control.new()
	_seq_canvas.position = Vector2(0, 0)
	_seq_canvas.size = Vector2(574, 420)
	_seq_canvas.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_seq_canvas.draw.connect(_draw_keypad_housing)
	_body.add_child(_seq_canvas)

	# Display LCD verde retrô superior ("// ENTER CODE \\" estilo b6e5c2d7!)
	var lcd := SkeuoUI.make_panel(Vector2(138, 14), Vector2(300, 48), "crt_green")
	_body.add_child(lcd)
	_seq_lcd_lbl = Label.new()
	_seq_lcd_lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	_seq_lcd_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_seq_lcd_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_seq_lcd_lbl.add_theme_font_size_override("font_size", 17)
	_seq_lcd_lbl.add_theme_color_override("font_color", Color(0.56, 1.0, 0.66))
	_seq_lcd_lbl.text = "// AGUARDANDO CÓDIGO \\\\"
	lcd.add_child(_seq_lcd_lbl)

	# Matriz 3x3 de teclas industriais desgastadas (keycaps estilo 40694a4a!)
	_seq_buttons.clear()
	var grid_origin := Vector2(142, 74)
	var cell: float = 92.0
	var gap: float = 10.0
	for i in range(9):
		var col: int = i % 3
		var row: int = i / 3
		var pos := grid_origin + Vector2(col * (cell + gap), row * (cell + gap))
		var variant: String = "keycap_amber" if i == 7 else "keycap"
		var btn := SkeuoUI.make_button("%d" % (i + 1), pos, Vector2(cell, cell), variant, Color(0.10, 0.10, 0.09), 28)
		btn.add_theme_color_override("font_outline_color", Color(0.85, 0.84, 0.78, 0.35))
		btn.add_theme_constant_override("outline_size", 1)
		btn.pressed.connect(_on_seq_tile_pressed.bind(i))
		_body.add_child(btn)
		_seq_buttons.append(btn)

	_play_seq_demonstration()


func _draw_keypad_housing() -> void:
	var c: Control = _seq_canvas
	var box := Rect2(114, 4, 348, 412)
	if _console_tex != null:
		c.draw_texture_rect_region(_console_tex, box, Rect2(0, 0, box.size.x, box.size.y), Color(0.64, 0.66, 0.62))
	else:
		c.draw_rect(box, Color(0.24, 0.26, 0.24))
	c.draw_rect(box, Color(0.05, 0.05, 0.05), false, 3.0)
	# Cavidade escura do teclado 3x3
	c.draw_rect(Rect2(134, 66, 308, 308), Color(0.08, 0.085, 0.08))
	c.draw_rect(Rect2(134, 66, 308, 308), Color(0.22, 0.24, 0.22), false, 2.0)

	# Pod lateral esquerdo com 2 LEDs vermelhos grandes (igual 40694a4a.jpg!)
	c.draw_rect(Rect2(60, 56, 54, 108), Color(0.22, 0.23, 0.22))
	c.draw_rect(Rect2(60, 56, 54, 108), Color(0.06, 0.06, 0.06), false, 2.5)
	c.draw_rect(Rect2(68, 64, 38, 92), Color(0.06, 0.06, 0.07))
	var blink: bool = sin(_time * 7.0) > 0.0
	var top_led: Texture2D = _led_r_on if (_seq_showing or blink) else _led_r_off
	var bot_led: Texture2D = _led_g_on if not _seq_showing else _led_r_on
	if top_led != null:
		c.draw_texture_rect(top_led, Rect2(71, 70, 32, 32), false)
	if bot_led != null:
		c.draw_texture_rect(bot_led, Rect2(71, 114, 32, 32), false)

	# Abertura inferior com fios coloridos visíveis por dentro (igual 40694a4a.jpg!)
	c.draw_rect(Rect2(154, 386, 268, 18), Color(0.04, 0.04, 0.05))
	c.draw_line(Vector2(160, 396), Vector2(416, 392), Color(0.20, 0.45, 0.85), 3.0)
	c.draw_line(Vector2(160, 391), Vector2(416, 398), Color(0.24, 0.72, 0.34), 2.5)
	c.draw_line(Vector2(160, 399), Vector2(416, 395), Color(0.14, 0.14, 0.14), 3.5)
	c.draw_rect(Rect2(154, 386, 268, 18), Color(0.32, 0.34, 0.32), false, 2.0)


func _play_seq_demonstration() -> void:
	_seq_showing = true
	_seq_input_idx = 0
	_set_seq_buttons_disabled(true)
	if _seq_lcd_lbl != null:
		_seq_lcd_lbl.text = "// LENDO PADRÃO %d/%d \\\\" % [_seq_round_len, _seq_target_len]
	_status_lbl.text = "OBSERVE A SEQUÊNCIA DE ACESSO (%d/%d)..." % [_seq_round_len, _seq_target_len]
	_status_lbl.add_theme_color_override("font_color", Color(0.98, 0.86, 0.42))

	await get_tree().create_timer(0.45).timeout
	for step in range(_seq_round_len):
		if not _active or _kind != "reactor_seq":
			return
		var idx: int = _seq_pattern[step]
		_highlight_seq_button(idx, "keycap_lit_cyan.png")
		AudioManager.play_data_beep(0.75 + float(idx) * 0.08)
		await get_tree().create_timer(0.52 if _has_specialist else 0.25).timeout
		if not _active or _kind != "reactor_seq":
			return
		_reset_seq_button(idx)
		await get_tree().create_timer(0.18).timeout

	if not _active or _kind != "reactor_seq":
		return
	_seq_showing = false
	_set_seq_buttons_disabled(false)
	if _seq_lcd_lbl != null:
		_seq_lcd_lbl.text = "// DIGITE O CÓDIGO \\\\"
	_status_lbl.text = "SUA VEZ! Repita as %d teclas na ordem exata." % _seq_round_len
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
		_status_lbl.text = "✕ SEQUÊNCIA INCORRETA! Repetindo padrão..."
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
# MINI-GAME 4: RACK DE VÁLVULAS, FADERS E MEDIDOR VU ÂMBAR (4caedf09 + 87c19b73)
# ==============================================================================
func _setup_valves() -> void:
	_title_lbl.text = "☢ CONSOLE DE PRESSÃO & FILTROS BIO"
	_max_time = 30.0 if _has_specialist else 18.0
	_time_left = _max_time
	_valve_safe_min = 30.0 if _has_specialist else 43.0
	_valve_safe_max = 76.0 if _has_specialist else 61.0
	_valve_hold_goal = 1.8 if _has_specialist else 3.2
	_valve_hold_time = 0.0
	_valve_vals = [18.0, 86.0, 20.0]
	var mult: float = 0.45 if _has_specialist else 1.35
	_valve_drifts = [-9.5 * mult, 10.5 * mult, -8.5 * mult]

	_valve_canvas = Control.new()
	_valve_canvas.position = Vector2(0, 0)
	_valve_canvas.size = Vector2(574, 326)
	_valve_canvas.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_valve_canvas.draw.connect(_draw_valves)
	_body.add_child(_valve_canvas)

	var names: Array[String] = ["PRESSÃO", "FILTRO BIO", "VENTILAÇÃO"]
	for i in range(3):
		var bx: float = 22.0 + float(i) * 140.0
		var lbl := Label.new()
		lbl.position = Vector2(bx, 330)
		lbl.size = Vector2(124, 22)
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.add_theme_font_size_override("font_size", 13)
		lbl.add_theme_color_override("font_color", Color(0.92, 0.90, 0.80))
		lbl.text = names[i]
		_body.add_child(lbl)

		var btn_minus := SkeuoUI.make_button("-", Vector2(bx, 356), Vector2(58, 56), "keycap_amber", Color(0.10, 0.08, 0.06), 26)
		btn_minus.pressed.connect(func() -> void:
			_valve_vals[i] = clampf(_valve_vals[i] - 13.0, 0.0, 100.0)
			AudioManager.play_click()
		)
		_body.add_child(btn_minus)

		var btn_plus := SkeuoUI.make_button("+", Vector2(bx + 66, 356), Vector2(58, 56), "keycap", Color(0.08, 0.14, 0.08), 26)
		btn_plus.pressed.connect(func() -> void:
			_valve_vals[i] = clampf(_valve_vals[i] + 13.0, 0.0, 100.0)
			AudioManager.play_click()
		)
		_body.add_child(btn_plus)

	_status_lbl.text = "Equilibre os 3 faders na FAIXA VERDE até o medidor VU estabilizar!"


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
		_status_lbl.text = "Ajuste [-] e [+] para manter TODOS os 3 na faixa verde!"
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

	# 3 Colunas verticais de pressão com graduação militar (estilo faders 4caedf09!)
	for i in range(3):
		var gx: float = 54.0 + float(i) * 140.0
		var gy: float = 42.0
		var gw: float = 58.0
		var gh: float = 264.0

		# Marcações horizontais impressas à esquerda da coluna
		for tk in range(11):
			var ty: float = gy + float(tk) * (gh / 10.0)
			var tw: float = 12.0 if tk % 2 == 0 else 7.0
			c.draw_line(Vector2(gx - tw - 4.0, ty), Vector2(gx - 4.0, ty), Color(0.12, 0.12, 0.11), 1.6)

		# Cavidade escura do tubo
		c.draw_rect(Rect2(gx - 3, gy - 3, gw + 6, gh + 6), Color(0.08, 0.08, 0.08))
		c.draw_rect(Rect2(gx, gy, gw, gh), Color(0.04, 0.06, 0.05))

		# Faixa verde segura retroiluminada
		var safe_top: float = gy + gh * (1.0 - _valve_safe_max / 100.0)
		var safe_bot: float = gy + gh * (1.0 - _valve_safe_min / 100.0)
		c.draw_rect(Rect2(gx, safe_top, gw, safe_bot - safe_top), Color(0.18, 0.62, 0.30, 0.52))
		c.draw_line(Vector2(gx, safe_top), Vector2(gx + gw, safe_top), Color(0.42, 0.98, 0.52), 2.0)
		c.draw_line(Vector2(gx, safe_bot), Vector2(gx + gw, safe_bot), Color(0.42, 0.98, 0.52), 2.0)

		# Nível atual + cursor fader metálico estriado
		var val: float = _valve_vals[i]
		var in_safe: bool = val >= _valve_safe_min and val <= _valve_safe_max
		var fill_h: float = gh * (val / 100.0)
		var fill_col: Color = Color(0.32, 0.96, 0.52) if in_safe else Color(0.96, 0.36, 0.22)
		c.draw_rect(Rect2(gx + 8, gy + gh - fill_h, gw - 16, fill_h), Color(fill_col.r, fill_col.g, fill_col.b, 0.78))
		# Reflexo vertical de vidro no tubo
		c.draw_rect(Rect2(gx + 4, gy + 4, 6, gh - 8), Color(1.0, 1.0, 1.0, 0.10))

		var thumb_y: float = gy + gh - fill_h
		c.draw_rect(Rect2(gx - 4, thumb_y - 7, gw + 8, 14), Color(0.24, 0.25, 0.24))
		c.draw_line(Vector2(gx - 2, thumb_y), Vector2(gx + gw + 2, thumb_y), Color(0.95, 0.95, 0.90), 2.0)
		c.draw_rect(Rect2(gx - 4, thumb_y - 7, gw + 8, 14), Color(0.05, 0.05, 0.05), false, 1.5)

		# LED joia acima de cada tubo
		var lt: Texture2D = _led_g_on if in_safe else _led_r_on
		if lt != null:
			c.draw_texture_rect(lt, Rect2(gx + gw * 0.5 - 12.0, 10.0, 24.0, 24.0), false)

	# Direita: Medidor VU Analógico Âmbar de Estabilização + 2 Knobs giratórios!
	var hold_ratio: float = clampf(_valve_hold_time / _valve_hold_goal, 0.0, 1.0)
	var vr := Rect2(436, 42, 126, 126)
	c.draw_rect(Rect2(vr.position + Vector2(3, 4), vr.size), Color(0.0, 0.0, 0.0, 0.45))
	if _vu_tex != null:
		c.draw_texture_rect(_vu_tex, vr, false)
		var pivot := Vector2(vr.position.x + vr.size.x * 0.5, vr.position.y + vr.size.y * 0.78)
		var ang: float = lerpf(-PI * 0.5 - 0.66, -PI * 0.5 + 0.66, hold_ratio)
		var tip := pivot + Vector2(cos(ang), sin(ang)) * (vr.size.y * 0.50)
		c.draw_line(pivot, tip, Color(0.10, 0.08, 0.06), 2.6)
		c.draw_circle(pivot, 4.5, Color(0.18, 0.16, 0.14))

	if _knob_tex != null:
		c.draw_texture_rect(_knob_tex, Rect2(471, 194, 56, 56), false)
		c.draw_texture_rect(_knob_tex, Rect2(471, 258, 56, 56), false)
