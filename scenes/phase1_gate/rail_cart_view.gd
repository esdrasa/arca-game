class_name RailCartView
extends Control

## Vista panorâmica do túnel ferroviário subterrâneo que leva à Arca #04 (12 Gates).
## Mostra o carrinho blindado avançando nos trilhos de portão em portão,
## os sobreviventes aprovados andando/embarcando no vagão e a arrancada final até a Arca.

var total_gates: int = 12
var current_gate: int = 0
var urgency: float = 0.0

var _cart_x: float = 80.0
var _wheel_angle: float = 0.0
var _is_moving: bool = false
var _time: float = 0.0

var _boarded: Array[ResidentData] = []
var _rejected_gates: Array[int] = []
var _approved_gates: Array[int] = []

# Personagem aguardando ou correndo para embarcar no portão atual
var _waiting_resident: ResidentData = null
var _boarding_active: bool = false
var _boarding_t: float = 0.0
var _ark_dash_active: bool = false

var _tween: Tween


func _ready() -> void:
	clip_contents = true


func reset_track(p_total_gates: int) -> void:
	total_gates = maxi(p_total_gates, 1)
	current_gate = 0
	_boarded.clear()
	_rejected_gates.clear()
	_approved_gates.clear()
	_waiting_resident = null
	_boarding_active = false
	_ark_dash_active = false
	_cart_x = _gate_x(0)
	queue_redraw()


func set_current_gate(gate_idx: int, resident: ResidentData) -> void:
	current_gate = gate_idx
	_waiting_resident = resident
	_boarding_active = false
	_move_cart_to(_gate_x(gate_idx), 0.45)


func animate_board_and_advance(resident: ResidentData, next_gate_idx: int) -> void:
	_approved_gates.append(current_gate)
	_boarding_active = true
	_boarding_t = 0.0
	var tw := create_tween()
	tw.tween_property(self, "_boarding_t", 1.0, 0.36)
	await tw.finished
	_boarding_active = false
	_waiting_resident = null
	if not _boarded.has(resident):
		_boarded.append(resident)
	if next_gate_idx < total_gates:
		_move_cart_to(_gate_x(next_gate_idx), 0.42)


func animate_reject_and_advance(next_gate_idx: int) -> void:
	_rejected_gates.append(current_gate)
	_waiting_resident = null
	if next_gate_idx < total_gates:
		_move_cart_to(_gate_x(next_gate_idx), 0.40)


func animate_final_dash_into_ark() -> void:
	_ark_dash_active = true
	_waiting_resident = null
	_move_cart_to(size.x - 74.0, 0.75)


func _move_cart_to(target_x: float, duration: float) -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_is_moving = true
	AudioManager.play_rail_move()
	_tween = create_tween()
	_tween.set_trans(Tween.TRANS_CUBIC)
	_tween.set_ease(Tween.EASE_IN_OUT)
	_tween.tween_property(self, "_cart_x", target_x, duration)
	_tween.finished.connect(func() -> void:
		_is_moving = false
	)


func _gate_x(idx: int) -> float:
	var left_pad: float = 54.0
	var right_limit: float = maxf(size.x - 160.0, 400.0)
	var step: float = (right_limit - left_pad) / maxf(float(total_gates - 1), 1.0)
	return left_pad + float(clampi(idx, 0, total_gates - 1)) * step


func _process(delta: float) -> void:
	_time += delta
	if _is_moving:
		_wheel_angle += delta * 18.0
	queue_redraw()


func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	var track_y: float = h - 22.0
	var font: Font = ThemeDB.fallback_font

	# Fundo do túnel subterrâneo
	draw_rect(Rect2(0, 0, w, h), Color(0.055, 0.06, 0.065))
	draw_rect(Rect2(0, 0, w, 16), Color(0.11, 0.11, 0.12))
	draw_rect(Rect2(0, track_y + 4, w, h - track_y), Color(0.09, 0.085, 0.08))

	# Onda de choque / brilho quente vindo da esquerda conforme urgência aumenta!
	if urgency > 0.25:
		var glow_w: float = w * (urgency * 0.45)
		draw_rect(Rect2(0, 16, glow_w, track_y - 16), Color(0.95, 0.30, 0.14, (urgency - 0.25) * 0.22))

	# Portões G01..G12 ao longo da parede do túnel
	for i in range(total_gates):
		var gx: float = _gate_x(i)
		var gate_col: Color = Color(0.16, 0.17, 0.18)
		var led_col: Color = Color(0.45, 0.48, 0.48)
		if _approved_gates.has(i):
			led_col = Color(0.30, 0.92, 0.48)
		elif _rejected_gates.has(i):
			led_col = Color(0.94, 0.26, 0.24)
			gate_col = Color(0.18, 0.11, 0.11)
		elif i == current_gate:
			led_col = Color(0.98, 0.72, 0.22)
			gate_col = Color(0.22, 0.21, 0.18)

		draw_rect(Rect2(gx - 18, 26, 36, track_y - 30), gate_col)
		draw_rect(Rect2(gx - 18, 26, 36, track_y - 30), led_col.darkened(0.35), false, 1.5)
		draw_rect(Rect2(gx - 12, 19, 24, 6), led_col)
		draw_string(font, Vector2(gx - 13, 40), "G%02d" % (i + 1), HORIZONTAL_ALIGNMENT_CENTER, 26, 9, Color(0.86, 0.86, 0.84))

	# Entrada blindada da ARCA #04 no final direito do trilho!
	var ark_x: float = w - 116.0
	draw_rect(Rect2(ark_x, 14, 108, track_y - 14), Color(0.18, 0.20, 0.21))
	draw_rect(Rect2(ark_x, 14, 108, track_y - 14), Color(0.86, 0.64, 0.18), false, 2.5)
	draw_rect(Rect2(ark_x + 12, 34, 84, track_y - 36), Color(0.06, 0.08, 0.09))
	draw_string(font, Vector2(ark_x + 8, 29), "ARCA #04", HORIZONTAL_ALIGNMENT_CENTER, 92, 11, Color(0.96, 0.78, 0.26))

	# Trilhos e dormentes
	for sx in range(8, int(w), 18):
		draw_rect(Rect2(sx, track_y + 2, 7, 5), Color(0.24, 0.20, 0.16))
	draw_line(Vector2(0, track_y), Vector2(w, track_y), Color(0.56, 0.58, 0.60), 3.0)
	draw_line(Vector2(0, track_y + 4), Vector2(w, track_y + 4), Color(0.34, 0.36, 0.38), 2.0)

	# Personagem aguardando no Gate ou correndo para embarcar no carrinho!
	if _waiting_resident != null:
		var start_pos := Vector2(_gate_x(current_gate), track_y - 24.0)
		var end_pos := Vector2(_cart_x, track_y - 14.0)
		var pos: Vector2 = start_pos.lerp(end_pos, _boarding_t) if _boarding_active else start_pos
		var walk_phase: float = _time * 16.0 if _boarding_active else _time * 3.0
		_draw_mini_person(_waiting_resident, pos, _boarding_active, walk_phase)

	# Farol dianteiro do Carrinho Blindado
	draw_colored_polygon(
		PackedVector2Array([
			Vector2(_cart_x + 48, track_y - 24),
			Vector2(_cart_x + 150, track_y - 44),
			Vector2(_cart_x + 150, track_y - 4),
			Vector2(_cart_x + 48, track_y - 14)
		]),
		Color(0.98, 0.88, 0.52, 0.16)
	)

	# Corpo do Carrinho Blindado (Vagonete da Arca #04)
	var cart_rect := Rect2(_cart_x - 48, track_y - 34, 96, 26)
	draw_rect(cart_rect, Color(0.24, 0.27, 0.28))
	draw_rect(Rect2(_cart_x - 48, track_y - 16, 96, 8), Color(0.76, 0.54, 0.16))
	draw_rect(cart_rect, Color(0.46, 0.50, 0.52), false, 2.0)

	# Passageiros já aprovados andando dentro do carrinho!
	for idx in range(_boarded.size()):
		var pr: ResidentData = _boarded[idx]
		var px: float = _cart_x - 36.0 + float(idx) * 14.5
		var py: float = track_y - 34.0
		_draw_mini_person(pr, Vector2(px, py), false, _time * 2.0 + float(idx))

	# Rodas + faíscas nos trilhos quando em movimento
	for wx in [_cart_x - 30.0, _cart_x + 30.0]:
		draw_circle(Vector2(wx, track_y - 3.0), 7.0, Color(0.14, 0.15, 0.16))
		draw_arc(Vector2(wx, track_y - 3.0), 7.0, 0.0, TAU, 16, Color(0.62, 0.64, 0.66), 2.0)
		var spoke := Vector2(cos(_wheel_angle), sin(_wheel_angle)) * 5.0
		draw_line(Vector2(wx, track_y - 3.0) - spoke, Vector2(wx, track_y - 3.0) + spoke, Color(0.85, 0.68, 0.25), 1.5)
		if _is_moving:
			draw_rect(Rect2(wx - 10 - fmod(_time * 40.0, 14.0), track_y - 1, 4, 2), Color(0.98, 0.78, 0.28))

	# Borda geral do componente de trilho
	draw_rect(Rect2(0, 0, w, h), Color(0.32, 0.26, 0.20), false, 2.0)


func _draw_mini_person(r: ResidentData, feet_pos: Vector2, running: bool, phase: float) -> void:
	var bob: float = absf(sin(phase)) * (-3.0 if running else -0.8)
	var stride: float = sin(phase) * 3.0 if running else 0.0
	var x: float = feet_pos.x
	var y: float = feet_pos.y + bob
	# Pernas
	draw_rect(Rect2(x - 3 + stride * 0.5, y - 6, 2.5, 6), r.suit_color.darkened(0.3))
	draw_rect(Rect2(x + 0.5 - stride * 0.5, y - 6, 2.5, 6), r.suit_color.darkened(0.3))
	# Corpo
	draw_rect(Rect2(x - 4, y - 14, 8, 8), r.suit_color)
	# Cabeça
	draw_rect(Rect2(x - 3, y - 20, 6, 6), r.skin_color)
	draw_rect(Rect2(x - 3, y - 21, 6, 2), r.hair_color)
	# Se for pai e filha/filho, desenha a criança junto!
	if r.is_pair:
		draw_rect(Rect2(x + 5, y - 9, 5, 6), Color(0.62, 0.44, 0.48))
		draw_rect(Rect2(x + 5.5, y - 13, 4, 4), Color(0.90, 0.84, 0.80))
