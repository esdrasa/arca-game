class_name PortraitView
extends Control

## Janela da comporta blindada estilo "The Last Elevator" com:
## - Escalada de urgência nuclear (tremor, flash de explosões distantes, cinzas caindo, sirene)
## - Aparelho Geiger animado com agulha oscilante e feixe de varredura lenta
## - Portas blindadas deslizantes

var resident: ResidentData
var urgency: float = 0.0 # 0.0 (calmo) -> 1.0 (impacto iminente!)

var _portrait_tex: Texture2D = null
var _time: float = 0.0
var _door_progress: float = 0.0
var _door_tween: Tween

# Efeitos de desastre nuclear
var _blast_flash: float = 0.0
var _shake_amount: float = 0.0
var _rng := RandomNumberGenerator.new()

# Estado da animação demorada do Detector Geiger
var _geiger_active: bool = false
var _geiger_progress: float = 0.0
var _geiger_target_msv: float = 0.2
var _geiger_needle_msv: float = 0.0

var _stamp_box: Panel
var _stamp_label: Label
var _geiger_readout_lbl: Label


func _ready() -> void:
	_rng.randomize()
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	clip_contents = true
	_build_overlays()


func _build_overlays() -> void:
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

	_geiger_readout_lbl = Label.new()
	_geiger_readout_lbl.position = Vector2(210, 398)
	_geiger_readout_lbl.size = Vector2(256, 28)
	_geiger_readout_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_geiger_readout_lbl.add_theme_font_size_override("font_size", 16)
	_geiger_readout_lbl.add_theme_color_override("font_color", Color(0.55, 0.96, 0.58))
	_geiger_readout_lbl.visible = false
	add_child(_geiger_readout_lbl)


func set_resident(r: ResidentData) -> void:
	resident = r
	_geiger_active = false
	_geiger_progress = 0.0
	if _stamp_box != null:
		_stamp_box.visible = false
	if _geiger_readout_lbl != null:
		_geiger_readout_lbl.visible = false
	_portrait_tex = null
	if r != null and r.portrait_path != "" and ResourceLoader.exists(r.portrait_path):
		_portrait_tex = load(r.portrait_path) as Texture2D
	_animate_doors(0.0, 0.32)
	queue_redraw()


func close_doors() -> void:
	_animate_doors(1.0, 0.28)


func trigger_blast_flash(intensity: float = 0.8) -> void:
	_blast_flash = clampf(intensity, 0.3, 1.0)
	_shake_amount = maxf(_shake_amount, 6.0 + intensity * 10.0)


func start_geiger_animation(target_msv: float) -> void:
	_geiger_active = true
	_geiger_progress = 0.0
	_geiger_target_msv = target_msv
	_geiger_needle_msv = 0.0
	_geiger_readout_lbl.visible = true


func update_geiger_animation(progress: float) -> void:
	_geiger_progress = clampf(progress, 0.0, 1.0)
	var jitter: float = _rng.randf_range(-0.45, 0.55) * (1.0 - _geiger_progress * 0.7)
	_geiger_needle_msv = maxf(0.0, lerpf(0.1, _geiger_target_msv, _geiger_progress) + jitter)
	var col: Color = Color(0.55, 0.96, 0.58)
	if _geiger_needle_msv >= 2.5:
		col = Color(0.98, 0.34, 0.26)
	elif _geiger_needle_msv >= 1.2:
		col = Color(0.98, 0.78, 0.28)
	_geiger_readout_lbl.add_theme_color_override("font_color", col)
	_geiger_readout_lbl.text = "VARRENDO RADIAÇÃO: %.1f mSv (%d%%)" % [_geiger_needle_msv, int(_geiger_progress * 100.0)]


func finish_geiger_animation() -> void:
	_geiger_active = false
	_geiger_readout_lbl.visible = false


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


func _animate_doors(target: float, duration: float) -> void:
	if _door_tween != null and _door_tween.is_valid():
		_door_tween.kill()
	_door_tween = create_tween()
	_door_tween.set_trans(Tween.TRANS_QUAD)
	_door_tween.set_ease(Tween.EASE_IN_OUT)
	_door_tween.tween_property(self, "_door_progress", target, duration)


func _process(delta: float) -> void:
	_time += delta
	if _blast_flash > 0.0:
		_blast_flash = maxf(_blast_flash - delta * 2.2, 0.0)
	if _shake_amount > 0.1:
		_shake_amount = lerpf(_shake_amount, 0.0, delta * 5.0)
	queue_redraw()


func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	var total_shake: float = _shake_amount + urgency * 2.4
	var sh := Vector2(_rng.randf_range(-total_shake, total_shake), _rng.randf_range(-total_shake, total_shake))

	draw_rect(Rect2(0, 0, w, h), Color(0.05, 0.05, 0.05))

	# Retrato sombrio no corredor com flicker cada vez mais instável conforme urgência sobe
	if _portrait_tex != null:
		var sway_x: float = sin(_time * (1.1 + urgency * 1.5)) * 3.5
		var sway_y: float = cos(_time * (1.7 + urgency * 1.2)) * 2.5
		var pad: float = 16.0
		var dest := Rect2(-pad + sway_x + sh.x, -pad + sway_y + sh.y, w + pad * 2.0, h + pad * 2.0)
		var flicker: float = 0.94 + 0.06 * sin(_time * (16.0 + urgency * 18.0))
		if fmod(_time, maxf(2.0, 5.5 - urgency * 3.5)) < 0.14:
			flicker = 0.58
		var tint := Color(flicker, flicker * (1.0 - urgency * 0.12), flicker * (0.98 - urgency * 0.20), 1.0)
		draw_texture_rect(_portrait_tex, dest, false, tint)
	else:
		draw_rect(Rect2(0, 0, w, h), Color(0.08, 0.09, 0.08))

	# Cinzas e poeira caindo do teto do corredor (intensificam com a proximidade do impacto!)
	var ash_count: int = int(12 + urgency * 34)
	for i in range(ash_count):
		var ax: float = fmod(float(i) * 73.0 + sin(_time + float(i)) * 18.0, w)
		var ay: float = fmod(float(i) * 41.0 + _time * (42.0 + urgency * 95.0 + float(i % 4) * 14.0), h)
		var a_col := Color(0.78, 0.74, 0.68, 0.25 + urgency * 0.35)
		draw_rect(Rect2(ax, ay, 2 + (i % 2), 2 + (i % 3)), a_col)

	# Clarão de explosão nuclear distante iluminando o corredor!
	if _blast_flash > 0.02:
		draw_rect(Rect2(0, 0, w, h), Color(1.0, 0.88, 0.64, _blast_flash * 0.72))

	# Pulso vermelho de emergência nas bordas quando o tempo está acabando
	if urgency > 0.35:
		var red_pulse: float = (urgency - 0.35) * (0.35 + 0.65 * (0.5 + 0.5 * sin(_time * (6.0 + urgency * 10.0))))
		draw_rect(Rect2(0, 0, w, h), Color(0.95, 0.14, 0.10, red_pulse * 0.32))

	# Vinheta industrial
	draw_rect(Rect2(0, 0, w, 34), Color(0.02, 0.02, 0.02, 0.72))
	draw_rect(Rect2(0, h - 38, w, 38), Color(0.02, 0.02, 0.02, 0.76))
	draw_rect(Rect2(0, 0, 28, h), Color(0.02, 0.02, 0.02, 0.65))
	draw_rect(Rect2(w - 28, 0, 28, h), Color(0.02, 0.02, 0.02, 0.65))

	for y in range(0, int(h), 5):
		draw_line(Vector2(0, y), Vector2(w, y), Color(0.0, 0.0, 0.0, 0.09), 1.0)

	# Animação do Detector Geiger em uso (feixe lento + mostrador analógico com agulha!)
	if _geiger_active:
		var scan_y: float = 28.0 + absf(sin(_geiger_progress * PI * 2.0)) * (h - 140.0)
		var danger_col: Color = Color(0.96, 0.28, 0.22, 0.85) if _geiger_needle_msv >= 2.2 else Color(0.38, 0.96, 0.48, 0.82)
		draw_rect(Rect2(24, scan_y, w - 48, 6), danger_col)
		draw_rect(Rect2(24, scan_y - 14, w - 48, 34), Color(danger_col.r, danger_col.g, danger_col.b, 0.14))

		# Corpo do medidor Geiger na parte inferior da cabine
		var gx: float = w * 0.5 - 135.0
		var gy: float = h - 126.0
		draw_rect(Rect2(gx, gy, 270, 102), Color(0.10, 0.11, 0.10, 0.94))
		draw_rect(Rect2(gx, gy, 270, 102), Color(0.68, 0.54, 0.20), false, 3.0)
		# Arco graduado do mostrador
		var dial_c := Vector2(w * 0.5, gy + 56.0)
		draw_arc(dial_c, 42.0, PI, TAU, 24, Color(0.45, 0.86, 0.45), 3.0)
		draw_arc(dial_c, 42.0, PI + PI * 0.58, TAU, 16, Color(0.96, 0.30, 0.24), 4.0)
		# Agulha oscilante
		var norm: float = clampf(_geiger_needle_msv / 5.0, 0.0, 1.0)
		var needle_angle: float = lerpf(PI + 0.15, TAU - 0.15, norm)
		var needle_tip: Vector2 = dial_c + Vector2(cos(needle_angle), sin(needle_angle)) * 38.0
		draw_line(dial_c, needle_tip, Color(0.98, 0.36, 0.22), 3.0)
		draw_circle(dial_c, 5.0, Color(0.86, 0.78, 0.55))

	# Portas blindadas deslizantes
	if _door_progress > 0.01:
		var half_w: float = (w * 0.5) * _door_progress
		draw_rect(Rect2(0, 0, half_w, h), Color(0.14, 0.14, 0.14))
		draw_rect(Rect2(half_w - 14, 0, 14, h), Color(0.24, 0.18, 0.14))
		draw_line(Vector2(half_w, 0), Vector2(half_w, h), Color(0.04, 0.04, 0.04), 3.0)
		var rx: float = w - half_w
		draw_rect(Rect2(rx, 0, half_w, h), Color(0.14, 0.14, 0.14))
		draw_rect(Rect2(rx, 0, 14, h), Color(0.24, 0.18, 0.14))
		draw_line(Vector2(rx, 0), Vector2(rx, h), Color(0.04, 0.04, 0.04), 3.0)

	# Moldura metálica pesada da comporta + luz de sirene no topo
	var frame_col := Color(0.18, 0.17, 0.16)
	var rust_col := Color(0.32, 0.20, 0.14)
	draw_rect(Rect2(0, 0, 22, h), frame_col)
	draw_rect(Rect2(w - 22, 0, 22, h), frame_col)
	draw_rect(Rect2(0, 0, w, 24), frame_col)
	draw_rect(Rect2(20, 0, 4, h), rust_col)
	draw_rect(Rect2(w - 24, 0, 4, h), rust_col)
	for s in range(28):
		var stripe_col: Color = Color(0.76, 0.54, 0.12) if s % 2 == 0 else Color(0.10, 0.10, 0.10)
		draw_rect(Rect2(22 + s * 22, 18, 22, 6), stripe_col)

	# Sirene de alerta piscando mais rápido conforme a onda de choque se aproxima
	var siren_rate: float = 4.0 + urgency * 12.0
	var siren_on: float = 0.25 + 0.75 * (0.5 + 0.5 * sin(_time * siren_rate))
	var siren_col: Color = Color(0.98, 0.20, 0.16, siren_on) if urgency > 0.45 else Color(0.96, 0.62, 0.16, siren_on)
	draw_circle(Vector2(w - 42, 42), 10.0, siren_col)
	draw_circle(Vector2(w - 42, 42), 20.0, Color(siren_col.r, siren_col.g, siren_col.b, siren_on * 0.25))
	draw_rect(Rect2(0, 0, w, h), Color(0.06, 0.06, 0.06), false, 4.0)
