class_name RustyPanelBackdrop
extends Control

## Fundo do painel de controle da Fase 1 em estilo metal enferrujado pós-apocalíptico:
## chapas rebitadas, manchas de ferrugem, fios elétricos expostos faiscando,
## LEDs nucleares piscando e scanlines de fósforo verde sobre os displays.

var urgency: float = 0.0
var alert_active: bool = false
var _time: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	var w: float = size.x
	var h: float = size.y

	# Chapa metálica base corroída
	draw_rect(Rect2(0, 0, w, h), Color(0.09, 0.095, 0.09))
	# Divisão de chapas aparafusadas
	draw_line(Vector2(0, 188), Vector2(w, 188), Color(0.04, 0.04, 0.04), 3.0)
	draw_line(Vector2(0, 191), Vector2(w, 191), Color(0.20, 0.17, 0.14), 1.0)
	draw_line(Vector2(0, 426), Vector2(w, 426), Color(0.04, 0.04, 0.04), 3.0)

	# Manchas de ferrugem e sujeira nos cantos e bordas
	var rust := Color(0.28, 0.13, 0.08, 0.52)
	var grime := Color(0.04, 0.04, 0.04, 0.55)
	draw_rect(Rect2(0, 0, 74, 24), rust)
	draw_rect(Rect2(w - 88, 0, 88, 28), rust)
	draw_rect(Rect2(0, h - 40, 120, 40), rust)
	draw_rect(Rect2(w - 94, h - 52, 94, 52), rust)
	draw_rect(Rect2(8, 180, 140, 18), grime)
	draw_rect(Rect2(w - 160, 418, 154, 18), grime)

	# Rebites metálicos ao redor das chapas
	for rx in [10.0, w - 10.0]:
		for ry in [12.0, 95.0, 178.0, 204.0, 315.0, 414.0, 442.0, h - 12.0]:
			draw_circle(Vector2(rx, ry), 3.5, Color(0.24, 0.21, 0.18))
			draw_circle(Vector2(rx - 1.0, ry - 1.0), 1.2, Color(0.42, 0.36, 0.30))

	# Fileira de LEDs nucleares piscando no topo do painel!
	for i in range(9):
		var lx: float = 28.0 + float(i) * 22.0
		var ly: float = 10.0
		var on: bool = sin(_time * (3.5 + float(i) * 1.4) + float(i)) > -0.15
		var col: Color
		if alert_active or (urgency > 0.65 and i >= 6):
			col = Color(0.98, 0.22, 0.16) if on else Color(0.24, 0.06, 0.06)
		elif i % 3 == 0:
			col = Color(0.28, 0.96, 0.44) if on else Color(0.07, 0.22, 0.10)
		else:
			col = Color(0.95, 0.68, 0.18) if on else Color(0.24, 0.16, 0.06)
		draw_circle(Vector2(lx, ly), 4.0, col)
		if on:
			draw_circle(Vector2(lx, ly), 8.0, Color(col.r, col.g, col.b, 0.22))

	# Fios elétricos expostos saindo do painel danificado na borda direita e inferior!
	var sway: float = sin(_time * 2.6) * 2.5
	# Fio vermelho solto
	draw_line(Vector2(w - 8, 194), Vector2(w - 28 + sway, 226), Color(0.68, 0.16, 0.14), 3.0)
	draw_line(Vector2(w - 28 + sway, 226), Vector2(w - 14, 260), Color(0.68, 0.16, 0.14), 3.0)
	# Fio amarelo desencapado com faísca periódica!
	draw_line(Vector2(w - 6, 200), Vector2(w - 22 - sway, 238), Color(0.84, 0.66, 0.18), 2.5)
	if fmod(_time, 3.4) < 0.14:
		var spark_pt := Vector2(w - 22 - sway, 238)
		draw_circle(spark_pt, 6.0, Color(0.98, 0.88, 0.42, 0.85))
		draw_line(spark_pt, spark_pt + Vector2(-10, -8), Color(1.0, 0.96, 0.72), 1.5)
		draw_line(spark_pt, spark_pt + Vector2(-8, 10), Color(1.0, 0.82, 0.36), 1.5)
	# Fio verde/cobre exposto no canto inferior esquerdo do console
	draw_line(Vector2(6, 428), Vector2(24 + sway, 444), Color(0.24, 0.56, 0.32), 2.5)
	draw_line(Vector2(6, 434), Vector2(18 - sway, 452), Color(0.64, 0.38, 0.20), 2.0)

	# Moldura chanfrada externa enferrujada
	draw_rect(Rect2(0, 0, w, h), Color(0.32, 0.22, 0.15), false, 3.0)
	draw_rect(Rect2(3, 3, w - 6, h - 6), Color(0.05, 0.05, 0.05), false, 2.0)
