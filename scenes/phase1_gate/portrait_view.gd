class_name PortraitView
extends Control

## Janela da comporta blindada estilo "The Last Elevator":
## exibe o retrato sombrio PS1/PS2 do candidato no corredor, luz fluorescente piscando,
## portas de aço deslizantes entre candidatos, varredura Geiger e carimbo suave.

var resident: ResidentData
var _portrait_tex: Texture2D = null
var _time: float = 0.0
var _geiger_flash: float = 0.0
var _door_progress: float = 0.0 # 0.0 = aberta, 1.0 = fechada
var _door_tween: Tween

var _stamp_box: Panel
var _stamp_label: Label


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	clip_contents = true
	_build_stamp_overlay()


func _build_stamp_overlay() -> void:
	_stamp_box = Panel.new()
	_stamp_box.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_stamp_box.visible = false
	add_child(_stamp_box)

	_stamp_label = Label.new()
	_stamp_label.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_stamp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stamp_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_stamp_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	_stamp_label.add_theme_font_size_override("font_size", 30)
	_stamp_box.add_child(_stamp_label)


func set_resident(r: ResidentData) -> void:
	resident = r
	_geiger_flash = 0.0
	_portrait_tex = null
	if _stamp_box != null:
		_stamp_box.visible = false
	if r != null and r.portrait_path != "" and ResourceLoader.exists(r.portrait_path):
		_portrait_tex = load(r.portrait_path) as Texture2D
	_animate_doors(0.0, 0.35)
	queue_redraw()


func close_doors() -> void:
	_animate_doors(1.0, 0.30)


func show_stamp(approved: bool) -> void:
	var col: Color = Color(0.28, 0.90, 0.48) if approved else Color(0.95, 0.28, 0.25)
	_stamp_box.position = Vector2(size.x * 0.20, size.y * 0.40)
	_stamp_box.size = Vector2(size.x * 0.60, 62.0)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.04, 0.05, 0.05, 0.92)
	sb.border_color = col
	sb.set_border_width_all(3)
	_stamp_box.add_theme_stylebox_override("panel", sb)
	_stamp_label.text = "ENTRADA LIBERADA" if approved else "PORTA SELADA"
	_stamp_label.add_theme_color_override("font_color", col)
	_stamp_box.visible = true


func trigger_geiger_scan() -> void:
	_geiger_flash = 1.0


func _animate_doors(target: float, duration: float) -> void:
	if _door_tween != null and _door_tween.is_valid():
		_door_tween.kill()
	_door_tween = create_tween()
	_door_tween.set_trans(Tween.TRANS_QUAD)
	_door_tween.set_ease(Tween.EASE_IN_OUT)
	_door_tween.tween_property(self, "_door_progress", target, duration)


func _process(delta: float) -> void:
	_time += delta
	if _geiger_flash > 0.0:
		_geiger_flash = maxf(_geiger_flash - delta * 2.0, 0.0)
	queue_redraw()


func _draw() -> void:
	var w: float = size.x
	var h: float = size.y

	# Fundo sombrio
	draw_rect(Rect2(0, 0, w, h), Color(0.05, 0.05, 0.05))

	# Retrato gerado estilo The Last Elevator com respiração sutil de câmera
	if _portrait_tex != null:
		var sway_x: float = sin(_time * 1.1) * 3.0
		var sway_y: float = cos(_time * 1.7) * 2.0
		var pad: float = 10.0
		var dest := Rect2(-pad + sway_x, -pad + sway_y, w + pad * 2.0, h + pad * 2.0)
		# Luz fluorescente piscando sutilmente
		var flicker: float = 0.94 + 0.06 * sin(_time * 17.0)
		if fmod(_time, 5.7) > 5.55:
			flicker = 0.72
		draw_texture_rect(_portrait_tex, dest, false, Color(flicker, flicker, flicker * 0.98, 1.0))
	else:
		# Fallback caso alguma textura ainda não exista
		_draw_fallback_corridor(w, h)

	# Vinheta escura industrial ao redor da visão do corredor
	draw_rect(Rect2(0, 0, w, 34), Color(0.02, 0.02, 0.02, 0.72))
	draw_rect(Rect2(0, h - 38, w, 38), Color(0.02, 0.02, 0.02, 0.75))
	draw_rect(Rect2(0, 0, 28, h), Color(0.02, 0.02, 0.02, 0.65))
	draw_rect(Rect2(w - 28, 0, 28, h), Color(0.02, 0.02, 0.02, 0.65))

	# Linhas de câmera de segurança / grão retrô sutil
	for y in range(0, int(h), 5):
		draw_line(Vector2(0, y), Vector2(w, y), Color(0.0, 0.0, 0.0, 0.09), 1.0)

	# Varredura do Contador Geiger
	if _geiger_flash > 0.0:
		var scan_y: float = (1.0 - _geiger_flash) * h
		var scan_col: Color = Color(0.42, 0.95, 0.38, 0.72)
		if resident != null and resident.radiation_msv >= 2.0:
			scan_col = Color(0.96, 0.30, 0.22, 0.80)
		draw_rect(Rect2(0, scan_y, w, 7), scan_col)
		draw_rect(Rect2(0, 0, w, h), Color(scan_col.r, scan_col.g, scan_col.b, 0.14 * _geiger_flash))

	# Portas blindadas de aço enferrujado que deslizam ao fechar/abrir
	if _door_progress > 0.01:
		var half_w: float = (w * 0.5) * _door_progress
		# Folha esquerda
		draw_rect(Rect2(0, 0, half_w, h), Color(0.14, 0.14, 0.14))
		draw_rect(Rect2(half_w - 14, 0, 14, h), Color(0.24, 0.18, 0.14))
		draw_line(Vector2(half_w, 0), Vector2(half_w, h), Color(0.04, 0.04, 0.04), 3.0)
		# Folha direita
		var rx: float = w - half_w
		draw_rect(Rect2(rx, 0, half_w, h), Color(0.14, 0.14, 0.14))
		draw_rect(Rect2(rx, 0, 14, h), Color(0.24, 0.18, 0.14))
		draw_line(Vector2(rx, 0), Vector2(rx, h), Color(0.04, 0.04, 0.04), 3.0)

	# Moldura metálica pesada da porta blindada (estilo The Last Elevator)
	var frame_col := Color(0.18, 0.17, 0.16)
	var rust_col := Color(0.32, 0.20, 0.14)
	draw_rect(Rect2(0, 0, 22, h), frame_col)
	draw_rect(Rect2(w - 22, 0, 22, h), frame_col)
	draw_rect(Rect2(0, 0, w, 24), frame_col)
	draw_rect(Rect2(20, 0, 4, h), rust_col)
	draw_rect(Rect2(w - 24, 0, 4, h), rust_col)
	# Faixa de alerta industrial amarelo/preto no batente superior
	for s in range(28):
		var stripe_col: Color = Color(0.76, 0.54, 0.12) if s % 2 == 0 else Color(0.10, 0.10, 0.10)
		draw_rect(Rect2(22 + s * 22, 18, 22, 6), stripe_col)
	# Borda externa
	draw_rect(Rect2(0, 0, w, h), Color(0.06, 0.06, 0.06), false, 4.0)


func _draw_fallback_corridor(w: float, h: float) -> void:
	draw_rect(Rect2(0, 0, w, h), Color(0.09, 0.10, 0.09))
	if resident != null:
		var cx: float = w * 0.5
		var by: float = h - 20.0
		draw_rect(Rect2(cx - 56, by - 95, 112, 95), resident.suit_color)
		draw_rect(Rect2(cx - 32, by - 165, 64, 68), resident.skin_color)
		draw_rect(Rect2(cx - 36, by - 175, 72, 22), resident.hair_color)
