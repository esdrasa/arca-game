class_name RustyPanelBackdrop
extends Control

## Painel de Controle Skeuomórfico PS1/PS2 da Fase 1 (inspirado no Conar Model 255,
## painéis militares escovados e chapas de aço rebitadas enferrujadas):
## - Chassi de aço rebitado enferrujado + sub-placa militar de alumínio escovado
## - Fileira de LEDs tipo joia físicos piscando
## - 2 botões giratórios de alumínio (INTENSITY / GAIN) com marcações radiais
## - Mini osciloscópio CRT de fósforo verde vivo reagindo à urgência/ameaça
## - Fios elétricos expostos faiscando na lateral danificada.

var urgency: float = 0.0
var alert_active: bool = false
var _time: float = 0.0

var _steel_tex: Texture2D
var _console_tex: Texture2D
var _hazard_tex: Texture2D
var _knob_tex: Texture2D
var _led_g_on: Texture2D
var _led_g_off: Texture2D
var _led_r_on: Texture2D
var _led_r_off: Texture2D
var _led_a_on: Texture2D


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_steel_tex = SkeuoUI.tex("tex_riveted_rust_steel.png")
	_console_tex = SkeuoUI.tex("tex_brushed_console_metal.png")
	_hazard_tex = SkeuoUI.tex("tex_hazard_grunge.png")
	_knob_tex = SkeuoUI.tex("knob_rotary.png")
	_led_g_on = SkeuoUI.tex("led_green_on.png")
	_led_g_off = SkeuoUI.tex("led_green_off.png")
	_led_r_on = SkeuoUI.tex("led_red_on.png")
	_led_r_off = SkeuoUI.tex("led_red_off.png")
	_led_a_on = SkeuoUI.tex("led_amber_on.png")


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	var w: float = size.x
	var h: float = size.y

	# 1) Chapa base de aço rebitado enferrujado (textura PBR real!)
	if _steel_tex != null:
		draw_texture_rect_region(_steel_tex, Rect2(0, 0, w, h), Rect2(0, 0, w * 1.15, h * 1.15), Color(0.86, 0.84, 0.82))
	else:
		draw_rect(Rect2(0, 0, w, h), Color(0.11, 0.11, 0.10))

	# 2) Sub-placa militar de alumínio escovado na faixa dos botões de ferramentas (estilo Conar/Sennheiser!)
	var mid_rect := Rect2(10, 178, w - 20, 82)
	if _console_tex != null:
		draw_texture_rect_region(_console_tex, mid_rect, Rect2(0, 0, mid_rect.size.x, mid_rect.size.y), Color(0.56, 0.58, 0.52, 0.92))
	else:
		draw_rect(mid_rect, Color(0.16, 0.17, 0.15))
	draw_rect(mid_rect, Color(0.05, 0.05, 0.05), false, 2.0)
	draw_line(Vector2(mid_rect.position.x + 2, mid_rect.position.y + 2), Vector2(mid_rect.end.x - 2, mid_rect.position.y + 2), Color(0.75, 0.76, 0.68, 0.25), 1.5)

	# Faixa fina de alerta industrial acima dos botões pesados de embarque/porta!
	if _hazard_tex != null:
		draw_texture_rect_region(_hazard_tex, Rect2(12, 415, w - 24, 8), Rect2(0, 0, w - 24, 24), Color(0.85, 0.82, 0.76, 0.85))

	# 3) Fileira superior de LEDs físicos tipo joia (verde, âmbar, vermelho de alerta)
	for i in range(8):
		var lx: float = 16.0 + float(i) * 24.0
		var ly: float = 4.0
		var on: bool = sin(_time * (3.2 + float(i) * 1.3) + float(i)) > -0.15
		var t: Texture2D
		if alert_active or (urgency > 0.65 and i >= 5):
			t = _led_r_on if on else _led_r_off
		elif i % 3 == 0:
			t = _led_g_on if on else _led_g_off
		else:
			t = _led_a_on if on else _led_g_off
		if t != null:
			draw_texture_rect(t, Rect2(lx, ly, 16, 16), false)

	# 4) Mini Osciloscópio CRT vivo no cabeçalho superior direito (Conar Model 255!)
	var osc := Rect2(w - 196, 3, 108, 17)
	draw_rect(osc, Color(0.02, 0.07, 0.035))
	draw_rect(osc, Color(0.18, 0.20, 0.18), false, 2.0)
	var freq: float = 6.5 if alert_active else (3.0 + urgency * 5.0)
	var wave_col: Color = Color(1.0, 0.34, 0.24) if alert_active else Color(0.34, 0.98, 0.48)
	var prev_pt := Vector2(osc.position.x + 3.0, osc.position.y + osc.size.y * 0.5)
	for s in range(1, 22):
		var px: float = osc.position.x + 3.0 + float(s) * ((osc.size.x - 6.0) / 21.0)
		var py: float = osc.position.y + osc.size.y * 0.5 + sin(_time * 9.0 + float(s) * 0.45 * freq * 0.35) * (osc.size.y * 0.34)
		var pt := Vector2(px, py)
		draw_line(prev_pt, pt, wave_col, 1.6)
		prev_pt = pt

	# 5) 2 Botões giratórios de alumínio (knobs) no canto superior direito com marcação de escala
	if _knob_tex != null:
		for k_i in range(2):
			var kx: float = w - 74.0 + float(k_i) * 34.0
			var ky: float = 11.0
			var kr: float = 10.5
			draw_arc(Vector2(kx, ky), kr + 2.5, PI * 0.75, PI * 2.25, 12, Color(0.70, 0.68, 0.60, 0.45), 1.0)
			draw_texture_rect(_knob_tex, Rect2(kx - kr, ky - kr, kr * 2.0, kr * 2.0), false)

	# 6) Fios elétricos expostos grossos com sombra e faísca na borda danificada!
	var sway: float = sin(_time * 2.6) * 2.5
	# Sombra + Fio vermelho desencapado
	draw_line(Vector2(w - 5, 186), Vector2(w - 25 + sway, 218), Color(0.0, 0.0, 0.0, 0.55), 5.0)
	draw_line(Vector2(w - 7, 184), Vector2(w - 27 + sway, 216), Color(0.72, 0.16, 0.14), 3.6)
	draw_line(Vector2(w - 27 + sway, 216), Vector2(w - 13, 250), Color(0.72, 0.16, 0.14), 3.6)
	# Fio amarelo com faísca periódica
	draw_line(Vector2(w - 5, 192), Vector2(w - 20 - sway, 232), Color(0.86, 0.66, 0.16), 2.8)
	if fmod(_time, 3.1) < 0.15:
		var sp := Vector2(w - 20 - sway, 232)
		draw_circle(sp, 7.0, Color(1.0, 0.90, 0.44, 0.90))
		draw_line(sp, sp + Vector2(-11, -9), Color(1.0, 0.98, 0.78), 1.8)
		draw_line(sp, sp + Vector2(-9, 10), Color(1.0, 0.82, 0.34), 1.8)
	# Fios soltos no canto inferior esquerdo
	draw_line(Vector2(5, 420), Vector2(22 + sway, 436), Color(0.24, 0.58, 0.34), 2.8)
	draw_line(Vector2(5, 426), Vector2(16 - sway, 444), Color(0.68, 0.38, 0.18), 2.2)

	# Moldura chanfrada externa pesada
	draw_rect(Rect2(0, 0, w, h), Color(0.36, 0.26, 0.18), false, 3.0)
	draw_rect(Rect2(3, 3, w - 6, h - 6), Color(0.04, 0.04, 0.04), false, 2.0)
