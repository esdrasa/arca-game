class_name WagonDoorView
extends Control

## Janela do Vagão da Arca #04 no estilo "Last Route" + Inspeção Visual "Quarantine Zone":
## - Camada 1: Estação/túnel sombrio em perspectiva (com rolagem rápida atrás dos vidros ao dirigir!)
## - Camada 2: GateCharacterRig 2D articulado (recorte limpo + caminhada real + sinais visuais!)
## - Camada 3: Porta metálica vermelha enferrujada com 2 JANELAS DE VIDRO TRANSPARENTES
## - Camada 4: Shader de Ordered Dithering (Bayer 4x4) + Zoom suave de Inspeção de Rosto!

const DITHER_SHADER_PATH: String = "res://shaders/dither_retro.gdshader"
const STATION_BG_PATHS: Array[String] = [
	"res://assets/textures/stations/station_tunnel_industrial.jpg",
	"res://assets/textures/stations/station_bunker_corridor.jpg"
]

var resident: ResidentData
var urgency: float = 0.0

var _station_textures: Array[Texture2D] = []
var _current_bg_idx: int = 0

var _time: float = 0.0
var _door_open: float = 0.0
var _door_tween: Tween

# Estado da caminhada, viagem e zoom de inspeção (Quarantine Zone)
var _walk_progress: float = 0.0
var _boarding_offset: float = 0.0
var _is_walking: bool = false
var _is_boarding: bool = false
var _is_driving: bool = false
var _drive_scroll: float = 0.0
var _rejected_behind_glass: bool = false
var _queue_silhouettes: int = 2

var _inspect_zoom: float = 0.0 # 0.0 = visão normal da porta, 1.0 = close-up no rosto/pescoço!
var _inspect_enabled: bool = false
var _inspect_tween: Tween

# Efeitos nucleares + Geiger
var _blast_flash: float = 0.0
var _shake_amount: float = 0.0
var _geiger_active: bool = false
var _geiger_progress: float = 0.0
var _geiger_target_msv: float = 0.2
var _geiger_needle_msv: float = 0.0
var _rng := RandomNumberGenerator.new()

# SubViewport com Dithering retrô
var _vp_container: SubViewportContainer
var _viewport: SubViewport
var _world_container: Node2D # Permite zoom cinematográfico suave no rosto!
var _scene_root: Control
var _char_rig: GateCharacterRig
var _door_overlay: Control

# Overlays de texto suave
var _stamp_box: Panel
var _stamp_label: Label
var _geiger_readout_lbl: Label
var _drive_status_lbl: Label
# Ameaça rápida correndo para invadir a porta (Invasor / Cachorro Radioativo / Rato Radioativo)
var _rush_kind: String = "" # "", "invader", "rad_dog", "rad_rat"
var _rush_progress: float = 0.0
var _rush_active: bool = false
var _rush_blocked: bool = false
var _rush_alert_lbl: Label


func _ready() -> void:
	_rng.randomize()
	clip_contents = true
	_load_station_backgrounds()
	_build_layered_viewport()
	_build_smooth_overlays()


func _load_station_backgrounds() -> void:
	_station_textures.clear()
	for p: String in STATION_BG_PATHS:
		if ResourceLoader.exists(p):
			var tex := load(p) as Texture2D
			if tex != null:
				_station_textures.append(tex)


func _build_layered_viewport() -> void:
	_vp_container = SubViewportContainer.new()
	_vp_container.set_anchors_preset(Control.PRESET_FULL_RECT)
	_vp_container.stretch = true
	if ResourceLoader.exists(DITHER_SHADER_PATH):
		var sh := load(DITHER_SHADER_PATH) as Shader
		if sh != null:
			var sm := ShaderMaterial.new()
			sm.shader = sh
			sm.set_shader_parameter("dither_strength", 0.075)
			sm.set_shader_parameter("color_levels", 16.0)
			sm.set_shader_parameter("pixel_scale", 2.0)
			sm.set_shader_parameter("grain_strength", 0.038)
			sm.set_shader_parameter("vignette_strength", 0.32)
			_vp_container.material = sm
	add_child(_vp_container)

	_viewport = SubViewport.new()
	_viewport.size = Vector2i(676, 390)
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_vp_container.add_child(_viewport)

	_world_container = Node2D.new()
	_viewport.add_child(_world_container)

	# Camada 1: Fundo da estação/túnel + silhuetas da fila
	_scene_root = Control.new()
	_scene_root.size = Vector2(676, 390)
	_scene_root.draw.connect(_draw_station_background)
	_world_container.add_child(_scene_root)

	# Camada 2: Personagem 2D articulado (recorte limpo + caminhada real + sintomas Quarantine Zone!)
	_char_rig = GateCharacterRig.new()
	_world_container.add_child(_char_rig)

	# Camada 3: Porta metálica vermelha com vidros + moldura do vagão
	_door_overlay = Control.new()
	_door_overlay.size = Vector2(676, 390)
	_door_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_door_overlay.draw.connect(_draw_wagon_door_and_frame)
	_viewport.add_child(_door_overlay)


func _build_smooth_overlays() -> void:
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

	_geiger_readout_lbl = Label.new()
	_geiger_readout_lbl.position = Vector2(196, 336)
	_geiger_readout_lbl.size = Vector2(284, 28)
	_geiger_readout_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_geiger_readout_lbl.add_theme_font_size_override("font_size", 15)
	_geiger_readout_lbl.visible = false
	add_child(_geiger_readout_lbl)

	_drive_status_lbl = Label.new()
	_drive_status_lbl.position = Vector2(140, 26)
	_drive_status_lbl.size = Vector2(396, 28)
	_drive_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_drive_status_lbl.add_theme_font_size_override("font_size", 16)
	_drive_status_lbl.add_theme_color_override("font_color", Color(0.98, 0.76, 0.28))
	_drive_status_lbl.visible = false
	add_child(_drive_status_lbl)

	_inspect_hint_lbl = Label.new()
	_inspect_hint_lbl.position = Vector2(120, 28)
	_inspect_hint_lbl.size = Vector2(436, 24)
	_inspect_hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_inspect_hint_lbl.add_theme_font_size_override("font_size", 14)
	_inspect_hint_lbl.add_theme_color_override("font_color", Color(0.58, 0.94, 0.92))
	_inspect_hint_lbl.text = "🔍 ZOOM DE INSPEÇÃO — Observe olhos, pele, pescoço, suor e gola"
	_inspect_hint_lbl.visible = false
	add_child(_inspect_hint_lbl)

	_rush_alert_lbl = Label.new()
	_rush_alert_lbl.position = Vector2(54, 48)
	_rush_alert_lbl.size = Vector2(568, 36)
	_rush_alert_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_rush_alert_lbl.add_theme_font_size_override("font_size", 19)
	_rush_alert_lbl.add_theme_color_override("font_color", Color(1.0, 0.26, 0.20))
	_rush_alert_lbl.visible = false
	add_child(_rush_alert_lbl)


var _inspect_hint_lbl: Label


func start_rush_threat(kind: String) -> void:
	set_inspect_zoom(false)
	_rush_kind = kind
	_rush_progress = 0.0
	_rush_active = true
	_rush_blocked = false
	if kind == "invader":
		_rush_alert_lbl.text = "⚠ INVASOR CORRENDO PARA A PORTA! APERTE [ESPAÇO] OU FECHE!"
	elif kind == "rad_dog":
		_rush_alert_lbl.text = "☢ CACHORRO RADIOATIVO ATACANDO! FECHE A PORTA [ESPAÇO]!"
	else:
		_rush_alert_lbl.text = "☢ RATO RADIOATIVO INVADINDO! FECHE A PORTA [ESPAÇO]!"
	_rush_alert_lbl.visible = true
	AudioManager.play_alert()


func update_rush_threat(progress: float) -> void:
	_rush_progress = clampf(progress, 0.0, 1.0)
	_rush_alert_lbl.modulate.a = 0.55 + 0.45 * sin(_time * 18.0)


func block_rush_threat() -> void:
	_rush_active = false
	_rush_blocked = true
	_rush_alert_lbl.text = "✔ PORTA BATIDA A TEMPO — INVASÃO BLOQUEADA!"
	_rush_alert_lbl.add_theme_color_override("font_color", Color(0.36, 0.96, 0.52))
	_rush_alert_lbl.modulate.a = 1.0
	_shake_amount = 11.0
	_animate_door(0.0, 0.14)
	AudioManager.play_door_slam()


func clear_rush_threat() -> void:
	_rush_active = false
	_rush_blocked = false
	_rush_kind = ""
	_rush_alert_lbl.visible = false
	_rush_alert_lbl.add_theme_color_override("font_color", Color(1.0, 0.26, 0.20))


func set_inspect_zoom(enabled: bool) -> void:
	_inspect_enabled = enabled
	_inspect_hint_lbl.visible = enabled
	if _inspect_tween != null and _inspect_tween.is_valid():
		_inspect_tween.kill()
	_inspect_tween = create_tween()
	_inspect_tween.set_trans(Tween.TRANS_CUBIC)
	_inspect_tween.set_ease(Tween.EASE_OUT)
	_inspect_tween.tween_property(self, "_inspect_zoom", 1.0 if enabled else 0.0, 0.35)


func set_talking(talking: bool) -> void:
	if _char_rig != null:
		_char_rig.is_talking = talking


func set_resident_arriving(r: ResidentData, gate_index: int, remaining_in_queue: int) -> void:
	resident = r
	set_inspect_zoom(false)
	_current_bg_idx = gate_index % maxi(_station_textures.size(), 1)
	_queue_silhouettes = clampi(remaining_in_queue, 0, 2)
	_geiger_active = false
	_rejected_behind_glass = false
	_is_boarding = false
	_is_driving = false
	_boarding_offset = 0.0
	if _stamp_box != null:
		_stamp_box.visible = false
	if _geiger_readout_lbl != null:
		_geiger_readout_lbl.visible = false
	if _drive_status_lbl != null:
		_drive_status_lbl.visible = false

	_char_rig.set_resident(r)
	_char_rig.visible = (r != null)
	_char_rig.mode = GateCharacterRig.RigMode.WALKING
	_char_rig.is_talking = false

	_animate_door(1.0, 0.36)
	_walk_progress = 0.0
	_is_walking = true
	var tw := create_tween()
	tw.set_trans(Tween.TRANS_SINE)
	tw.set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "_walk_progress", 1.0, 1.05)
	tw.finished.connect(func() -> void:
		_is_walking = false
		if not _is_boarding and not _rejected_behind_glass:
			_char_rig.mode = GateCharacterRig.RigMode.WAITING
	)


func play_board_and_drive_sequence() -> void:
	set_inspect_zoom(false)
	_is_boarding = true
	_char_rig.mode = GateCharacterRig.RigMode.BOARDING
	var tw_board := create_tween()
	tw_board.set_trans(Tween.TRANS_QUAD)
	tw_board.set_ease(Tween.EASE_IN)
	tw_board.tween_property(self, "_boarding_offset", 1.0, 0.45)
	await tw_board.finished
	_char_rig.visible = false
	_is_boarding = false

	_animate_door(0.0, 0.28)
	AudioManager.play_door_slam()
	await get_tree().create_timer(0.28).timeout
	await _play_driving_between_stops(0.55)


func play_reject_and_drive_sequence() -> void:
	set_inspect_zoom(false)
	_rejected_behind_glass = true
	_char_rig.mode = GateCharacterRig.RigMode.REJECTED_GLASS
	_shake_amount = 9.0
	_animate_door(0.0, 0.20)
	AudioManager.play_door_slam()
	await get_tree().create_timer(0.80).timeout

	_rejected_behind_glass = false
	_char_rig.visible = false
	await _play_driving_between_stops(0.58)


func close_doors() -> void:
	set_inspect_zoom(false)
	_animate_door(0.0, 0.28)


func _play_driving_between_stops(duration: float) -> void:
	_is_driving = true
	_drive_status_lbl.text = "▶ VAGÃO EM MOVIMENTO — PRÓXIMA PARADA..."
	_drive_status_lbl.visible = true
	AudioManager.play_rail_move()
	await get_tree().create_timer(duration).timeout
	_is_driving = false
	_drive_status_lbl.visible = false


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
	_geiger_readout_lbl.text = "GEIGER: %.1f mSv (%d%%)" % [_geiger_needle_msv, int(_geiger_progress * 100.0)]


func finish_geiger_animation() -> void:
	_geiger_active = false
	_geiger_readout_lbl.visible = false


func show_stamp(approved: bool) -> void:
	var col: Color = Color(0.28, 0.90, 0.48) if approved else Color(0.95, 0.28, 0.25)
	_stamp_box.position = Vector2(size.x * 0.22, size.y * 0.42)
	_stamp_box.size = Vector2(size.x * 0.56, 56.0)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.04, 0.05, 0.05, 0.90)
	sb.border_color = col
	sb.set_border_width_all(3)
	_stamp_box.add_theme_stylebox_override("panel", sb)
	_stamp_label.text = "EMBARCADO" if approved else "PORTA FECHADA"
	_stamp_label.add_theme_color_override("font_color", col)
	_stamp_box.visible = true


func _animate_door(target: float, duration: float) -> void:
	if _door_tween != null and _door_tween.is_valid():
		_door_tween.kill()
	_door_tween = create_tween()
	_door_tween.set_trans(Tween.TRANS_QUAD)
	_door_tween.set_ease(Tween.EASE_IN_OUT)
	_door_tween.tween_property(self, "_door_open", target, duration)


func _process(delta: float) -> void:
	_time += delta
	if _viewport != null and _viewport.size != Vector2i(size):
		var sz := Vector2i(maxi(int(size.x), 64), maxi(int(size.y), 64))
		_viewport.size = sz
		_scene_root.size = Vector2(sz)
		_door_overlay.size = Vector2(sz)

	if _blast_flash > 0.0:
		_blast_flash = maxf(_blast_flash - delta * 2.2, 0.0)
	if _shake_amount > 0.1:
		_shake_amount = lerpf(_shake_amount, 0.0, delta * 5.0)
	if _is_driving:
		_drive_scroll = fmod(_drive_scroll + delta * 540.0, 676.0)

	_update_character_and_camera()
	_scene_root.queue_redraw()
	_door_overlay.queue_redraw()


func _update_character_and_camera() -> void:
	var w: float = _scene_root.size.x
	var h: float = _scene_root.size.y

	# Posição e escala em perspectiva do personagem caminhando do túnel até a porta!
	if _char_rig != null and _char_rig.visible:
		var sc: float = lerpf(0.24, 1.06, _walk_progress)
		var cx: float = w * 0.50
		var feet_y: float = lerpf(h * 0.56, h * 1.06, _walk_progress)

		if _is_boarding:
			sc = lerpf(1.06, 1.38, _boarding_offset)
			cx += _boarding_offset * 310.0
			feet_y += _boarding_offset * 30.0
		elif _rejected_behind_glass:
			# Encara bem através da janela de vidro esquerda da porta fechada!
			cx = w * 0.34 + sin(_time * 24.0) * 2.5
			feet_y = h * 0.96
			sc = 0.98

		_char_rig.scale = Vector2(sc, sc)
		_char_rig.position = Vector2(cx, feet_y)

		var sil: float = lerpf(0.94, 0.0, clampf((_walk_progress - 0.12) / 0.88, 0.0, 1.0))
		if _rejected_behind_glass:
			sil = 0.16
		var flick: float = 0.95 + 0.05 * sin(_time * (15.0 + urgency * 18.0))
		if fmod(_time, maxf(2.2, 5.4 - urgency * 3.2)) < 0.12:
			flick = 0.68
		_char_rig.silhouette_mix = sil
		_char_rig.light_flicker = flick

	# Zoom suave no rosto e pescoço quando o jogador clica em INSPECIONAR ROSTO!
	var cam_scale: float = lerpf(1.0, 2.05, _inspect_zoom)
	var focus_pt := Vector2(w * 0.50, h * 0.42) # Altura do rosto, olhos e pescoço na porta
	var target_pos: Vector2 = Vector2(w * 0.50, h * 0.52) - focus_pt * cam_scale
	_world_container.scale = Vector2(cam_scale, cam_scale)
	_world_container.position = Vector2.ZERO.lerp(target_pos, _inspect_zoom)


func _draw_station_background() -> void:
	var c: Control = _scene_root
	var w: float = c.size.x
	var h: float = c.size.y
	var total_shake: float = _shake_amount + (2.5 if _is_driving else urgency * 1.8)
	var sh := Vector2(_rng.randf_range(-total_shake, total_shake), _rng.randf_range(-total_shake, total_shake))

	c.draw_rect(Rect2(0, 0, w, h), Color(0.03, 0.035, 0.035))

	if not _station_textures.is_empty():
		var tex: Texture2D = _station_textures[_current_bg_idx % _station_textures.size()]
		var tint := Color(0.94, 0.92 - urgency * 0.10, 0.88 - urgency * 0.16, 1.0)
		if _is_driving:
			var ox: float = -_drive_scroll
			c.draw_texture_rect(tex, Rect2(ox + sh.x, sh.y - 8, w, h + 16), false, tint.darkened(0.15))
			c.draw_texture_rect(tex, Rect2(ox + w + sh.x, sh.y - 8, w, h + 16), false, tint.darkened(0.15))
			for i in range(4):
				var lx: float = fmod(float(i) * 210.0 - _drive_scroll * 1.4 + w * 2.0, w + 120.0) - 60.0
				c.draw_rect(Rect2(lx, 40, 14, h), Color(0.04, 0.04, 0.045, 0.85))
				c.draw_circle(Vector2(lx + 40, 120), 46.0, Color(0.98, 0.68, 0.24, 0.22))
		else:
			c.draw_texture_rect(tex, Rect2(-12 + sh.x, -10 + sh.y, w + 24, h + 20), false, tint)
	else:
		c.draw_rect(Rect2(0, 0, w, h), Color(0.07, 0.08, 0.07))

	# Silhuetas sombrias da fila ao fundo na neblina
	if not _is_driving:
		for s_idx in range(_queue_silhouettes):
			var side: float = -1.0 if s_idx % 2 == 0 else 1.0
			var sx: float = w * 0.5 + side * (58.0 + float(s_idx) * 28.0) + sh.x
			var sy: float = h * 0.60 + float(s_idx) * 8.0 + sh.y
			var sc: float = 0.70 - float(s_idx) * 0.14
			var sway: float = sin(_time * 2.0 + float(s_idx) * 1.7) * 2.0
			c.draw_circle(Vector2(sx + sway, sy - 46.0 * sc), 10.0 * sc, Color(0.03, 0.03, 0.035, 0.86))
			c.draw_rect(Rect2(sx - 13.0 * sc + sway, sy - 35.0 * sc, 26.0 * sc, 48.0 * sc), Color(0.03, 0.03, 0.035, 0.86))

	# Cinzas/chuva caindo
	var ash_count: int = int(16 + urgency * 32)
	for i in range(ash_count):
		var ax: float = fmod(float(i) * 73.0 + sin(_time + float(i)) * 16.0, w)
		var ay: float = fmod(float(i) * 41.0 + _time * (48.0 + urgency * 90.0), h)
		c.draw_rect(Rect2(ax, ay, 2, 4), Color(0.76, 0.74, 0.68, 0.24 + urgency * 0.30))

	if _blast_flash > 0.02:
		c.draw_rect(Rect2(0, 0, w, h), Color(1.0, 0.88, 0.64, _blast_flash * 0.74))

	# === AMEAÇA CORRENDO PARA INVADIR A PORTA (INVASOR / CACHORRO / RATO RADIOATIVO) ===
	if (_rush_active or _rush_blocked) and _rush_kind != "":
		_draw_rush_entity(c, w, h)


func _draw_rush_entity(c: Control, w: float, h: float) -> void:
	var p: float = _rush_progress
	var cx: float = w * 0.5 + sin(_time * 22.0) * 8.0 * p
	if _rush_kind == "invader":
		var sc: float = lerpf(0.28, 1.32, p)
		var feet_y: float = lerpf(h * 0.58, h * 1.10, p)
		var bob: float = absf(sin(_time * 18.0)) * -14.0 * sc
		var col := Color(0.08, 0.06, 0.06)
		c.draw_circle(Vector2(cx, feet_y - 210.0 * sc + bob), 28.0 * sc, col)
		c.draw_rect(Rect2(cx - 42.0 * sc, feet_y - 182.0 * sc + bob, 84.0 * sc, 110.0 * sc), Color(0.14, 0.08, 0.07))
		c.draw_rect(Rect2(cx - 32.0 * sc, feet_y - 72.0 * sc, 24.0 * sc, 72.0 * sc), col)
		c.draw_rect(Rect2(cx + 8.0 * sc, feet_y - 72.0 * sc, 24.0 * sc, 72.0 * sc), col)
		# Olhos hostis vermelhos + pé-de-cabra erguido!
		c.draw_circle(Vector2(cx - 9.0 * sc, feet_y - 214.0 * sc + bob), 3.5 * sc, Color(1.0, 0.25, 0.18))
		c.draw_circle(Vector2(cx + 9.0 * sc, feet_y - 214.0 * sc + bob), 3.5 * sc, Color(1.0, 0.25, 0.18))
		c.draw_line(Vector2(cx + 38.0 * sc, feet_y - 165.0 * sc + bob), Vector2(cx + 76.0 * sc, feet_y - 245.0 * sc + bob), Color(0.55, 0.52, 0.48), 7.0 * sc)
	elif _rush_kind == "rad_dog":
		var sc: float = lerpf(0.25, 1.28, p)
		var gy: float = lerpf(h * 0.62, h * 0.96, p)
		var leap: float = absf(sin(_time * 16.0)) * -18.0 * sc
		# Corpo magro e raivoso de cachorro radioativo + aura verde tóxica
		c.draw_circle(Vector2(cx, gy - 46.0 * sc + leap), 42.0 * sc, Color(0.32, 0.95, 0.26, 0.18))
		c.draw_rect(Rect2(cx - 52.0 * sc, gy - 68.0 * sc + leap, 104.0 * sc, 36.0 * sc), Color(0.18, 0.20, 0.14))
		c.draw_circle(Vector2(cx, gy - 66.0 * sc + leap), 26.0 * sc, Color(0.20, 0.22, 0.15))
		# Orelhas pontudas + olhos verde-neon + dentes
		c.draw_colored_polygon(PackedVector2Array([Vector2(cx - 22.0 * sc, gy - 82.0 * sc + leap), Vector2(cx - 10.0 * sc, gy - 82.0 * sc + leap), Vector2(cx - 24.0 * sc, gy - 108.0 * sc + leap)]), Color(0.14, 0.16, 0.12))
		c.draw_colored_polygon(PackedVector2Array([Vector2(cx + 22.0 * sc, gy - 82.0 * sc + leap), Vector2(cx + 10.0 * sc, gy - 82.0 * sc + leap), Vector2(cx + 24.0 * sc, gy - 108.0 * sc + leap)]), Color(0.14, 0.16, 0.12))
		c.draw_circle(Vector2(cx - 9.0 * sc, gy - 72.0 * sc + leap), 4.0 * sc, Color(0.45, 1.0, 0.30))
		c.draw_circle(Vector2(cx + 9.0 * sc, gy - 72.0 * sc + leap), 4.0 * sc, Color(0.45, 1.0, 0.30))
		c.draw_rect(Rect2(cx - 12.0 * sc, gy - 54.0 * sc + leap, 24.0 * sc, 10.0 * sc), Color(0.88, 0.92, 0.80))
		# Pernas saltando
		c.draw_rect(Rect2(cx - 42.0 * sc, gy - 34.0 * sc, 14.0 * sc, 34.0 * sc), Color(0.14, 0.15, 0.10))
		c.draw_rect(Rect2(cx + 28.0 * sc, gy - 34.0 * sc, 14.0 * sc, 34.0 * sc), Color(0.14, 0.15, 0.10))
	else:
		# Rato Radioativo Gigante correndo rente ao chão!
		var sc: float = lerpf(0.25, 1.30, p)
		var gy: float = lerpf(h * 0.64, h * 0.97, p)
		var scurry: float = sin(_time * 24.0) * 10.0 * sc
		c.draw_circle(Vector2(cx + scurry, gy - 26.0 * sc), 34.0 * sc, Color(0.42, 0.98, 0.28, 0.20))
		c.draw_circle(Vector2(cx + scurry, gy - 24.0 * sc), 28.0 * sc, Color(0.22, 0.24, 0.18))
		c.draw_circle(Vector2(cx + scurry - 18.0 * sc, gy - 44.0 * sc), 9.0 * sc, Color(0.32, 0.26, 0.24))
		c.draw_circle(Vector2(cx + scurry + 18.0 * sc, gy - 44.0 * sc), 9.0 * sc, Color(0.32, 0.26, 0.24))
		c.draw_circle(Vector2(cx + scurry - 8.0 * sc, gy - 28.0 * sc), 3.8 * sc, Color(0.55, 1.0, 0.32))
		c.draw_circle(Vector2(cx + scurry + 8.0 * sc, gy - 28.0 * sc), 3.8 * sc, Color(0.55, 1.0, 0.32))
		# Cauda longa serpenteando
		c.draw_line(Vector2(cx + scurry + 24.0 * sc, gy - 14.0 * sc), Vector2(cx + scurry + 68.0 * sc, gy - 24.0 * sc + sin(_time * 20.0) * 8.0), Color(0.48, 0.34, 0.32), 5.0 * sc)


func _draw_wagon_door_and_frame() -> void:
	var c: Control = _door_overlay
	var w: float = c.size.x
	var h: float = c.size.y

	var inner_l: float = 48.0
	var inner_r: float = w - 48.0
	var inner_t: float = 22.0
	var inner_b: float = h - 14.0
	var inner_w: float = inner_r - inner_l
	var inner_h: float = inner_b - inner_t

	# === PORTAS DUPLAS ("FRENCH DOORS") VERMELHAS ENFERRUJADAS COM VIDROS TRANSPARENTES ===
	# Folha esquerda desliza para a esquerda; folha direita desliza para a direita, fechando no centro!
	var half_w: float = inner_w * 0.5
	var slide_dist: float = _door_open * (half_w - 14.0)
	var left_leaf_x: float = inner_l - slide_dist
	var right_leaf_x: float = inner_l + half_w + slide_dist

	_draw_french_door_leaf(c, left_leaf_x, inner_t, half_w, inner_h, true)
	_draw_french_door_leaf(c, right_leaf_x, inner_t, half_w, inner_h, false)

	# Moldura interna do vagão
	var frame_dark := Color(0.09, 0.085, 0.08)
	var steel_trim := Color(0.20, 0.18, 0.16)
	c.draw_rect(Rect2(0, 0, inner_l, h), frame_dark)
	c.draw_rect(Rect2(inner_r, 0, w - inner_r, h), frame_dark)
	c.draw_rect(Rect2(0, 0, w, inner_t), frame_dark)
	c.draw_rect(Rect2(0, inner_b, w, h - inner_b), frame_dark)

	# Corrimão metálico esquerdo
	c.draw_rect(Rect2(14, 70, 12, 165), Color(0.24, 0.23, 0.22))
	c.draw_rect(Rect2(14, 70, 4, 165), Color(0.40, 0.38, 0.35))
	c.draw_rect(Rect2(8, 76, 16, 10), steel_trim)
	c.draw_rect(Rect2(8, 220, 16, 10), steel_trim)

	c.draw_rect(Rect2(inner_l - 4, inner_t, 4, inner_h), steel_trim)
	c.draw_rect(Rect2(inner_r, inner_t, 4, inner_h), steel_trim)
	for s in range(24):
		var col: Color = Color(0.76, 0.54, 0.12) if s % 2 == 0 else Color(0.09, 0.09, 0.09)
		c.draw_rect(Rect2(inner_l + s * 24, inner_t - 6, 24, 6), col)

	# Mira / lente óptica sutil quando o Zoom de Inspeção está ligado!
	if _inspect_zoom > 0.1:
		var a: float = _inspect_zoom * 0.65
		var lens_c := Vector2(w * 0.5, h * 0.52)
		c.draw_arc(lens_c, 126.0, 0.0, TAU, 48, Color(0.45, 0.90, 0.88, a), 2.0)
		c.draw_line(lens_c + Vector2(-140, 0), lens_c + Vector2(-114, 0), Color(0.45, 0.90, 0.88, a), 2.0)
		c.draw_line(lens_c + Vector2(114, 0), lens_c + Vector2(140, 0), Color(0.45, 0.90, 0.88, a), 2.0)

	if urgency > 0.40:
		var red_pulse: float = (urgency - 0.40) * (0.35 + 0.65 * (0.5 + 0.5 * sin(_time * (6.0 + urgency * 10.0))))
		c.draw_rect(Rect2(0, 0, w, h), Color(0.95, 0.14, 0.10, red_pulse * 0.28))

	if _geiger_active:
		var scan_y: float = 28.0 + absf(sin(_geiger_progress * PI * 2.0)) * (h - 140.0)
		var danger_col: Color = Color(0.96, 0.28, 0.22, 0.85) if _geiger_needle_msv >= 2.2 else Color(0.38, 0.96, 0.48, 0.82)
		c.draw_rect(Rect2(inner_l, scan_y, inner_w, 5), danger_col)
		var gx: float = w * 0.5 - 135.0
		var gy: float = h - 120.0
		c.draw_rect(Rect2(gx, gy, 270, 96), Color(0.09, 0.10, 0.09, 0.94))
		c.draw_rect(Rect2(gx, gy, 270, 96), Color(0.68, 0.54, 0.20), false, 3.0)
		var dial_c := Vector2(w * 0.5, gy + 54.0)
		c.draw_arc(dial_c, 40.0, PI, TAU, 24, Color(0.45, 0.86, 0.45), 3.0)
		c.draw_arc(dial_c, 40.0, PI + PI * 0.58, TAU, 16, Color(0.96, 0.30, 0.24), 4.0)
		var norm: float = clampf(_geiger_needle_msv / 5.0, 0.0, 1.0)
		var needle_angle: float = lerpf(PI + 0.15, TAU - 0.15, norm)
		c.draw_line(dial_c, dial_c + Vector2(cos(needle_angle), sin(needle_angle)) * 36.0, Color(0.98, 0.36, 0.22), 3.0)
		c.draw_circle(dial_c, 5.0, Color(0.86, 0.78, 0.55))

	var siren_on: float = 0.25 + 0.75 * (0.5 + 0.5 * sin(_time * (4.0 + urgency * 12.0)))
	var siren_col: Color = Color(0.98, 0.20, 0.16, siren_on) if urgency > 0.45 else Color(0.96, 0.62, 0.16, siren_on)
	c.draw_circle(Vector2(w - 24, 34), 8.0, siren_col)
	c.draw_rect(Rect2(0, 0, w, h), Color(0.05, 0.05, 0.05), false, 4.0)


func _draw_french_door_leaf(c: Control, lx: float, top_y: float, lw: float, lh: float, is_left: bool) -> void:
	var red_rust := Color(0.42, 0.11, 0.10)
	var creme_rust := Color(0.66, 0.62, 0.54)
	var grime := Color(0.18, 0.11, 0.09)
	var rubber := Color(0.06, 0.06, 0.065)

	var win_top: float = top_y + 24.0
	var win_h: float = lh * 0.39
	var win_bot: float = win_top + win_h
	var outer_pad: float = 24.0
	var center_pad: float = 18.0
	var win_x: float = lx + (outer_pad if is_left else center_pad)
	var win_w: float = lw - outer_pad - center_pad

	# Parte superior (creme descascado com manchas de ferrugem)
	c.draw_rect(Rect2(lx, top_y, lw, win_top - top_y), creme_rust)
	# Pilares laterais da janela transparente
	c.draw_rect(Rect2(lx, win_top, win_x - lx, win_h), creme_rust)
	c.draw_rect(Rect2(win_x + win_w, win_top, (lx + lw) - (win_x + win_w), win_h), creme_rust)

	# Metade inferior da folha (faixa creme + aço vermelho enferrujado)
	c.draw_rect(Rect2(lx, win_bot, lw, 26.0), creme_rust)
	c.draw_rect(Rect2(lx, win_bot + 26.0, lw, (top_y + lh) - (win_bot + 26.0)), red_rust)
	c.draw_rect(Rect2(lx, win_bot + 46.0, lw, 16.0), creme_rust.darkened(0.10))

	# Manchas de ferrugem e sujeira industrial assimétricas em cada folha
	var seed_off: int = 0 if is_left else 4
	for r_idx in range(4):
		var rx: float = lx + 18.0 + float(r_idx) * 62.0
		var ry: float = win_bot + 32.0 + float(((r_idx + seed_off) * 43) % 115)
		c.draw_rect(Rect2(rx, ry, 26.0, 14.0), grime)
	c.draw_rect(Rect2(lx, top_y + lh - 22.0, lw, 22.0), grime)

	# Vidro translúcido + reflexo diagonal sujo + borracha ao redor da janela
	var wr := Rect2(win_x, win_top, win_w, win_h)
	c.draw_rect(wr, Color(0.09, 0.13, 0.12, 0.20))
	c.draw_line(Vector2(win_x + 12, win_top + win_h - 14), Vector2(win_x + 56, win_top + 14), Color(0.84, 0.88, 0.84, 0.11), 6.0)
	c.draw_rect(wr, rubber, false, 5.0)

	# Borracha grossa de vedação na borda central onde as duas folhas se chocam!
	var seal_x: float = (lx + lw - 9.0) if is_left else lx
	c.draw_rect(Rect2(seal_x, top_y, 9.0, lh), rubber)
	# Maçaneta / trava metálica interna próxima ao centro
	var handle_x: float = (lx + lw - 24.0) if is_left else (lx + 16.0)
	c.draw_rect(Rect2(handle_x, win_bot + 6.0, 8.0, 44.0), Color(0.24, 0.22, 0.20))
	c.draw_rect(Rect2(lx, top_y, lw, lh), Color(0.08, 0.06, 0.06), false, 2.5)
