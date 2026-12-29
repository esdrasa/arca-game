class_name WagonDoorView
extends Control

## Janela do Vagão da Arca #04 em estilo PS1/PS2 Skeuomórfico ("Last Route" + "Quarantine Zone"):
## - Fundo fotográfico sombrio das estações + dithering retrô Bayer 4x4
## - Personagens PS2 foto-texturizados em PNG transparente com passo animado e sintomas faciais
## - Portas duplas ("French Doors") com textura real de aço vermelho enferrujado e vidros translúcidos
## - Medidor Geiger analógico âmbar retroiluminado (estilo Ashdown VU) com agulha física real!

const DITHER_SHADER_PATH: String = "res://shaders/dither_retro.gdshader"
const STATION_BG_PATHS: Array[String] = [
	"res://assets/textures/stations/station_tunnel_industrial.jpg",
	"res://assets/textures/stations/station_bunker_corridor.jpg"
]
const RAIDER_TEX_PATH: String = "res://assets/textures/chars/char_raider_invader.png"

var resident: ResidentData
var urgency: float = 0.0

var _station_textures: Array[Texture2D] = []
var _door_left_tex: Texture2D
var _door_right_tex: Texture2D
var _steel_tex: Texture2D
var _hazard_tex: Texture2D
var _vu_geiger_tex: Texture2D
var _raider_tex: Texture2D
var _led_red_on: Texture2D
var _led_amber_on: Texture2D
var _current_bg_idx: int = 0

var _time: float = 0.0
var _door_open: float = 0.0
var _door_tween: Tween

var _walk_progress: float = 0.0
var _boarding_offset: float = 0.0
var _is_walking: bool = false
var _is_boarding: bool = false
var _is_driving: bool = false
var _drive_scroll: float = 0.0
var _rejected_behind_glass: bool = false
var _queue_silhouettes: int = 2

var _inspect_zoom: float = 0.0
var _inspect_enabled: bool = false
var _inspect_tween: Tween

var _blast_flash: float = 0.0
var _shake_amount: float = 0.0
var _geiger_active: bool = false
var _geiger_progress: float = 0.0
var _geiger_target_msv: float = 0.2
var _geiger_needle_msv: float = 0.0
var _rng := RandomNumberGenerator.new()

var _vp_container: SubViewportContainer
var _viewport: SubViewport
var _world_container: Node2D
var _scene_root: Control
var _char_rig: GateCharacterRig
var _door_overlay: Control

var _stamp_box: Panel
var _stamp_label: Label
var _geiger_readout_lbl: Label
var _drive_status_lbl: Label
var _inspect_hint_lbl: Label

var _rush_kind: String = ""
var _rush_progress: float = 0.0
var _rush_active: bool = false
var _rush_blocked: bool = false
var _rush_alert_lbl: Label


func _ready() -> void:
	_rng.randomize()
	clip_contents = true
	_load_textures()
	_build_layered_viewport()
	_build_smooth_overlays()


func _load_textures() -> void:
	_station_textures.clear()
	for p: String in STATION_BG_PATHS:
		if ResourceLoader.exists(p):
			var tex := load(p) as Texture2D
			if tex != null:
				_station_textures.append(tex)
	_door_left_tex = SkeuoUI.tex("tex_french_door_left.png")
	_door_right_tex = SkeuoUI.tex("tex_french_door_right.png")
	_steel_tex = SkeuoUI.tex("tex_riveted_rust_steel.png")
	_hazard_tex = SkeuoUI.tex("tex_hazard_grunge.png")
	_vu_geiger_tex = SkeuoUI.tex("tex_vu_geiger_face.png")
	_led_red_on = SkeuoUI.tex("led_red_on.png")
	_led_amber_on = SkeuoUI.tex("led_amber_on.png")
	if ResourceLoader.exists(RAIDER_TEX_PATH):
		_raider_tex = load(RAIDER_TEX_PATH) as Texture2D


func _build_layered_viewport() -> void:
	_vp_container = SubViewportContainer.new()
	_vp_container.set_anchors_preset(Control.PRESET_FULL_RECT)
	_vp_container.stretch = true
	if ResourceLoader.exists(DITHER_SHADER_PATH):
		var sh := load(DITHER_SHADER_PATH) as Shader
		if sh != null:
			var sm := ShaderMaterial.new()
			sm.shader = sh
			sm.set_shader_parameter("dither_strength", 0.068)
			sm.set_shader_parameter("color_levels", 18.0)
			sm.set_shader_parameter("pixel_scale", 1.75)
			sm.set_shader_parameter("grain_strength", 0.036)
			sm.set_shader_parameter("vignette_strength", 0.34)
			_vp_container.material = sm
	add_child(_vp_container)

	_viewport = SubViewport.new()
	_viewport.size = Vector2i(676, 390)
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_vp_container.add_child(_viewport)

	_world_container = Node2D.new()
	_viewport.add_child(_world_container)

	_scene_root = Control.new()
	_scene_root.size = Vector2(676, 390)
	_scene_root.draw.connect(_draw_station_background)
	_world_container.add_child(_scene_root)

	_char_rig = GateCharacterRig.new()
	_world_container.add_child(_char_rig)

	_door_overlay = Control.new()
	_door_overlay.size = Vector2(676, 390)
	_door_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_door_overlay.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_door_overlay.draw.connect(_draw_wagon_door_and_frame)
	_viewport.add_child(_door_overlay)


func _build_smooth_overlays() -> void:
	_stamp_box = SkeuoUI.make_panel(Vector2(150, 160), Vector2(376, 62), "crt_amber")
	_stamp_box.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_stamp_box.visible = false
	add_child(_stamp_box)

	_stamp_label = Label.new()
	_stamp_label.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_stamp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stamp_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_stamp_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	_stamp_label.add_theme_font_size_override("font_size", 26)
	_stamp_label.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.02, 0.92))
	_stamp_label.add_theme_constant_override("outline_size", 3)
	_stamp_box.add_child(_stamp_label)

	_geiger_readout_lbl = Label.new()
	_geiger_readout_lbl.position = Vector2(210, 354)
	_geiger_readout_lbl.size = Vector2(256, 26)
	_geiger_readout_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_geiger_readout_lbl.add_theme_font_size_override("font_size", 14)
	_geiger_readout_lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.02, 0.95))
	_geiger_readout_lbl.add_theme_constant_override("outline_size", 3)
	_geiger_readout_lbl.visible = false
	add_child(_geiger_readout_lbl)

	_drive_status_lbl = Label.new()
	_drive_status_lbl.position = Vector2(140, 26)
	_drive_status_lbl.size = Vector2(396, 28)
	_drive_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_drive_status_lbl.add_theme_font_size_override("font_size", 16)
	_drive_status_lbl.add_theme_color_override("font_color", Color(0.98, 0.78, 0.30))
	_drive_status_lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.02, 0.95))
	_drive_status_lbl.add_theme_constant_override("outline_size", 3)
	_drive_status_lbl.visible = false
	add_child(_drive_status_lbl)

	_inspect_hint_lbl = Label.new()
	_inspect_hint_lbl.position = Vector2(100, 28)
	_inspect_hint_lbl.size = Vector2(476, 24)
	_inspect_hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_inspect_hint_lbl.add_theme_font_size_override("font_size", 14)
	_inspect_hint_lbl.add_theme_color_override("font_color", Color(0.54, 0.96, 0.90))
	_inspect_hint_lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.02, 0.95))
	_inspect_hint_lbl.add_theme_constant_override("outline_size", 3)
	_inspect_hint_lbl.text = "🔍 ZOOM DE INSPEÇÃO — Observe olhos, pele, pescoço, suor e gola"
	_inspect_hint_lbl.visible = false
	add_child(_inspect_hint_lbl)

	_rush_alert_lbl = Label.new()
	_rush_alert_lbl.position = Vector2(44, 48)
	_rush_alert_lbl.size = Vector2(588, 36)
	_rush_alert_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_rush_alert_lbl.add_theme_font_size_override("font_size", 18)
	_rush_alert_lbl.add_theme_color_override("font_color", Color(1.0, 0.28, 0.22))
	_rush_alert_lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.02, 0.96))
	_rush_alert_lbl.add_theme_constant_override("outline_size", 4)
	_rush_alert_lbl.visible = false
	add_child(_rush_alert_lbl)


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
	_rush_alert_lbl.add_theme_color_override("font_color", Color(1.0, 0.28, 0.22))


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
	var col: Color = Color(0.52, 0.98, 0.58)
	if _geiger_needle_msv >= 2.5:
		col = Color(0.98, 0.34, 0.26)
	elif _geiger_needle_msv >= 1.2:
		col = Color(0.98, 0.80, 0.28)
	_geiger_readout_lbl.add_theme_color_override("font_color", col)
	_geiger_readout_lbl.text = "GEIGER: %.1f mSv (%d%%)" % [_geiger_needle_msv, int(_geiger_progress * 100.0)]


func finish_geiger_animation() -> void:
	_geiger_active = false
	_geiger_readout_lbl.visible = false


func show_stamp(approved: bool) -> void:
	var col: Color = Color(0.32, 0.96, 0.52) if approved else Color(0.98, 0.32, 0.26)
	_stamp_box.position = Vector2(size.x * 0.22, size.y * 0.42)
	_stamp_box.size = Vector2(size.x * 0.56, 58.0)
	_stamp_label.text = "✔ EMBARCADO" if approved else "✕ PORTA FECHADA"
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

	if _char_rig != null and _char_rig.visible:
		var sc: float = lerpf(0.26, 0.98, _walk_progress)
		var cx: float = w * 0.50
		var feet_y: float = lerpf(h * 0.58, h * 1.04, _walk_progress)

		if _is_boarding:
			sc = lerpf(0.98, 1.32, _boarding_offset)
			cx += _boarding_offset * 310.0
			feet_y += _boarding_offset * 28.0
		elif _rejected_behind_glass:
			cx = w * 0.34 + sin(_time * 24.0) * 2.5
			feet_y = h * 0.96
			sc = 0.94

		_char_rig.scale = Vector2(sc, sc)
		_char_rig.position = Vector2(cx, feet_y)

		var sil: float = lerpf(0.92, 0.0, clampf((_walk_progress - 0.12) / 0.88, 0.0, 1.0))
		if _rejected_behind_glass:
			sil = 0.16
		var flick: float = 0.95 + 0.05 * sin(_time * (15.0 + urgency * 18.0))
		if fmod(_time, maxf(2.2, 5.4 - urgency * 3.2)) < 0.12:
			flick = 0.70
		_char_rig.silhouette_mix = sil
		_char_rig.light_flicker = flick

	# Zoom cinematográfico suave diretamente nos olhos, rosto e pescoço do personagem PS2!
	var cam_scale: float = lerpf(1.0, 2.25, _inspect_zoom)
	var is_pair: bool = (resident != null and resident.is_pair)
	var focus_pt := Vector2(w * (0.43 if is_pair else 0.50), h * 0.30)
	var target_pos: Vector2 = Vector2(w * 0.50, h * 0.50) - focus_pt * cam_scale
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
			var sx: float = w * 0.5 + side * (66.0 + float(s_idx) * 32.0) + sh.x
			var sy: float = h * 0.60 + float(s_idx) * 8.0 + sh.y
			var sc: float = 0.68 - float(s_idx) * 0.14
			var sway: float = sin(_time * 2.0 + float(s_idx) * 1.7) * 2.0
			c.draw_circle(Vector2(sx + sway, sy - 46.0 * sc), 9.5 * sc, Color(0.025, 0.03, 0.032, 0.86))
			c.draw_rect(Rect2(sx - 12.0 * sc + sway, sy - 35.0 * sc, 24.0 * sc, 48.0 * sc), Color(0.025, 0.03, 0.032, 0.86))

	# Cinzas/chuva caindo
	var ash_count: int = int(16 + urgency * 32)
	for i in range(ash_count):
		var ax: float = fmod(float(i) * 73.0 + sin(_time + float(i)) * 16.0, w)
		var ay: float = fmod(float(i) * 41.0 + _time * (48.0 + urgency * 90.0), h)
		c.draw_rect(Rect2(ax, ay, 2, 4), Color(0.76, 0.74, 0.68, 0.24 + urgency * 0.30))

	if _blast_flash > 0.02:
		c.draw_rect(Rect2(0, 0, w, h), Color(1.0, 0.88, 0.64, _blast_flash * 0.74))

	if (_rush_active or _rush_blocked) and _rush_kind != "":
		_draw_rush_entity(c, w, h)


func _draw_rush_entity(c: Control, w: float, h: float) -> void:
	var p: float = _rush_progress
	var cx: float = w * 0.5 + sin(_time * 24.0) * 10.0 * p
	if _rush_kind == "invader":
		var sc: float = lerpf(0.26, 1.18, p)
		var feet_y: float = lerpf(h * 0.58, h * 1.12, p)
		var bob: float = absf(sin(_time * 18.0)) * -12.0 * sc
		if _raider_tex != null:
			var rw: float = 240.0 * sc
			var rh: float = 368.0 * sc
			var tint: Color = Color(0.08, 0.08, 0.09).lerp(Color(0.95, 0.85, 0.82), clampf(p * 1.2, 0.0, 1.0))
			c.draw_texture_rect(_raider_tex, Rect2(cx - rw * 0.5, feet_y - rh + bob, rw, rh), false, tint)
			# Olhos hostis vermelhos brilhando no escuro!
			var eye_y: float = feet_y - rh * 0.84 + bob
			c.draw_circle(Vector2(cx - 8.0 * sc, eye_y), 3.2 * sc, Color(1.0, 0.22, 0.14))
			c.draw_circle(Vector2(cx + 8.0 * sc, eye_y), 3.2 * sc, Color(1.0, 0.22, 0.14))
		else:
			c.draw_circle(Vector2(cx, feet_y - 210.0 * sc + bob), 28.0 * sc, Color(0.08, 0.06, 0.06))
			c.draw_rect(Rect2(cx - 42.0 * sc, feet_y - 182.0 * sc + bob, 84.0 * sc, 110.0 * sc), Color(0.14, 0.08, 0.07))
	elif _rush_kind == "rad_dog":
		var sc: float = lerpf(0.25, 1.28, p)
		var gy: float = lerpf(h * 0.62, h * 0.96, p)
		var leap: float = absf(sin(_time * 16.0)) * -18.0 * sc
		c.draw_circle(Vector2(cx, gy - 46.0 * sc + leap), 46.0 * sc, Color(0.28, 0.95, 0.24, 0.20))
		c.draw_rect(Rect2(cx - 52.0 * sc, gy - 68.0 * sc + leap, 104.0 * sc, 36.0 * sc), Color(0.14, 0.16, 0.11))
		c.draw_circle(Vector2(cx, gy - 66.0 * sc + leap), 26.0 * sc, Color(0.17, 0.19, 0.13))
		c.draw_colored_polygon(PackedVector2Array([Vector2(cx - 22.0 * sc, gy - 82.0 * sc + leap), Vector2(cx - 10.0 * sc, gy - 82.0 * sc + leap), Vector2(cx - 24.0 * sc, gy - 108.0 * sc + leap)]), Color(0.11, 0.12, 0.09))
		c.draw_colored_polygon(PackedVector2Array([Vector2(cx + 22.0 * sc, gy - 82.0 * sc + leap), Vector2(cx + 10.0 * sc, gy - 82.0 * sc + leap), Vector2(cx + 24.0 * sc, gy - 108.0 * sc + leap)]), Color(0.11, 0.12, 0.09))
		c.draw_circle(Vector2(cx - 9.0 * sc, gy - 72.0 * sc + leap), 4.2 * sc, Color(0.48, 1.0, 0.28))
		c.draw_circle(Vector2(cx + 9.0 * sc, gy - 72.0 * sc + leap), 4.2 * sc, Color(0.48, 1.0, 0.28))
		c.draw_rect(Rect2(cx - 12.0 * sc, gy - 54.0 * sc + leap, 24.0 * sc, 10.0 * sc), Color(0.84, 0.88, 0.74))
		c.draw_rect(Rect2(cx - 42.0 * sc, gy - 34.0 * sc, 14.0 * sc, 34.0 * sc), Color(0.12, 0.13, 0.09))
		c.draw_rect(Rect2(cx + 28.0 * sc, gy - 34.0 * sc, 14.0 * sc, 34.0 * sc), Color(0.12, 0.13, 0.09))
	else:
		var sc: float = lerpf(0.25, 1.30, p)
		var gy: float = lerpf(h * 0.64, h * 0.97, p)
		var scurry: float = sin(_time * 24.0) * 10.0 * sc
		c.draw_circle(Vector2(cx + scurry, gy - 26.0 * sc), 38.0 * sc, Color(0.38, 0.98, 0.26, 0.22))
		c.draw_circle(Vector2(cx + scurry, gy - 24.0 * sc), 28.0 * sc, Color(0.18, 0.20, 0.14))
		c.draw_circle(Vector2(cx + scurry - 18.0 * sc, gy - 44.0 * sc), 9.0 * sc, Color(0.28, 0.22, 0.20))
		c.draw_circle(Vector2(cx + scurry + 18.0 * sc, gy - 44.0 * sc), 9.0 * sc, Color(0.28, 0.22, 0.20))
		c.draw_circle(Vector2(cx + scurry - 8.0 * sc, gy - 28.0 * sc), 4.0 * sc, Color(0.55, 1.0, 0.30))
		c.draw_circle(Vector2(cx + scurry + 8.0 * sc, gy - 28.0 * sc), 4.0 * sc, Color(0.55, 1.0, 0.30))
		c.draw_line(Vector2(cx + scurry + 24.0 * sc, gy - 14.0 * sc), Vector2(cx + scurry + 68.0 * sc, gy - 24.0 * sc + sin(_time * 20.0) * 8.0), Color(0.46, 0.32, 0.30), 5.0 * sc)


func _draw_wagon_door_and_frame() -> void:
	var c: Control = _door_overlay
	var w: float = c.size.x
	var h: float = c.size.y

	var inner_l: float = 48.0
	var inner_r: float = w - 48.0
	var inner_t: float = 24.0
	var inner_b: float = h - 14.0
	var inner_w: float = inner_r - inner_l
	var inner_h: float = inner_b - inner_t

	# === PORTAS DUPLAS ("FRENCH DOORS") COM TEXTURA PBR DE AÇO ENFERRUJADO E VIDRO REAL ===
	var half_w: float = inner_w * 0.5
	var slide_dist: float = _door_open * (half_w - 14.0)
	var left_leaf_x: float = inner_l - slide_dist
	var right_leaf_x: float = inner_l + half_w + slide_dist

	if _door_left_tex != null and _door_right_tex != null:
		# Folha esquerda desliza para a esquerda; folha direita (textura própria!) desliza para a direita!
		c.draw_texture_rect(_door_left_tex, Rect2(left_leaf_x, inner_t, half_w, inner_h), false)
		c.draw_texture_rect(_door_right_tex, Rect2(right_leaf_x, inner_t, half_w, inner_h), false)
	else:
		c.draw_rect(Rect2(left_leaf_x, inner_t, half_w, inner_h), Color(0.42, 0.11, 0.10))
		c.draw_rect(Rect2(right_leaf_x, inner_t, half_w, inner_h), Color(0.42, 0.11, 0.10))

	# Moldura blindada do vagão com textura de aço rebitado enferrujado!
	if _steel_tex != null:
		var dark_tint := Color(0.55, 0.52, 0.50)
		c.draw_texture_rect_region(_steel_tex, Rect2(0, 0, inner_l, h), Rect2(0, 0, inner_l * 2.0, h * 2.0), dark_tint)
		c.draw_texture_rect_region(_steel_tex, Rect2(inner_r, 0, w - inner_r, h), Rect2(128, 0, (w - inner_r) * 2.0, h * 2.0), dark_tint)
		c.draw_texture_rect_region(_steel_tex, Rect2(0, 0, w, inner_t), Rect2(0, 0, w, inner_t * 2.0), dark_tint)
		c.draw_texture_rect_region(_steel_tex, Rect2(0, inner_b, w, h - inner_b), Rect2(0, 64, w, (h - inner_b) * 2.0), dark_tint)
	else:
		c.draw_rect(Rect2(0, 0, inner_l, h), Color(0.09, 0.085, 0.08))
		c.draw_rect(Rect2(inner_r, 0, w - inner_r, h), Color(0.09, 0.085, 0.08))
		c.draw_rect(Rect2(0, 0, w, inner_t), Color(0.09, 0.085, 0.08))
		c.draw_rect(Rect2(0, inner_b, w, h - inner_b), Color(0.09, 0.085, 0.08))

	# Faixa de alerta industrial rachada no topo do batente da porta!
	if _hazard_tex != null:
		c.draw_texture_rect_region(_hazard_tex, Rect2(inner_l, inner_t - 9.0, inner_w, 9.0), Rect2(0, 0, inner_w, 28.0), Color(0.92, 0.90, 0.84))

	# Corrimão tubular metálico interno esquerdo com sombra e brilho especular
	c.draw_rect(Rect2(17, 74, 12, 168), Color(0.0, 0.0, 0.0, 0.55))
	c.draw_rect(Rect2(14, 70, 12, 168), Color(0.24, 0.23, 0.21))
	c.draw_rect(Rect2(15, 70, 4, 168), Color(0.50, 0.48, 0.44))
	c.draw_rect(Rect2(8, 76, 18, 10), Color(0.18, 0.16, 0.15))
	c.draw_rect(Rect2(8, 222, 18, 10), Color(0.18, 0.16, 0.15))

	# Sombra interna chanfrada do batente
	c.draw_rect(Rect2(inner_l, inner_t, inner_w, inner_h), Color(0.03, 0.03, 0.03), false, 3.0)

	# Mira óptica tática quando o Zoom de Inspeção está ligado!
	if _inspect_zoom > 0.1:
		var a: float = _inspect_zoom * 0.72
		var lens_c := Vector2(w * 0.5, h * 0.50)
		c.draw_arc(lens_c, 134.0, 0.0, TAU, 56, Color(0.42, 0.94, 0.86, a), 2.0)
		c.draw_arc(lens_c, 140.0, 0.0, TAU, 56, Color(0.08, 0.18, 0.16, a), 3.0)
		c.draw_line(lens_c + Vector2(-150, 0), lens_c + Vector2(-120, 0), Color(0.42, 0.94, 0.86, a), 2.0)
		c.draw_line(lens_c + Vector2(120, 0), lens_c + Vector2(150, 0), Color(0.42, 0.94, 0.86, a), 2.0)
		c.draw_line(lens_c + Vector2(0, -150), lens_c + Vector2(0, -120), Color(0.42, 0.94, 0.86, a), 2.0)
		c.draw_line(lens_c + Vector2(0, 120), lens_c + Vector2(0, 150), Color(0.42, 0.94, 0.86, a), 2.0)

	if urgency > 0.40:
		var red_pulse: float = (urgency - 0.40) * (0.35 + 0.65 * (0.5 + 0.5 * sin(_time * (6.0 + urgency * 10.0))))
		c.draw_rect(Rect2(0, 0, w, h), Color(0.95, 0.14, 0.10, red_pulse * 0.28))

	# === MEDIDOR GEIGER ANALÓGICO ÂMBAR RETROILUMINADO (TEXTURA REAL VU + AGULHA FÍSICA!) ===
	if _geiger_active:
		var scan_y: float = 28.0 + absf(sin(_geiger_progress * PI * 2.0)) * (h - 170.0)
		var danger_col: Color = Color(0.98, 0.28, 0.22, 0.85) if _geiger_needle_msv >= 2.2 else Color(0.36, 0.98, 0.48, 0.82)
		c.draw_rect(Rect2(inner_l, scan_y, inner_w, 4), danger_col)
		c.draw_rect(Rect2(inner_l, scan_y - 8, inner_w, 20), Color(danger_col.r, danger_col.g, danger_col.b, 0.16))

		var mw: float = 200.0
		var mh: float = 148.0
		var mx: float = w * 0.5 - mw * 0.5
		var my: float = h - mh - 26.0
		# Sombra projetada do aparelho físico Geiger
		c.draw_rect(Rect2(mx + 6, my + 8, mw, mh), Color(0.0, 0.0, 0.0, 0.65))
		if _vu_geiger_tex != null:
			c.draw_texture_rect(_vu_geiger_tex, Rect2(mx, my, mw, mh), false)
			# Pivô inferior do ponteiro alinhado ao arco 0..5 mSv do medidor analógico!
			var pivot := Vector2(mx + mw * 0.5, my + mh * 0.78)
			var norm: float = clampf(_geiger_needle_msv / 5.0, 0.0, 1.0)
			var ang: float = lerpf(-PI * 0.5 - 0.66, -PI * 0.5 + 0.66, norm)
			var needle_len: float = mh * 0.52
			var tip := pivot + Vector2(cos(ang), sin(ang)) * needle_len
			# Sombra da agulha no visor iluminado + agulha preta afilada!
			c.draw_line(pivot + Vector2(2, 2), tip + Vector2(2, 2), Color(0.0, 0.0, 0.0, 0.35), 3.0)
			c.draw_line(pivot, tip, Color(0.10, 0.08, 0.06), 2.8)
			c.draw_circle(pivot, 5.5, Color(0.16, 0.14, 0.12))
			c.draw_circle(pivot, 2.5, Color(0.55, 0.50, 0.44))
		else:
			c.draw_rect(Rect2(mx, my, mw, mh), Color(0.10, 0.10, 0.09))

	# Luz piloto física de sirene no canto superior direito da moldura do vagão
	var siren_on: bool = sin(_time * (4.0 + urgency * 12.0)) > 0.0
	var led_tex: Texture2D = _led_red_on if urgency > 0.45 else _led_amber_on
	if led_tex != null:
		c.draw_texture_rect(led_tex, Rect2(w - 36, 28, 22, 22), false, Color.WHITE if siren_on else Color(0.35, 0.35, 0.35))
	c.draw_rect(Rect2(0, 0, w, h), Color(0.04, 0.04, 0.04), false, 4.0)
