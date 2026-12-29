class_name ArkMinigamePanel
extends Panel

## Painel interativo de 4 mini-games de emergência da Fase 2:
## 1) "wires"       — Corte de Fios com Manual Técnico (estilo Keep Talking and Nobody Explodes)
## 2) "distributor" — Calibrador de Rotores de Energia (estilo Among Us — Calibrate Distributor)
## 3) "reactor_seq" — Matriz 3x3 de Memória / Firewall (estilo Among Us — Start Reactor)
## 4) "valves"      — Equilíbrio de Pressão / Descontaminação (estilo Among Us / KTANE)

signal minigame_finished(success: bool, summary: String)

var _kind: String = ""
var _active: bool = false
var _time_left: float = 20.0
var _max_time: float = 20.0
var _has_specialist: bool = false
var _specialist_name: String = ""
var _rng := RandomNumberGenerator.new()
var _beep_accum: float = 0.0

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
var _seq_highlight_idx: int = -1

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
	position = Vector2(656, 66)
	size = Vector2(606, 566)
	visible = false
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.07, 0.08, 0.97)
	sb.border_color = Color(0.95, 0.42, 0.18)
	sb.set_border_width_all(3)
	add_theme_stylebox_override("panel", sb)
	_build_frame()


func _build_frame() -> void:
	_title_lbl = Label.new()
	_title_lbl.position = Vector2(18, 12)
	_title_lbl.size = Vector2(430, 30)
	_title_lbl.add_theme_font_size_override("font_size", 20)
	_title_lbl.add_theme_color_override("font_color", Color(0.98, 0.72, 0.24))
	add_child(_title_lbl)

	_timer_lbl = Label.new()
	_timer_lbl.position = Vector2(456, 12)
	_timer_lbl.size = Vector2(132, 30)
	_timer_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_timer_lbl.add_theme_font_size_override("font_size", 21)
	_timer_lbl.add_theme_color_override("font_color", Color(0.98, 0.34, 0.26))
	add_child(_timer_lbl)

	_timer_bar = ProgressBar.new()
	_timer_bar.position = Vector2(18, 46)
	_timer_bar.size = Vector2(570, 12)
	_timer_bar.min_value = 0.0
	_timer_bar.max_value = 100.0
	_timer_bar.show_percentage = false
	var tbg := StyleBoxFlat.new()
	tbg.bg_color = Color(0.14, 0.08, 0.08)
	var tfill := StyleBoxFlat.new()
	tfill.bg_color = Color(0.92, 0.32, 0.20)
	_timer_bar.add_theme_stylebox_override("background", tbg)
	_timer_bar.add_theme_stylebox_override("fill", tfill)
	add_child(_timer_bar)

	_assist_lbl = Label.new()
	_assist_lbl.position = Vector2(18, 64)
	_assist_lbl.size = Vector2(570, 26)
	_assist_lbl.add_theme_font_size_override("font_size", 14)
	add_child(_assist_lbl)

	_body = Control.new()
	_body.position = Vector2(18, 96)
	_body.size = Vector2(570, 420)
	add_child(_body)

	_status_lbl = Label.new()
	_status_lbl.position = Vector2(18, 524)
	_status_lbl.size = Vector2(570, 30)
	_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_lbl.add_theme_font_size_override("font_size", 15)
	_status_lbl.add_theme_color_override("font_color", Color(0.86, 0.90, 0.84))
	add_child(_status_lbl)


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
		_assist_lbl.text = "★ MODO FÁCIL — %s está operando com você!" % _specialist_name
		_assist_lbl.add_theme_color_override("font_color", Color(0.45, 0.94, 0.68))
	else:
		_assist_lbl.text = "⚠ MODO DIFÍCIL — Sem especialista na Arca! Pouco tempo e alta precisão!"
		_assist_lbl.add_theme_color_override("font_color", Color(0.98, 0.42, 0.26))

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
		"distributor":
			_update_distributor(delta)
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
# MINI-GAME 1: CORTE DE FIOS DO REATOR (Keep Talking and Nobody Explodes)
# ==============================================================================
func _setup_wires() -> void:
	_title_lbl.text = "⚡ DESARME DO REATOR — CORTE DE FIOS"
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

	var info_lbl := Label.new()
	info_lbl.position = Vector2(0, 0)
	info_lbl.size = Vector2(270, 52)
	info_lbl.add_theme_font_size_override("font_size", 15)
	info_lbl.add_theme_color_override("font_color", Color(0.98, 0.34, 0.28) if _wire_led_red else Color(0.42, 0.94, 0.56))
	info_lbl.text = "SERIAL: %s\nLED: %s" % [_wire_serial, "● VERMELHO (ALERTA)" if _wire_led_red else "● VERDE (NORMAL)"]
	_body.add_child(info_lbl)

	var color_map: Dictionary = {
		"VERMELHO": Color(0.86, 0.22, 0.20),
		"AZUL": Color(0.24, 0.54, 0.90),
		"AMARELO": Color(0.92, 0.78, 0.22),
		"BRANCO": Color(0.84, 0.86, 0.88)
	}
	var step_y: float = 64.0 if wire_count == 5 else 74.0
	var btn_h: float = 52.0 if wire_count == 5 else 56.0
	for i in range(wire_count):
		var c_name: String = _wire_colors[i]
		var w_col: Color = color_map[c_name]
		var btn := _make_btn("✂ CORTAR FIO #%d (%s)" % [i + 1, c_name], Vector2(0, 62 + i * step_y), Vector2(262, btn_h), w_col.darkened(0.35), 14)
		btn.pressed.connect(_on_wire_cut.bind(i, btn))
		_body.add_child(btn)

	# Direita: Manual Técnico KTANE
	var manual := Panel.new()
	manual.position = Vector2(278, 0)
	manual.size = Vector2(292, 360)
	var msb := StyleBoxFlat.new()
	msb.bg_color = Color(0.13, 0.12, 0.10)
	msb.border_color = Color(0.55, 0.45, 0.28)
	msb.set_border_width_all(2)
	manual.add_theme_stylebox_override("panel", msb)
	_body.add_child(manual)

	var m_txt := RichTextLabel.new()
	m_txt.position = Vector2(12, 10)
	m_txt.size = Vector2(268, 340)
	m_txt.bbcode_enabled = true
	m_txt.add_theme_font_size_override("normal_font_size", 14)
	m_txt.add_theme_color_override("default_color", Color(0.94, 0.90, 0.80))

	var hint_txt: String = ""
	if _has_specialist:
		hint_txt = "\n\n[color=#7ae582]★ DICA DE %s:\nUse a REGRA %d -> Fio #%d![/color]" % [_specialist_name.to_upper(), rule_used, _wire_correct_idx + 1]

	m_txt.text = (
		"[color=#f4a261]MANUAL DO REATOR (4 FIOS)[/color]\nSiga a 1ª regra verdadeira:\n\n" +
		"[color=#ffd166]1.[/color] Se há 2+ fios VERMELHOS e o serial termina em ÍMPAR -> corte o ÚLTIMO VERMELHO.\n\n" +
		"[color=#ffd166]2.[/color] Senão, se LED está VERMELHO e há fio AMARELO -> corte o 1º AMARELO.\n\n" +
		"[color=#ffd166]3.[/color] Senão, se há exatamente 1 fio AZUL -> corte o FIO AZUL.\n\n" +
		"[color=#ffd166]4.[/color] Caso contrário -> corte o 3º FIO.%s" % hint_txt
	)
	manual.add_child(m_txt)
	_status_lbl.text = "Leia o manual e corte o fio exato antes da sobrecarga! (1 erro permitido)"


func _on_wire_cut(idx: int, btn: Button) -> void:
	if not _active or _wire_cut[idx]:
		return
	_wire_cut[idx] = true
	btn.disabled = true
	btn.text = "✕ FIO #%d CORTADO" % (idx + 1)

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
			_status_lbl.add_theme_color_override("font_color", Color(0.98, 0.32, 0.24))


# ==============================================================================
# MINI-GAME 2: CALIBRAR DISTRIBUIDOR (Among Us — Calibrate Distributor)
# ==============================================================================
func _setup_distributor() -> void:
	_title_lbl.text = "⚙ CALIBRADOR DE ENERGIA (AMONG US)"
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
	_dist_canvas.size = Vector2(570, 320)
	_dist_canvas.draw.connect(_draw_distributor)
	_body.add_child(_dist_canvas)

	_dist_lock_btn = _make_btn("⚡ TRAVAR MÓDULO 1  (ou ESPAÇO)", Vector2(95, 336), Vector2(380, 64), Color(0.18, 0.44, 0.30), 18)
	_dist_lock_btn.pressed.connect(_on_distributor_lock_pressed)
	_body.add_child(_dist_lock_btn)

	_status_lbl.text = "Clique em TRAVAR (ou aperte ESPAÇO) quando o ponteiro entrar na ZONA VERDE!"


func _update_distributor(delta: float) -> void:
	for i in range(3):
		if not _dist_locked[i]:
			_dist_angles[i] = wrapf(_dist_angles[i] + _dist_speeds[i] * delta, -PI, PI)
	if _dist_canvas != null:
		_dist_canvas.queue_redraw()


func _draw_distributor() -> void:
	var c: Control = _dist_canvas
	c.draw_rect(Rect2(0, 0, c.size.x, c.size.y), Color(0.08, 0.09, 0.10))
	c.draw_rect(Rect2(0, 0, c.size.x, c.size.y), Color(0.24, 0.28, 0.30), false, 2.0)

	for i in range(3):
		var center := Vector2(105.0 + float(i) * 180.0, 158.0)
		var is_cur: bool = (i == _dist_current)
		var locked: bool = _dist_locked[i]
		var r: float = 68.0

		# Aro do rotor
		var ring_col: Color = Color(0.32, 0.90, 0.52) if locked else (Color(0.96, 0.72, 0.24) if is_cur else Color(0.30, 0.34, 0.36))
		c.draw_circle(center, r, Color(0.12, 0.13, 0.14))
		c.draw_arc(center, r, 0.0, TAU, 48, ring_col, 4.0 if is_cur else 2.0)

		# Zona verde alvo (lado direito: ângulo 0)
		c.draw_arc(center, r - 8.0, -_dist_zone_half, _dist_zone_half, 24, Color(0.28, 0.95, 0.45), 10.0)

		# Ponteiro giratório
		var ang: float = 0.0 if locked else _dist_angles[i]
		var tip: Vector2 = center + Vector2(cos(ang), sin(ang)) * (r - 6.0)
		var ptr_col: Color = Color(0.40, 0.98, 0.58) if absf(ang) <= _dist_zone_half else Color(0.96, 0.36, 0.26)
		c.draw_line(center, tip, ptr_col, 6.0)
		c.draw_circle(center, 10.0, ring_col)

		# Luz de status acima
		var st_col: Color = Color(0.30, 0.95, 0.48) if locked else (Color(0.96, 0.76, 0.22) if is_cur else Color(0.22, 0.24, 0.26))
		c.draw_rect(Rect2(center.x - 42, 34, 84, 20), st_col)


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
			_status_lbl.add_theme_color_override("font_color", Color(0.55, 0.95, 0.65))
	else:
		AudioManager.play_stamp_reject()
		_dist_locked = [false, false, false]
		_dist_current = 0
		_dist_lock_btn.text = "⚡ TRAVAR MÓDULO 1  (ou ESPAÇO)"
		_status_lbl.text = "✕ FORA DE SINCRONIA! Rotores reiniciados — tente de novo!"
		_status_lbl.add_theme_color_override("font_color", Color(0.98, 0.36, 0.28))


# ==============================================================================
# MINI-GAME 3: FIREWALL / SEQUÊNCIA 3x3 (Among Us — Start Reactor)
# ==============================================================================
func _setup_reactor_seq() -> void:
	_title_lbl.text = "💻 FIREWALL CENTRAL — SEQUÊNCIA 3×3"
	_max_time = 32.0 if _has_specialist else 22.0
	_time_left = _max_time
	_seq_target_len = 3 if _has_specialist else 5
	_seq_round_len = 2
	_seq_input_idx = 0
	_seq_pattern.clear()
	for i in range(_seq_target_len):
		_seq_pattern.append(_rng.randi_range(0, 8))

	_seq_buttons.clear()
	var grid_origin := Vector2(132, 22)
	var cell: float = 96.0
	var gap: float = 12.0
	for i in range(9):
		var col: int = i % 3
		var row: int = i / 3
		var pos := grid_origin + Vector2(col * (cell + gap), row * (cell + gap))
		var btn := _make_btn("%d" % (i + 1), pos, Vector2(cell, cell), Color(0.14, 0.20, 0.24), 22)
		btn.pressed.connect(_on_seq_tile_pressed.bind(i))
		_body.add_child(btn)
		_seq_buttons.append(btn)

	_play_seq_demonstration()


func _play_seq_demonstration() -> void:
	_seq_showing = true
	_seq_input_idx = 0
	_set_seq_buttons_disabled(true)
	_status_lbl.text = "OBSERVE A SEQUÊNCIA DE ACESSO (%d/%d)..." % [_seq_round_len, _seq_target_len]
	_status_lbl.add_theme_color_override("font_color", Color(0.95, 0.84, 0.42))

	await get_tree().create_timer(0.45).timeout
	for step in range(_seq_round_len):
		if not _active or _kind != "reactor_seq":
			return
		var idx: int = _seq_pattern[step]
		_highlight_seq_button(idx, Color(0.24, 0.88, 0.92))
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
	_status_lbl.text = "SUA VEZ! Repita os %d botões na ordem exata." % _seq_round_len
	_status_lbl.add_theme_color_override("font_color", Color(0.55, 0.95, 0.65))


func _on_seq_tile_pressed(idx: int) -> void:
	if not _active or _seq_showing or _kind != "reactor_seq":
		return
	if idx == _seq_pattern[_seq_input_idx]:
		_highlight_seq_button(idx, Color(0.28, 0.92, 0.48))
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
		_highlight_seq_button(idx, Color(0.96, 0.26, 0.22))
		AudioManager.play_stamp_reject()
		_status_lbl.text = "✕ SEQUÊNCIA INCORRETA! Repetindo padrão..."
		_status_lbl.add_theme_color_override("font_color", Color(0.98, 0.34, 0.26))
		_set_seq_buttons_disabled(true)
		await get_tree().create_timer(0.45).timeout
		if _active and _kind == "reactor_seq":
			_reset_seq_button(idx)
			_play_seq_demonstration()


func _highlight_seq_button(idx: int, col: Color) -> void:
	if idx < 0 or idx >= _seq_buttons.size():
		return
	var sb := StyleBoxFlat.new()
	sb.bg_color = col
	sb.border_color = col.lightened(0.35)
	sb.set_border_width_all(3)
	_seq_buttons[idx].add_theme_stylebox_override("normal", sb)
	_seq_buttons[idx].add_theme_stylebox_override("disabled", sb)


func _reset_seq_button(idx: int) -> void:
	if idx < 0 or idx >= _seq_buttons.size():
		return
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.14, 0.20, 0.24)
	sb.border_color = Color(0.28, 0.38, 0.44)
	sb.set_border_width_all(2)
	_seq_buttons[idx].add_theme_stylebox_override("normal", sb)
	_seq_buttons[idx].add_theme_stylebox_override("disabled", sb)


func _set_seq_buttons_disabled(dis: bool) -> void:
	for b: Button in _seq_buttons:
		b.disabled = dis


# ==============================================================================
# MINI-GAME 4: VÁLVULAS DE DESCONTAMINAÇÃO / PRESSÃO (Among Us / KTANE)
# ==============================================================================
func _setup_valves() -> void:
	_title_lbl.text = "☢ VÁLVULAS DE PRESSÃO & FILTRAGEM"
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
	_valve_canvas.size = Vector2(570, 316)
	_valve_canvas.draw.connect(_draw_valves)
	_body.add_child(_valve_canvas)

	var names: Array[String] = ["PRESSÃO", "FILTRO BIO", "VENTILAÇÃO"]
	for i in range(3):
		var bx: float = 42.0 + float(i) * 184.0
		var lbl := Label.new()
		lbl.position = Vector2(bx, 320)
		lbl.size = Vector2(124, 24)
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.add_theme_font_size_override("font_size", 14)
		lbl.text = names[i]
		_body.add_child(lbl)

		var btn_minus := _make_btn(" - ", Vector2(bx, 348), Vector2(58, 52), Color(0.36, 0.22, 0.20), 22)
		btn_minus.pressed.connect(func() -> void:
			_valve_vals[i] = clampf(_valve_vals[i] - 13.0, 0.0, 100.0)
			AudioManager.play_click()
		)
		_body.add_child(btn_minus)

		var btn_plus := _make_btn(" + ", Vector2(bx + 66, 348), Vector2(58, 52), Color(0.18, 0.38, 0.26), 22)
		btn_plus.pressed.connect(func() -> void:
			_valve_vals[i] = clampf(_valve_vals[i] + 13.0, 0.0, 100.0)
			AudioManager.play_click()
		)
		_body.add_child(btn_plus)

	_status_lbl.text = "Equilibre os 3 medidores na FAIXA VERDE ao mesmo tempo!"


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
		_status_lbl.add_theme_color_override("font_color", Color(0.42, 0.96, 0.56))
		if _valve_hold_time >= _valve_hold_goal:
			AudioManager.play_stamp_approve()
			_finish(true, "Pressão e filtros estabilizados! Contaminação contida.")
	else:
		_valve_hold_time = maxf(_valve_hold_time - delta * 0.8, 0.0)
		_status_lbl.text = "Ajuste [-] e [+] para manter TODOS os 3 na faixa verde!"
		_status_lbl.add_theme_color_override("font_color", Color(0.95, 0.84, 0.42))

	if _valve_canvas != null:
		_valve_canvas.queue_redraw()


func _draw_valves() -> void:
	var c: Control = _valve_canvas
	c.draw_rect(Rect2(0, 0, c.size.x, c.size.y), Color(0.08, 0.09, 0.10))
	c.draw_rect(Rect2(0, 0, c.size.x, c.size.y), Color(0.24, 0.28, 0.30), false, 2.0)

	# Barra superior de progresso de estabilização
	var hold_ratio: float = clampf(_valve_hold_time / _valve_hold_goal, 0.0, 1.0)
	c.draw_rect(Rect2(24, 14, 522, 16), Color(0.14, 0.16, 0.16))
	c.draw_rect(Rect2(24, 14, 522.0 * hold_ratio, 16), Color(0.28, 0.92, 0.48))

	for i in range(3):
		var gx: float = 76.0 + float(i) * 184.0
		var gy: float = 48.0
		var gw: float = 56.0
		var gh: float = 248.0
		c.draw_rect(Rect2(gx, gy, gw, gh), Color(0.12, 0.13, 0.14))

		# Faixa verde segura
		var safe_top: float = gy + gh * (1.0 - _valve_safe_max / 100.0)
		var safe_bot: float = gy + gh * (1.0 - _valve_safe_min / 100.0)
		c.draw_rect(Rect2(gx, safe_top, gw, safe_bot - safe_top), Color(0.18, 0.56, 0.28, 0.55))

		# Nível atual
		var val: float = _valve_vals[i]
		var in_safe: bool = val >= _valve_safe_min and val <= _valve_safe_max
		var fill_h: float = gh * (val / 100.0)
		var fill_col: Color = Color(0.32, 0.94, 0.52) if in_safe else Color(0.95, 0.36, 0.24)
		c.draw_rect(Rect2(gx + 6, gy + gh - fill_h, gw - 12, fill_h), fill_col)
		c.draw_rect(Rect2(gx, gy, gw, gh), Color(0.40, 0.44, 0.46), false, 2.0)


func _make_btn(txt: String, pos: Vector2, sz: Vector2, bg_col: Color, font_sz: int = 16) -> Button:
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
	disabled.bg_color = Color(0.13, 0.14, 0.15)
	disabled.border_color = Color(0.24, 0.25, 0.26)
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", hover)
	btn.add_theme_stylebox_override("disabled", disabled)
	return btn
