class_name RailCartView
extends Control

## Faixa panorâmica do túnel ferroviário subterrâneo em estilo PS1/PS2 GRUNGE:
## - Concreto úmido texturizado (tex_bunker_concrete), chapas rebitadas (tex_riveted_rust_steel)
##   e faixas de perigo rachadas (tex_hazard_grunge) com rolagem parallax
## - 36 Estações (E01..E36) e Vagão Blindado Único exibindo até 8 passageiros embarcados!

const DITHER_SHADER_PATH: String = "res://shaders/dither_retro.gdshader"
const STATION_SPACING: float = 118.0
const FIRST_STATION_X: float = 110.0

var total_gates: int = 36
var current_gate: int = 0
var urgency: float = 0.0

var _cart_x: float = FIRST_STATION_X
var _camera_x: float = 0.0
var _wheel_angle: float = 0.0
var _is_moving: bool = false
var _time: float = 0.0

var _boarded: Array[ResidentData] = []
var _rejected_gates: Array[int] = []
var _approved_gates: Array[int] = []

var _waiting_resident: ResidentData = null
var _boarding_active: bool = false
var _boarding_t: float = 0.0
var _ark_dash_active: bool = false

var _concrete_tex: Texture2D
var _steel_tex: Texture2D
var _hazard_tex: Texture2D

var _tween: Tween
var _vp_container: SubViewportContainer
var _viewport: SubViewport
var _canvas: Control
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	clip_contents = true
	_concrete_tex = SkeuoUI.tex("tex_bunker_concrete.png")
	_steel_tex = SkeuoUI.tex("tex_riveted_rust_steel.png")
	_hazard_tex = SkeuoUI.tex("tex_hazard_grunge.png")
	_build_grunge_viewport()


func _build_grunge_viewport() -> void:
	_vp_container = SubViewportContainer.new()
	_vp_container.set_anchors_preset(Control.PRESET_FULL_RECT)
	_vp_container.stretch = true
	if ResourceLoader.exists(DITHER_SHADER_PATH):
		var sh := load(DITHER_SHADER_PATH) as Shader
		if sh != null:
			var sm := ShaderMaterial.new()
			sm.shader = sh
			sm.set_shader_parameter("dither_strength", 0.085)
			sm.set_shader_parameter("color_levels", 14.0)
			sm.set_shader_parameter("pixel_scale", 1.75)
			sm.set_shader_parameter("grain_strength", 0.05)
			sm.set_shader_parameter("vignette_strength", 0.36)
			_vp_container.material = sm
	add_child(_vp_container)

	_viewport = SubViewport.new()
	_viewport.size = Vector2i(1244, 112)
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_vp_container.add_child(_viewport)

	_canvas = Control.new()
	_canvas.size = Vector2(1244, 112)
	_canvas.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_canvas.draw.connect(_draw_grunge_tunnel)
	_viewport.add_child(_canvas)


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
	_camera_x = 0.0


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
	tw.tween_property(self, "_boarding_t", 1.0, 0.34)
	await tw.finished
	_boarding_active = false
	_waiting_resident = null
	if not _boarded.has(resident):
		_boarded.append(resident)
	if next_gate_idx < total_gates:
		_move_cart_to(_gate_x(next_gate_idx), 0.48)


func animate_reject_and_advance(next_gate_idx: int) -> void:
	_rejected_gates.append(current_gate)
	_waiting_resident = null
	if next_gate_idx < total_gates:
		_move_cart_to(_gate_x(next_gate_idx), 0.46)


func animate_final_dash_into_ark() -> void:
	_ark_dash_active = true
	_waiting_resident = null
	_move_cart_to(_ark_world_x() + 56.0, 0.80)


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
	return FIRST_STATION_X + float(clampi(idx, 0, total_gates - 1)) * STATION_SPACING


func _ark_world_x() -> float:
	return FIRST_STATION_X + float(total_gates) * STATION_SPACING + 40.0


func _process(delta: float) -> void:
	_time += delta
	if _viewport != null and _viewport.size != Vector2i(size):
		var sz := Vector2i(maxi(int(size.x), 64), maxi(int(size.y), 48))
		_viewport.size = sz
		_canvas.size = Vector2(sz)

	if _is_moving:
		_wheel_angle += delta * 22.0

	var max_cam: float = maxf(_ark_world_x() + 180.0 - size.x, 0.0)
	var desired_cam: float = clampf(_cart_x - size.x * 0.34, 0.0, max_cam)
	_camera_x = lerpf(_camera_x, desired_cam, clampf(delta * 7.5, 0.0, 1.0))

	if _canvas != null:
		_canvas.queue_redraw()


func _draw_grunge_tunnel() -> void:
	var c: Control = _canvas
	var w: float = c.size.x
	var h: float = c.size.y
	var track_y: float = h - 20.0
	var font: Font = ThemeDB.fallback_font

	# 1) Parede real de concreto úmido subterrâneo deslizando com parallax!
	c.draw_rect(Rect2(0, 0, w, h), Color(0.04, 0.04, 0.04))
	if _concrete_tex != null:
		var par_x: float = fmod(_camera_x * 0.65, 256.0)
		var x_cursor: float = -par_x
		while x_cursor < w:
			c.draw_texture_rect_region(_concrete_tex, Rect2(x_cursor, 12, 256, track_y - 12), Rect2(0, 0, 256, (track_y - 12) * 1.6), Color(0.55, 0.54, 0.50))
			x_cursor += 256.0
	else:
		c.draw_rect(Rect2(0, 12, w, track_y - 12), Color(0.075, 0.072, 0.065))

	# Teto metálico + tubulações enferrujadas
	if _steel_tex != null:
		c.draw_texture_rect_region(_steel_tex, Rect2(0, 0, w, 14), Rect2(0, 0, w, 28), Color(0.65, 0.62, 0.58))
	else:
		c.draw_rect(Rect2(0, 0, w, 14), Color(0.09, 0.085, 0.078))

	# Pilares, lâmpadas piscando e cabos em coordenadas de mundo
	var first_col: int = int(floor(_camera_x / 58.0)) - 1
	var last_col: int = int(ceil((_camera_x + w) / 58.0)) + 1
	for col_i in range(first_col, last_col):
		var px: float = float(col_i) * 58.0 - _camera_x
		c.draw_rect(Rect2(px, 12, 10, track_y - 12), Color(0.045, 0.042, 0.04, 0.85))
		c.draw_rect(Rect2(px + 10, 14, 4, 24 + (absi(col_i) * 19) % 42), Color(0.20, 0.09, 0.05, 0.55))
		if col_i % 3 == 0:
			var lx: float = px + 26.0
			var flick: float = 0.65 + 0.35 * sin(_time * (5.0 + float(absi(col_i) % 5) * 1.6))
			if fmod(_time + float(absi(col_i)) * 0.7, 4.5) < 0.12:
				flick = 0.15
			c.draw_colored_polygon(
				PackedVector2Array([Vector2(lx - 8, 16), Vector2(lx + 8, 16), Vector2(lx + 54, track_y), Vector2(lx - 54, track_y)]),
				Color(0.88, 0.62, 0.24, 0.10 * flick)
			)
			c.draw_rect(Rect2(lx - 6, 14, 12, 4), Color(0.98, 0.76, 0.36, 0.88 * flick))

	c.draw_rect(Rect2(0, 12, w, 4), Color(0.20, 0.13, 0.09))
	c.draw_rect(Rect2(0, 18, w, 2), Color(0.14, 0.12, 0.10))

	if urgency > 0.18:
		var fire_w: float = w * clampf(urgency * 0.48, 0.0, 0.54)
		c.draw_rect(Rect2(0, 0, fire_w, h), Color(0.76, 0.20, 0.08, (urgency - 0.18) * 0.30))

	# 2) Estações blindadas (E01..E36) com portas de aço texturizadas
	for i in range(total_gates):
		var gx: float = _gate_x(i) - _camera_x
		if gx < -45.0 or gx > w + 45.0:
			continue
		var door_tint := Color(0.68, 0.66, 0.62)
		var trim_col := Color(0.32, 0.24, 0.18)
		var lamp_col := Color(0.36, 0.34, 0.30)

		if _approved_gates.has(i):
			lamp_col = Color(0.32, 0.84, 0.44)
			door_tint = Color(0.54, 0.74, 0.58)
		elif _rejected_gates.has(i):
			lamp_col = Color(0.88, 0.22, 0.16)
			door_tint = Color(0.74, 0.42, 0.40)
		elif i == current_gate:
			var p: float = 0.6 + 0.4 * sin(_time * 7.0)
			lamp_col = Color(0.98, 0.68, 0.18, p)
			door_tint = Color(0.92, 0.86, 0.72)
			trim_col = Color(0.64, 0.46, 0.22)

		var d_rect := Rect2(gx - 20, 28, 40, track_y - 30)
		c.draw_rect(Rect2(gx - 23, 25, 46, track_y - 27), Color(0.03, 0.03, 0.03))
		if _steel_tex != null:
			c.draw_texture_rect_region(_steel_tex, d_rect, Rect2(0, 0, 128, 160), door_tint)
		else:
			c.draw_rect(d_rect, Color(0.14, 0.14, 0.13))
		c.draw_rect(d_rect, trim_col, false, 1.5)
		c.draw_rect(Rect2(gx - 9, 21, 18, 5), lamp_col)
		c.draw_string(font, Vector2(gx - 14, 41), "E%02d" % (i + 1), HORIZONTAL_ALIGNMENT_CENTER, 28, 9, Color(0.92, 0.88, 0.76))

	# 3) Comporta blindada da ARCA RESERVA #04 no fim dos trilhos!
	var ark_sx: float = _ark_world_x() - _camera_x
	if ark_sx < w + 130.0:
		var ark_r := Rect2(ark_sx, 12, 134, track_y - 12)
		if _steel_tex != null:
			c.draw_texture_rect_region(_steel_tex, ark_r, Rect2(0, 0, 256, 180), Color(0.86, 0.84, 0.80))
		else:
			c.draw_rect(ark_r, Color(0.14, 0.15, 0.15))
		c.draw_rect(Rect2(ark_sx + 12, 34, 110, track_y - 34), Color(0.03, 0.04, 0.04))
		if _hazard_tex != null:
			c.draw_texture_rect_region(_hazard_tex, Rect2(ark_sx + 4, 26, 126, 7), Rect2(0, 0, 160, 24), Color.WHITE)
		c.draw_rect(ark_r, Color(0.42, 0.32, 0.20), false, 2.5)
		c.draw_string(font, Vector2(ark_sx + 6, 24), "ARCA #04", HORIZONTAL_ALIGNMENT_CENTER, 122, 11, Color(0.96, 0.78, 0.30))

	# 4) Trilhos e dormentes deslizantes
	c.draw_rect(Rect2(0, track_y + 2, w, h - track_y), Color(0.05, 0.045, 0.04))
	var sleeper_off: float = fmod(_camera_x, 16.0)
	for sx in range(-16, int(w) + 16, 16):
		c.draw_rect(Rect2(float(sx) - sleeper_off, track_y + 2, 7, 6), Color(0.18, 0.13, 0.09))
	c.draw_line(Vector2(0, track_y), Vector2(w, track_y), Color(0.48, 0.42, 0.38), 3.0)
	c.draw_line(Vector2(0, track_y + 4), Vector2(w, track_y + 4), Color(0.24, 0.18, 0.14), 2.0)

	# 5) Personagem na estação correndo para embarcar
	var cart_sx: float = _cart_x - _camera_x
	if _waiting_resident != null:
		var start_pos := Vector2(_gate_x(current_gate) - _camera_x, track_y - 22.0)
		var end_pos := Vector2(cart_sx, track_y - 12.0)
		var pos: Vector2 = start_pos.lerp(end_pos, _boarding_t) if _boarding_active else start_pos
		var walk_phase: float = _time * 16.0 if _boarding_active else _time * 3.0
		_draw_grunge_mini_person(c, _waiting_resident, pos, _boarding_active, walk_phase)

	# 6) Farol âmbar do vagão
	c.draw_colored_polygon(
		PackedVector2Array([
			Vector2(cart_sx + 68, track_y - 28),
			Vector2(cart_sx + 210, track_y - 54),
			Vector2(cart_sx + 210, track_y - 2),
			Vector2(cart_sx + 68, track_y - 12)
		]),
		Color(0.96, 0.76, 0.34, 0.16)
	)

	if _is_moving:
		for sm in range(4):
			var puff_x: float = cart_sx - 72.0 - float(sm) * 16.0 - fmod(_time * 42.0, 14.0)
			var puff_y: float = track_y - 34.0 - float(sm) * 5.0
			c.draw_circle(Vector2(puff_x, puff_y), 7.0 + float(sm) * 2.5, Color(0.30, 0.28, 0.26, 0.36 - float(sm) * 0.07))

	# 7) Vagão Blindado Único Danificado com chapa texturizada + faixa vermelha/creme das French Doors!
	var cart_y_bob: float = sin(_time * 28.0) * 1.2 if _is_moving else 0.0
	var cart_rect := Rect2(cart_sx - 68, track_y - 38 + cart_y_bob, 136, 30)
	if _steel_tex != null:
		c.draw_texture_rect_region(_steel_tex, cart_rect, Rect2(0, 0, 200, 60), Color(0.76, 0.74, 0.70))
	else:
		c.draw_rect(cart_rect, Color(0.16, 0.15, 0.14))
	c.draw_rect(Rect2(cart_sx - 64, track_y - 24 + cart_y_bob, 128, 13), Color(0.42, 0.11, 0.10, 0.88))
	c.draw_rect(Rect2(cart_sx - 64, track_y - 27 + cart_y_bob, 128, 4), Color(0.66, 0.60, 0.50, 0.90))
	if sin(_time * 13.0) > 0.55:
		c.draw_rect(Rect2(cart_sx - 68, track_y - 34 + cart_y_bob, 5, 5), Color(1.0, 0.76, 0.26))
	c.draw_rect(Rect2(cart_sx + 64, track_y - 32 + cart_y_bob, 6, 22), Color(0.28, 0.26, 0.24))
	c.draw_rect(Rect2(cart_sx + 67, track_y - 26 + cart_y_bob, 4, 8), Color(1.0, 0.84, 0.40))
	c.draw_rect(cart_rect, Color(0.38, 0.30, 0.24), false, 2.0)

	# Até 8 passageiros embarcados visíveis no vagão!
	for idx in range(_boarded.size()):
		var pr: ResidentData = _boarded[idx]
		var px: float = cart_sx - 50.0 + float(idx) * 14.0
		var py: float = track_y - 36.0 + cart_y_bob
		_draw_grunge_mini_person(c, pr, Vector2(px, py), false, _time * 2.0 + float(idx))

	# Rodas + faíscas nos trilhos
	for wx in [cart_sx - 46.0, cart_sx, cart_sx + 46.0]:
		c.draw_circle(Vector2(wx, track_y - 3.0), 7.0, Color(0.10, 0.10, 0.10))
		c.draw_arc(Vector2(wx, track_y - 3.0), 7.0, 0.0, TAU, 16, Color(0.48, 0.42, 0.38), 2.0)
		var spoke := Vector2(cos(_wheel_angle), sin(_wheel_angle)) * 5.0
		c.draw_line(Vector2(wx, track_y - 3.0) - spoke, Vector2(wx, track_y - 3.0) + spoke, Color(0.78, 0.58, 0.24), 1.5)
		if _is_moving:
			for sp in range(2):
				var spx: float = wx - 8.0 - fmod(_time * (55.0 + float(sp) * 18.0), 20.0)
				c.draw_rect(Rect2(spx, track_y - 1.0 - float(sp) * 2.0, 4, 2), Color(0.98, 0.72, 0.24))

	for a in range(24):
		var ax: float = fmod(float(a) * 61.0 + _time * (22.0 + urgency * 60.0), w)
		var ay: float = fmod(float(a) * 29.0 + _time * (14.0 + urgency * 24.0), h)
		c.draw_rect(Rect2(ax, ay, 2, 2), Color(0.76, 0.70, 0.60, 0.25 + urgency * 0.30))

	# Barra de progresso metálica no canto superior direito
	var prog_w: float = 166.0
	var prog_x: float = w - prog_w - 14.0
	c.draw_rect(Rect2(prog_x, 4, prog_w, 8), Color(0.06, 0.06, 0.06, 0.92))
	var fill_r: float = clampf(float(current_gate + 1) / float(total_gates), 0.0, 1.0)
	c.draw_rect(Rect2(prog_x, 4, prog_w * fill_r, 8), Color(0.92, 0.62, 0.18))
	c.draw_rect(Rect2(prog_x, 4, prog_w, 8), Color(0.38, 0.32, 0.26), false, 1.0)
	c.draw_rect(Rect2(0, 0, w, h), Color(0.28, 0.20, 0.15), false, 3.0)


func _draw_grunge_mini_person(c: Control, r: ResidentData, feet_pos: Vector2, running: bool, phase: float) -> void:
	var bob: float = absf(sin(phase)) * (-3.0 if running else -0.8)
	var stride: float = sin(phase) * 3.0 if running else 0.0
	var x: float = feet_pos.x
	var y: float = feet_pos.y + bob
	var dark_suit: Color = r.suit_color.darkened(0.25)
	c.draw_rect(Rect2(x - 2.5 + stride * 0.5, y - 5, 2.0, 5), dark_suit.darkened(0.3))
	c.draw_rect(Rect2(x + 0.5 - stride * 0.5, y - 5, 2.0, 5), dark_suit.darkened(0.3))
	c.draw_rect(Rect2(x - 3.5, y - 12, 7, 7), dark_suit)
	c.draw_rect(Rect2(x - 2.5, y - 17, 5, 5), r.skin_color.darkened(0.15))
	c.draw_rect(Rect2(x - 2.5, y - 18, 5, 2), r.hair_color)
	if r.is_pair:
		c.draw_rect(Rect2(x + 4, y - 8, 4, 5), Color(0.46, 0.34, 0.38))
		c.draw_rect(Rect2(x + 4.5, y - 11, 3, 3), Color(0.80, 0.74, 0.70))
