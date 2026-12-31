class_name WagonDoorView
extends Control

## Janela do Vagão da Arca #04 em estilo PS1/PS2 Skeuomórfico ("Last Route" + "Quarantine Zone"):
## - Fundo fotográfico sombrio das estações + dithering retrô Bayer 4x4
## - Personagens PS2 com rig articulado de pernas/braços/cabeça (GateCharacterRig)
## - Ameaças (Cachorro, Rato e Maníaco) com TROCA REAL DE 3 SPRITES DE ATAQUE (boca aberta, salto, golpe!)
## - Portas duplas ("French Doors") + Medidor Geiger analógico VU + fala da criança atrás do vidro!

const DITHER_SHADER_PATH: String = "res://shaders/dither_retro.gdshader"
const STATION_BG_PATHS: Array[String] = [
	"res://assets/textures/stations/station_tunnel_industrial.jpg",
	"res://assets/textures/stations/station_bunker_corridor.jpg"
]
const MANIAC_FRAME_PATHS: Array[String] = [
	"res://assets/textures/chars/threat_maniac.png",
	"res://assets/textures/chars/threat_maniac_f2.png",
	"res://assets/textures/chars/threat_maniac_f3.png"
]
const RAD_DOG_FRAME_PATHS: Array[String] = [
	"res://assets/textures/chars/threat_rad_dog.png",
	"res://assets/textures/chars/threat_rad_dog_f2.png",
	"res://assets/textures/chars/threat_rad_dog_f3.png"
]
const RAD_RAT_FRAME_PATHS: Array[String] = [
	"res://assets/textures/chars/threat_rad_rat.png",
	"res://assets/textures/chars/threat_rad_rat_f2.png",
	"res://assets/textures/chars/threat_rad_rat_f3.png"
]

var resident: ResidentData
var urgency: float = 0.0

var _station_textures: Array[Texture2D] = []
var _door_left_tex: Texture2D
var _door_right_tex: Texture2D
var _steel_tex: Texture2D
var _hazard_tex: Texture2D
var _vu_geiger_tex: Texture2D
var _maniac_frames: Array[Texture2D] = []
var _rad_dog_frames: Array[Texture2D] = []
var _rad_rat_frames: Array[Texture2D] = []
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
var _queue_silhouettes: int = 0
var _walk_tween: Tween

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
var _reject_quote_bg: ColorRect
var _reject_quote_lbl: Label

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


func _load_frame_set(paths: Array[String], target: Array[Texture2D]) -> void:
	target.clear()
	for p: String in paths:
		if ResourceLoader.exists(p):
			var tex := load(p) as Texture2D
			if tex != null:
				target.append(tex)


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
	_load_frame_set(MANIAC_FRAME_PATHS, _maniac_frames)
	_load_frame_set(RAD_DOG_FRAME_PATHS, _rad_dog_frames)
	_load_frame_set(RAD_RAT_FRAME_PATHS, _rad_rat_frames)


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
	_viewport.size = Vector2i(696, 536)
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_vp_container.add_child(_viewport)

	_world_container = Node2D.new()
	_viewport.add_child(_world_container)

	_scene_root = Control.new()
	_scene_root.size = Vector2(696, 536)
	_scene_root.draw.connect(_draw_station_background)
	_world_container.add_child(_scene_root)

	_char_rig = GateCharacterRig.new()
	_world_container.add_child(_char_rig)

	_door_overlay = Control.new()
	_door_overlay.size = Vector2(696, 536)
	_door_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_door_overlay.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_door_overlay.draw.connect(_draw_wagon_door_and_frame)
	_viewport.add_child(_door_overlay)


func _build_smooth_overlays() -> void:
	_stamp_box = SkeuoUI.make_panel(Vector2(140, 220), Vector2(416, 68), "crt_amber")
	_stamp_box.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_stamp_box.visible = false
	add_child(_stamp_box)

	_stamp_label = Label.new()
	_stamp_label.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_stamp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stamp_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_stamp_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	_stamp_label.add_theme_font_size_override("font_size", 28)
	_stamp_label.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.02, 0.92))
	_stamp_label.add_theme_constant_override("outline_size", 3)
	_stamp_box.add_child(_stamp_label)

	_geiger_readout_lbl = Label.new()
	_geiger_readout_lbl.position = Vector2(148, 496)
	_geiger_readout_lbl.size = Vector2(400, 30)
	_geiger_readout_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_geiger_readout_lbl.add_theme_font_size_override("font_size", 19)
	_geiger_readout_lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.02, 0.95))
	_geiger_readout_lbl.add_theme_constant_override("outline_size", 3)
	_geiger_readout_lbl.visible = false
	add_child(_geiger_readout_lbl)

	_drive_status_lbl = Label.new()
	_drive_status_lbl.position = Vector2(56, 32)
	_drive_status_lbl.size = Vector2(584, 34)
	_drive_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_drive_status_lbl.add_theme_font_size_override("font_size", 20)
	_drive_status_lbl.add_theme_color_override("font_color", Color(0.98, 0.78, 0.30))
	_drive_status_lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.02, 0.95))
	_drive_status_lbl.add_theme_constant_override("outline_size", 3)
	_drive_status_lbl.visible = false
	add_child(_drive_status_lbl)

	_inspect_hint_lbl = Label.new()
	_inspect_hint_lbl.position = Vector2(36, 32)
	_inspect_hint_lbl.size = Vector2(624, 30)
	_inspect_hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_inspect_hint_lbl.add_theme_font_size_override("font_size", 17)
	_inspect_hint_lbl.add_theme_color_override("font_color", Color(0.54, 0.96, 0.90))
	_inspect_hint_lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.02, 0.95))
	_inspect_hint_lbl.add_theme_constant_override("outline_size", 3)
	_inspect_hint_lbl.text = "🔍 ZOOM — Observe olhos, pele, pescoço, suor e gola"
	_inspect_hint_lbl.visible = false
	add_child(_inspect_hint_lbl)

	_rush_alert_lbl = Label.new()
	_rush_alert_lbl.position = Vector2(28, 52)
	_rush_alert_lbl.size = Vector2(640, 66)
	_rush_alert_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_rush_alert_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_rush_alert_lbl.add_theme_font_size_override("font_size", 23)
	_rush_alert_lbl.add_theme_color_override("font_color", Color(1.0, 0.28, 0.22))
	_rush_alert_lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.02, 0.96))
	_rush_alert_lbl.add_theme_constant_override("outline_size", 4)
	_rush_alert_lbl.visible = false
	add_child(_rush_alert_lbl)

	# Caixa de legenda escrita para a fala atrás do vidro ao barrar/recusar um sobrevivente
	_reject_quote_bg = ColorRect.new()
	_reject_quote_bg.position = Vector2(26, 404)
	_reject_quote_bg.size = Vector2(644, 114)
	_reject_quote_bg.color = Color(0.03, 0.035, 0.04, 0.86)
	_reject_quote_bg.visible = false
	add_child(_reject_quote_bg)

	_reject_quote_lbl = Label.new()
	_reject_quote_lbl.position = Vector2(14, 8)
	_reject_quote_lbl.size = Vector2(616, 98)
	_reject_quote_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_reject_quote_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_reject_quote_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_reject_quote_lbl.add_theme_font_size_override("font_size", 21)
	_reject_quote_lbl.add_theme_color_override("font_color", Color(1.0, 0.94, 0.86))
	_reject_quote_lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.02, 0.98))
	_reject_quote_lbl.add_theme_constant_override("outline_size", 4)
	_reject_quote_bg.add_child(_reject_quote_lbl)


func start_rush_threat(kind: String) -> void:
	set_inspect_zoom(false)
	_rush_kind = kind
	_rush_progress = 0.0
	_rush_active = true
	_rush_blocked = false
	if _char_rig != null:
		_char_rig.visible = false
	if kind == "maniac":
		_rush_alert_lbl.text = "⚠ MANÍACO ARMADO ATACANDO! FECHE A PORTA!"
	elif kind == "rad_dog":
		_rush_alert_lbl.text = "☢ CACHORRO RADIOATIVO PULANDO! FECHE A PORTA!"
	else:
		_rush_alert_lbl.text = "☢ RATO RADIOATIVO INVADINDO! FECHE A PORTA!"
	_rush_alert_lbl.visible = true
	AudioManager.play_alert()
	AudioManager.play_threat_snarl(kind)


func update_rush_threat(progress: float) -> void:
	_rush_progress = clampf(progress, 0.0, 1.0)
	_rush_alert_lbl.modulate.a = 0.50 + 0.50 * sin(_time * 26.0)
	_shake_amount = maxf(_shake_amount, 2.0 + _rush_progress * 8.5)


func block_rush_threat() -> void:
	_rush_active = false
	_rush_blocked = true
	_rush_alert_lbl.text = "✔ PORTA BATIDA A TEMPO — BLOQUEADO!"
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


func is_current_female() -> bool:
	return _char_rig != null and _char_rig.is_female_current()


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
	if _reject_quote_bg != null:
		_reject_quote_bg.visible = false

	_char_rig.set_resident(r)
	_char_rig.visible = (r != null)
	_char_rig.mode = GateCharacterRig.RigMode.WALKING
	_char_rig.is_talking = false

	_animate_door(1.0, 0.36)
	AudioManager.play_wet_footsteps(1.0)
	_walk_progress = 0.0
	_is_walking = true
	if _walk_tween != null and _walk_tween.is_valid():
		_walk_tween.kill()
	_walk_tween = create_tween()
	_walk_tween.set_trans(Tween.TRANS_SINE)
	_walk_tween.set_ease(Tween.EASE_OUT)
	_walk_tween.tween_property(self, "_walk_progress", 1.0, 1.25)
	_walk_tween.finished.connect(func() -> void:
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
	if not is_inside_tree():
		return
	_char_rig.visible = false
	_is_boarding = false

	_animate_door(0.0, 0.28)
	AudioManager.play_door_slam()
	await get_tree().create_timer(0.28, false).timeout
	if not is_inside_tree():
		return
	await _play_driving_between_stops(0.55)


func play_reject_and_drive_sequence(reject_line: String = "", is_child_family: bool = false) -> void:
	set_inspect_zoom(false)
	if _walk_tween != null and _walk_tween.is_valid():
		_walk_tween.kill()
	_rejected_behind_glass = true
	_char_rig.mode = GateCharacterRig.RigMode.REJECTED_GLASS
	_shake_amount = 0.0 if SaveManager.reduce_motion else 9.0
	_animate_door(0.0, 0.18)
	AudioManager.play_door_slam()

	if reject_line != "":
		await get_tree().create_timer(0.20, false).timeout
		if not is_inside_tree():
			return
		if is_child_family:
			AudioManager.play_sad_chime()
			_reject_quote_bg.color = Color(0.06, 0.03, 0.035, 0.90)
			_reject_quote_lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.82))
			_reject_quote_lbl.add_theme_font_size_override("font_size", 21)
		else:
			AudioManager.play_stamp_reject()
			_reject_quote_bg.color = Color(0.03, 0.035, 0.04, 0.86)
			_reject_quote_lbl.add_theme_color_override("font_color", Color(1.0, 0.95, 0.86))
			_reject_quote_lbl.add_theme_font_size_override("font_size", 22)
		_reject_quote_lbl.text = reject_line
		_reject_quote_bg.visible = true
		_reject_quote_bg.modulate.a = 0.0
		var tw_p := create_tween()
		tw_p.tween_property(_reject_quote_bg, "modulate:a", 1.0, 0.25)
		await get_tree().create_timer(2.85 if is_child_family else 1.45, false).timeout
		if not is_inside_tree():
			return
		_reject_quote_bg.visible = false
	else:
		await get_tree().create_timer(0.65, false).timeout
		if not is_inside_tree():
			return

	_rejected_behind_glass = false
	_char_rig.visible = false
	await _play_driving_between_stops(0.56)


func close_doors() -> void:
	set_inspect_zoom(false)
	_animate_door(0.0, 0.28)


func _play_driving_between_stops(duration: float) -> void:
	_is_driving = true
	_drive_status_lbl.text = "▶ VAGÃO EM MOVIMENTO — PRÓXIMA ESTAÇÃO..."
	_drive_status_lbl.visible = true
	AudioManager.play_rail_move()
	await get_tree().create_timer(duration, false).timeout
	if not is_inside_tree():
		return
	_is_driving = false
	_drive_status_lbl.visible = false


func trigger_blast_flash(intensity: float = 0.8) -> void:
	if SaveManager.reduce_motion:
		_blast_flash = clampf(intensity * 0.18, 0.0, 0.20)
		return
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
	var tag: String = "✔"
	if _geiger_needle_msv >= 2.5:
		col = Color(0.98, 0.34, 0.26)
		tag = "☢ ALTO"
	elif _geiger_needle_msv >= 1.2:
		col = Color(0.98, 0.80, 0.28)
		tag = "▲ MÉDIO"
	_geiger_readout_lbl.add_theme_color_override("font_color", col)
	_geiger_readout_lbl.text = "%s GEIGER: %.1f mSv (%d%%)" % [tag, _geiger_needle_msv, int(_geiger_progress * 100.0)]


func finish_geiger_animation() -> void:
	_geiger_active = false
	_geiger_readout_lbl.visible = false


func show_stamp(approved: bool) -> void:
	var col: Color = Color(0.32, 0.96, 0.52) if approved else Color(0.98, 0.32, 0.26)
	_stamp_box.position = Vector2(size.x * 0.18, size.y * 0.42)
	_stamp_box.size = Vector2(size.x * 0.64, 66.0)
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
		_drive_scroll = fmod(_drive_scroll + delta * 540.0, 696.0)

	_update_character_and_camera()
	_scene_root.queue_redraw()
	_door_overlay.queue_redraw()


func _update_character_and_camera() -> void:
	var w: float = _scene_root.size.x
	var h: float = _scene_root.size.y

	if _char_rig != null and _char_rig.visible:
		var sc: float = lerpf(0.30, 1.24, _walk_progress)
		var cx: float = w * 0.50
		var feet_y: float = lerpf(h * 0.58, h * 1.02, _walk_progress)

		if _is_boarding:
			sc = lerpf(1.24, 1.56, _boarding_offset)
			cx += _boarding_offset * 340.0
			feet_y += _boarding_offset * 28.0
		elif _rejected_behind_glass:
			if resident != null and resident.is_pair:
				# Enquadra o pai e a criança doente juntos olhando preocupados através dos vidros das portas fechadas
				cx = w * 0.46 + sin(_time * 8.0) * 1.2
				feet_y = h * 1.08
				sc = 1.20
			else:
				# Close-up dramático do rosto colado na janela esquerda da porta vermelha fechada
				cx = w * 0.285 + sin(_time * 26.0) * 2.5
				feet_y = h * 1.22
				sc = 1.44

		_char_rig.scale = Vector2(sc, sc)
		_char_rig.position = Vector2(cx, feet_y)

		# Efeito Last Route (00:05 -> 00:08): vem totalmente na sombra escura e só revela o rosto perto da porta!
		var sil: float = lerpf(0.98, 0.0, clampf((_walk_progress - 0.52) / 0.44, 0.0, 1.0))
		if _rejected_behind_glass:
			sil = 0.08
		var flick: float = 0.95 + 0.05 * sin(_time * (15.0 + urgency * 18.0))
		if fmod(_time, maxf(2.2, 5.4 - urgency * 3.2)) < 0.12:
			flick = 0.70
		_char_rig.silhouette_mix = sil
		_char_rig.light_flicker = flick

	# Zoom cinematográfico nítido no rosto, olhos, pescoço e gola (estilo Quarantine Zone!)
	var cam_scale: float = lerpf(1.0, 2.70, _inspect_zoom)
	var is_pair: bool = (resident != null and resident.is_pair)
	var focus_pt := Vector2(w * (0.42 if is_pair else 0.50), h * 0.24)
	var target_pos: Vector2 = Vector2(w * 0.50, h * 0.50) - focus_pt * cam_scale
	_world_container.scale = Vector2(cam_scale, cam_scale)
	_world_container.position = Vector2.ZERO.lerp(target_pos, _inspect_zoom)

	if _vp_container != null and _vp_container.material is ShaderMaterial:
		var sm := _vp_container.material as ShaderMaterial
		sm.set_shader_parameter("pixel_scale", lerpf(1.75, 1.0, _inspect_zoom))
		sm.set_shader_parameter("dither_strength", lerpf(0.068, 0.022, _inspect_zoom))


func _draw_station_background() -> void:
	var c: Control = _scene_root
	var w: float = c.size.x
	var h: float = c.size.y
	var total_shake: float = 0.0 if SaveManager.reduce_motion else (_shake_amount + (2.5 if _is_driving else urgency * 1.8))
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
				c.draw_circle(Vector2(lx + 40, 140), 46.0, Color(0.98, 0.68, 0.24, 0.22))
		else:
			c.draw_texture_rect(tex, Rect2(-12 + sh.x, -10 + sh.y, w + 24, h + 20), false, tint)
	else:
		c.draw_rect(Rect2(0, 0, w, h), Color(0.07, 0.08, 0.07))

	# Silhuetas sombrias da fila ao fundo na neblina
	if not _is_driving:
		for s_idx in range(_queue_silhouettes):
			var side: float = -1.0 if s_idx % 2 == 0 else 1.0
			var sx: float = w * 0.5 + side * (72.0 + float(s_idx) * 36.0) + sh.x
			var sy: float = h * 0.60 + float(s_idx) * 10.0 + sh.y
			var sc: float = 0.74 - float(s_idx) * 0.14
			var sway: float = sin(_time * 2.0 + float(s_idx) * 1.7) * 2.5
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


func _pick_rush_frame(frames: Array[Texture2D], p: float, fps: float) -> Texture2D:
	if frames.is_empty():
		return null
	if frames.size() == 1:
		return frames[0]
	var step: int = int(floor(_time * fps))
	if frames.size() >= 3:
		# Fase inicial de corrida (p < 0.56): alterna frame 0 <-> frame 1 (passada rápida!)
		# Fase final de bote/ataque (p >= 0.56): alterna rápido para frame 2 (BOCA ESCANCARADA / SALTO / GOLPE!)
		if p < 0.56:
			return frames[step % 2]
		else:
			return frames[2] if (step % 3 != 0) else frames[1]
	return frames[step % frames.size()]


func _draw_rush_entity(c: Control, w: float, h: float) -> void:
	var p: float = _rush_progress
	var ap: float = pow(p, 1.32)
	var cx: float = w * 0.5 + sin(_time * 28.0) * 14.0 * ap
	var fog_tint: Color = Color(0.10, 0.11, 0.10).lerp(Color(1.0, 0.94, 0.90), clampf(p * 1.45, 0.0, 1.0))

	if _rush_kind == "maniac":
		var sc: float = lerpf(0.36, 1.56, ap)
		var feet_y: float = lerpf(h * 0.58, h * 1.15, ap)
		var bob: float = absf(sin(_time * 24.0)) * -16.0 * sc
		var rw: float = 264.0 * sc
		var rh: float = 382.0 * sc
		var tex := _pick_rush_frame(_maniac_frames, p, 9.5)
		if tex != null:
			c.draw_texture_rect(tex, Rect2(cx - rw * 0.5, feet_y - rh + bob, rw, rh), false, fog_tint)
			var glint: float = 0.4 + 0.6 * sin(_time * 26.0)
			c.draw_circle(Vector2(cx - 48.0 * sc, feet_y - rh * 0.58 + bob), 11.0 * sc, Color(1.0, 0.96, 0.88, 0.28 * glint))
		else:
			c.draw_rect(Rect2(cx - 42.0 * sc, feet_y - 182.0 * sc + bob, 84.0 * sc, 110.0 * sc), Color(0.22, 0.10, 0.08))
	elif _rush_kind == "rad_dog":
		var sc: float = lerpf(0.32, 1.72, ap)
		var feet_y: float = lerpf(h * 0.62, h * 1.08, ap)
		var leap: float = absf(sin(_time * 24.0)) * -30.0 * sc
		var dw: float = 290.0 * sc
		var dh: float = 290.0 * sc
		c.draw_circle(Vector2(cx, feet_y - dh * 0.45 + leap), dw * 0.42, Color(0.32, 0.98, 0.24, 0.22 * p))
		var tex := _pick_rush_frame(_rad_dog_frames, p, 11.0)
		if tex != null:
			c.draw_texture_rect(tex, Rect2(cx - dw * 0.5, feet_y - dh + leap, dw, dh), false, fog_tint)
		else:
			c.draw_rect(Rect2(cx - 52.0 * sc, feet_y - 68.0 * sc + leap, 104.0 * sc, 36.0 * sc), Color(0.18, 0.22, 0.14))
	else:
		var sc: float = lerpf(0.30, 1.60, ap)
		var feet_y: float = lerpf(h * 0.66, h * 1.06, ap)
		var scurry_x: float = sin(_time * 34.0) * 20.0 * sc
		var scurry_y: float = absf(sin(_time * 30.0)) * -16.0 * sc
		var rw: float = 250.0 * sc
		var rh: float = 250.0 * sc
		c.draw_circle(Vector2(cx + scurry_x, feet_y - rh * 0.42 + scurry_y), rw * 0.36, Color(0.45, 0.98, 0.26, 0.22 * p))
		var tex := _pick_rush_frame(_rad_rat_frames, p, 12.5)
		if tex != null:
			c.draw_texture_rect(tex, Rect2(cx + scurry_x - rw * 0.5, feet_y - rh + scurry_y, rw, rh), false, fog_tint)
		else:
			c.draw_circle(Vector2(cx + scurry_x, feet_y - 24.0 * sc), 28.0 * sc, Color(0.20, 0.24, 0.16))


func _draw_wagon_door_and_frame() -> void:
	var c: Control = _door_overlay
	var w: float = c.size.x
	var h: float = c.size.y

	var inner_l: float = 46.0
	var inner_r: float = w - 46.0
	var inner_t: float = 24.0
	var inner_b: float = h - 14.0
	var inner_w: float = inner_r - inner_l
	var inner_h: float = inner_b - inner_t

	# === PORTAS DUPLAS ("FRENCH DOORS") ===
	var half_w: float = inner_w * 0.5
	var slide_dist: float = _door_open * (half_w - 14.0)
	var left_leaf_x: float = inner_l - slide_dist
	var right_leaf_x: float = inner_l + half_w + slide_dist

	if _door_left_tex != null and _door_right_tex != null:
		c.draw_texture_rect(_door_left_tex, Rect2(left_leaf_x, inner_t, half_w, inner_h), false)
		c.draw_texture_rect(_door_right_tex, Rect2(right_leaf_x, inner_t, half_w, inner_h), false)
	else:
		c.draw_rect(Rect2(left_leaf_x, inner_t, half_w, inner_h), Color(0.42, 0.11, 0.10))
		c.draw_rect(Rect2(right_leaf_x, inner_t, half_w, inner_h), Color(0.42, 0.11, 0.10))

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

	if _hazard_tex != null:
		c.draw_texture_rect_region(_hazard_tex, Rect2(inner_l, inner_t - 9.0, inner_w, 9.0), Rect2(0, 0, inner_w, 28.0), Color(0.92, 0.90, 0.84))

	c.draw_rect(Rect2(17, 94, 12, 220), Color(0.0, 0.0, 0.0, 0.55))
	c.draw_rect(Rect2(14, 90, 12, 220), Color(0.24, 0.23, 0.21))
	c.draw_rect(Rect2(15, 90, 4, 220), Color(0.50, 0.48, 0.44))
	c.draw_rect(Rect2(8, 96, 18, 10), Color(0.18, 0.16, 0.15))
	c.draw_rect(Rect2(8, 294, 18, 10), Color(0.18, 0.16, 0.15))

	c.draw_rect(Rect2(inner_l, inner_t, inner_w, inner_h), Color(0.03, 0.03, 0.03), false, 3.0)

	if _inspect_zoom > 0.1:
		var a: float = _inspect_zoom * 0.72
		var lens_c := Vector2(w * 0.5, h * 0.50)
		c.draw_arc(lens_c, 154.0, 0.0, TAU, 56, Color(0.42, 0.94, 0.86, a), 2.2)
		c.draw_arc(lens_c, 160.0, 0.0, TAU, 56, Color(0.08, 0.18, 0.16, a), 3.0)
		c.draw_line(lens_c + Vector2(-172, 0), lens_c + Vector2(-138, 0), Color(0.42, 0.94, 0.86, a), 2.2)
		c.draw_line(lens_c + Vector2(138, 0), lens_c + Vector2(172, 0), Color(0.42, 0.94, 0.86, a), 2.2)
		c.draw_line(lens_c + Vector2(0, -172), lens_c + Vector2(0, -138), Color(0.42, 0.94, 0.86, a), 2.2)
		c.draw_line(lens_c + Vector2(0, 138), lens_c + Vector2(0, 172), Color(0.42, 0.94, 0.86, a), 2.2)

	if urgency > 0.40:
		var red_pulse: float = (urgency - 0.40) * (0.35 + 0.65 * (0.5 + 0.5 * sin(_time * (6.0 + urgency * 10.0))))
		c.draw_rect(Rect2(0, 0, w, h), Color(0.95, 0.14, 0.10, red_pulse * 0.28))

	if _geiger_active:
		var scan_y: float = 28.0 + absf(sin(_geiger_progress * PI * 2.0)) * (h - 210.0)
		var danger_col: Color = Color(0.98, 0.28, 0.22, 0.85) if _geiger_needle_msv >= 2.2 else Color(0.36, 0.98, 0.48, 0.82)
		c.draw_rect(Rect2(inner_l, scan_y, inner_w, 4), danger_col)
		c.draw_rect(Rect2(inner_l, scan_y - 8, inner_w, 20), Color(danger_col.r, danger_col.g, danger_col.b, 0.16))

		var mw: float = 224.0
		var mh: float = 166.0
		var mx: float = w * 0.5 - mw * 0.5
		var my: float = h - mh - 42.0
		c.draw_rect(Rect2(mx + 6, my + 8, mw, mh), Color(0.0, 0.0, 0.0, 0.65))
		if _vu_geiger_tex != null:
			c.draw_texture_rect(_vu_geiger_tex, Rect2(mx, my, mw, mh), false)
			var pivot := Vector2(mx + mw * 0.5, my + mh * 0.78)
			var norm: float = clampf(_geiger_needle_msv / 5.0, 0.0, 1.0)
			var ang: float = lerpf(-PI * 0.5 - 0.66, -PI * 0.5 + 0.66, norm)
			var needle_len: float = mh * 0.52
			var tip := pivot + Vector2(cos(ang), sin(ang)) * needle_len
			c.draw_line(pivot + Vector2(2, 2), tip + Vector2(2, 2), Color(0.0, 0.0, 0.0, 0.35), 3.0)
			c.draw_line(pivot, tip, Color(0.10, 0.08, 0.06), 3.0)
			c.draw_circle(pivot, 6.0, Color(0.16, 0.14, 0.12))
			c.draw_circle(pivot, 2.8, Color(0.55, 0.50, 0.44))
		else:
			c.draw_rect(Rect2(mx, my, mw, mh), Color(0.10, 0.10, 0.09))

	var siren_on: bool = sin(_time * (4.0 + urgency * 12.0)) > 0.0
	var led_tex: Texture2D = _led_red_on if urgency > 0.45 else _led_amber_on
	if led_tex != null:
		c.draw_texture_rect(led_tex, Rect2(w - 38, 28, 24, 24), false, Color.WHITE if siren_on else Color(0.35, 0.35, 0.35))
	c.draw_rect(Rect2(0, 0, w, h), Color(0.04, 0.04, 0.04), false, 4.0)
