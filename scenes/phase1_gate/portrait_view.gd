class_name PortraitView
extends Control

## Renderiza o personagem em pixel art (Nearest) na cabine, com carimbo de texto suave (Linear).

var resident: ResidentData
var _time: float = 0.0
var _geiger_flash: float = 0.0

var _stamp_box: Panel
var _stamp_label: Label


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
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
	_stamp_label.add_theme_font_size_override("font_size", 28)
	_stamp_box.add_child(_stamp_label)


func set_resident(r: ResidentData) -> void:
	resident = r
	_geiger_flash = 0.0
	if _stamp_box != null:
		_stamp_box.visible = false
	queue_redraw()


func show_stamp(approved: bool) -> void:
	var col: Color = Color(0.25, 0.90, 0.45) if approved else Color(0.95, 0.28, 0.28)
	_stamp_box.position = Vector2(size.x * 0.18, size.y * 0.38)
	_stamp_box.size = Vector2(size.x * 0.64, 58.0)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.06, 0.07, 0.90)
	sb.border_color = col
	sb.set_border_width_all(3)
	_stamp_box.add_theme_stylebox_override("panel", sb)
	_stamp_label.text = "APROVADO" if approved else "BARRADO"
	_stamp_label.add_theme_color_override("font_color", col)
	_stamp_box.visible = true


func trigger_geiger_scan() -> void:
	_geiger_flash = 1.0


func _process(delta: float) -> void:
	_time += delta
	if _geiger_flash > 0.0:
		_geiger_flash = maxf(_geiger_flash - delta * 2.2, 0.0)
	queue_redraw()


func _draw() -> void:
	var w: float = size.x
	var h: float = size.y

	# Fundo da cabine externa
	draw_rect(Rect2(0, 0, w, h), Color(0.10, 0.12, 0.11))
	draw_rect(Rect2(0, 0, w, h * 0.46), Color(0.23, 0.20, 0.14))
	draw_rect(Rect2(0, h * 0.34, w, h * 0.16), Color(0.18, 0.16, 0.12))

	# Silhueta de ruínas/torres ao fundo
	draw_rect(Rect2(24, 68, 46, 90), Color(0.13, 0.13, 0.12))
	draw_rect(Rect2(82, 46, 36, 112), Color(0.12, 0.12, 0.11))
	draw_rect(Rect2(390, 56, 56, 102), Color(0.13, 0.13, 0.12))
	draw_rect(Rect2(458, 76, 38, 82), Color(0.12, 0.12, 0.11))

	# Luz de emergência piscando
	var siren_glow: float = 0.35 + 0.35 * sin(_time * 4.5)
	draw_rect(Rect2(w - 34, 14, 20, 12), Color(0.95, 0.25, 0.20, siren_glow))
	draw_rect(Rect2(w - 34, 14, 20, 12), Color(0.45, 0.15, 0.14), false, 2.0)

	if resident != null:
		var bob: float = floor(sin(_time * 2.4) * 3.0)
		var cx: float = floor(w * 0.5)
		var base_y: float = floor(h - 18.0 + bob)
		var px: float = 10.0 # Personagem em pixel art nítido

		# Sombra
		draw_rect(Rect2(cx - 7.5 * px, base_y - 9.2 * px, 15 * px, 9.2 * px), Color(0.0, 0.0, 0.0, 0.22))

		# Ombros / Traje
		draw_rect(Rect2(cx - 7 * px, base_y - 9 * px, 14 * px, 9 * px), resident.suit_color)
		draw_rect(Rect2(cx - 7 * px, base_y - 9 * px, 2 * px, 9 * px), resident.suit_color.darkened(0.18))
		draw_rect(Rect2(cx + 5 * px, base_y - 9 * px, 2 * px, 9 * px), resident.suit_color.darkened(0.18))
		draw_rect(Rect2(cx - 2 * px, base_y - 9 * px, 4 * px, 4.5 * px), resident.accent_color)
		draw_rect(Rect2(cx - 1 * px, base_y - 4.5 * px, 2 * px, 3 * px), resident.accent_color.darkened(0.15))

		# Pescoço
		draw_rect(Rect2(cx - 2 * px, base_y - 11 * px, 4 * px, 2 * px), resident.skin_color.darkened(0.18))

		# Cabeça
		var head_x: float = cx - 4 * px
		var head_y: float = base_y - 19 * px
		draw_rect(Rect2(head_x, head_y, 8 * px, 8 * px), resident.skin_color)
		draw_rect(Rect2(head_x, head_y, px * 0.8, 8 * px), resident.skin_color.darkened(0.10))
		draw_rect(Rect2(head_x + 7.2 * px, head_y, px * 0.8, 8 * px), resident.skin_color.darkened(0.10))

		# Cabelo
		draw_rect(Rect2(head_x - px * 0.5, head_y - px, 9 * px, 2.5 * px), resident.hair_color)
		draw_rect(Rect2(head_x - px * 0.5, head_y, 1.4 * px, 4.5 * px), resident.hair_color)
		draw_rect(Rect2(head_x + 7.1 * px, head_y, 1.4 * px, 4.5 * px), resident.hair_color)

		# Chapéu / Capacete
		if resident.has_hat:
			draw_rect(Rect2(head_x - px, head_y - 2.4 * px, 10 * px, 1.8 * px), resident.suit_color.darkened(0.15))
			draw_rect(Rect2(head_x, head_y - 4.2 * px, 8 * px, 2 * px), resident.suit_color)
			draw_rect(Rect2(head_x + 3 * px, head_y - 3.6 * px, 2 * px, 1 * px), resident.accent_color)

		# Sobrancelhas
		draw_rect(Rect2(cx - 2.8 * px, head_y + 2.2 * px, 1.8 * px, px * 0.5), resident.hair_color.darkened(0.15))
		draw_rect(Rect2(cx + 1.0 * px, head_y + 2.2 * px, 1.8 * px, px * 0.5), resident.hair_color.darkened(0.15))

		# Olhos
		var blinking: bool = fmod(_time, 4.2) > 4.05
		var eye_h: float = 2.0 if blinking else px * 0.9
		draw_rect(Rect2(cx - 2.5 * px, head_y + 3.2 * px, px * 0.9, eye_h), Color(0.09, 0.09, 0.11))
		draw_rect(Rect2(cx + 1.6 * px, head_y + 3.2 * px, px * 0.9, eye_h), Color(0.09, 0.09, 0.11))
		if not blinking:
			draw_rect(Rect2(cx - 2.4 * px, head_y + 3.3 * px, 3, 3), Color(0.95, 0.95, 0.98))
			draw_rect(Rect2(cx + 1.7 * px, head_y + 3.3 * px, 3, 3), Color(0.95, 0.95, 0.98))

		# Óculos
		if resident.has_glasses:
			draw_rect(Rect2(cx - 3.2 * px, head_y + 2.7 * px, 2.5 * px, 2.0 * px), Color(0.75, 0.92, 0.98, 0.25))
			draw_rect(Rect2(cx + 0.7 * px, head_y + 2.7 * px, 2.5 * px, 2.0 * px), Color(0.75, 0.92, 0.98, 0.25))
			draw_rect(Rect2(cx - 3.2 * px, head_y + 2.7 * px, 2.5 * px, 2.0 * px), Color(0.20, 0.24, 0.28), false, 2.0)
			draw_rect(Rect2(cx + 0.7 * px, head_y + 2.7 * px, 2.5 * px, 2.0 * px), Color(0.20, 0.24, 0.28), false, 2.0)
			draw_line(Vector2(cx - 0.7 * px, head_y + 3.6 * px), Vector2(cx + 0.7 * px, head_y + 3.6 * px), Color(0.20, 0.24, 0.28), 2.0)

		# Boca
		draw_rect(Rect2(cx - 1.5 * px, head_y + 6.1 * px, 3 * px, px * 0.55), Color(0.38, 0.20, 0.18))

		# Dica visual sutil se contaminado
		if resident.has_trait("contaminated"):
			var drop_y: float = head_y + 2 * px + fmod(_time * 16.0, 24.0)
			draw_rect(Rect2(head_x + 6.4 * px, drop_y, 5, 8), Color(0.55, 0.95, 0.45, 0.85))

		# Violão nas costas
		if resident.has_guitar:
			draw_rect(Rect2(cx + 5 * px, base_y - 16 * px, 2 * px, 10 * px), Color(0.58, 0.34, 0.16))
			draw_rect(Rect2(cx + 4.5 * px, base_y - 17 * px, 3 * px, 2 * px), Color(0.85, 0.72, 0.32))

	# Balcão / vidro blindado
	draw_rect(Rect2(0, h - 18, w, 18), Color(0.18, 0.20, 0.22))
	draw_line(Vector2(0, h - 18), Vector2(w, h - 18), Color(0.32, 0.36, 0.38), 2.0)
	for y in range(0, int(h), 6):
		draw_line(Vector2(0, y), Vector2(w, y), Color(0.0, 0.0, 0.0, 0.10), 1.0)

	# Varredura do Contador Geiger
	if _geiger_flash > 0.0:
		var scan_y: float = (1.0 - _geiger_flash) * h
		var scan_col: Color = Color(0.45, 0.95, 0.35, 0.70)
		if resident != null and resident.radiation_msv >= 2.0:
			scan_col = Color(0.95, 0.35, 0.25, 0.78)
		draw_rect(Rect2(0, scan_y, w, 8), scan_col)
		draw_rect(Rect2(0, 0, w, h), Color(scan_col.r, scan_col.g, scan_col.b, 0.12 * _geiger_flash))

	draw_rect(Rect2(0, 0, w, h), Color(0.32, 0.38, 0.36), false, 3.0)
