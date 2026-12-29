class_name WagonDoorView
extends Control

## Janela do Vagão da Arca #04 no estilo "Last Route" (2.5D em camadas + Dithering Bayer 4x4):
## - Camada 1: Estação/túnel sombrio em perspectiva (com rolagem rápida atrás dos vidros ao dirigir!)
## - Camada 2: Fila de sobreviventes caminhando da silhueta na neblina até a porta + embarque
## - Camada 3: Porta metálica vermelha enferrujada com 2 JANELAS DE VIDRO TRANSPARENTES
##   (permite ver o sobrevivente barrado encarando atrás do vidro e as luzes do túnel passando!)
## - Camada 4: Shader de Ordered Dithering retrô aplicado sobre o SubViewport (UI fora fica lisa!)

const DITHER_SHADER_PATH: String = "res://shaders/dither_retro.gdshader"
const CUTOUT_SHADER_PATH: String = "res://shaders/character_cutout.gdshader"
const STATION_BG_PATHS: Array[String] = [
	"res://assets/textures/stations/station_tunnel_industrial.jpg",
	"res://assets/textures/stations/station_bunker_corridor.jpg"
]

var resident: ResidentData
var urgency: float = 0.0

var _station_textures: Array[Texture2D] = []
var _current_bg_idx: int = 0
var _portrait_tex: Texture2D = null

var _time: float = 0.0
var _door_open: float = 0.0 # 0.0 = fechada (vendo pelos vidros), 1.0 = totalmente aberta
var _door_tween: Tween

# Estado da caminhada do sobrevivente e viagem do vagão
var _walk_progress: float = 0.0 # 0.0 = fundo da neblina, 1.0 = parado na porta
var _boarding_offset: float = 0.0 # 0.0 = na porta, 1.0 = entrou no vagão
var _is_walking: bool = false
var _is_boarding: bool = false
var _is_driving: bool = false
var _drive_scroll: float = 0.0
var _rejected_behind_glass: bool = false
var _queue_silhouettes: int = 2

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
var _scene_root: Control
var _char_sprite: TextureRect
var _char_mat: ShaderMaterial
var _door_overlay: Control

# Overlays de texto suave (fora do shader de dithering!)
var _stamp_box: Panel
var _stamp_label: Label
var _geiger_readout_lbl: Label
var _drive_status_lbl: Label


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
			sm.set_shader_parameter("dither_strength", 0.085)
			sm.set_shader_parameter("color_levels", 14.0)
			sm.set_shader_parameter("pixel_scale", 2.0)
			sm.set_shader_parameter("grain_strength", 0.04)
			sm.set_shader_parameter("vignette_strength", 0.34)
			_vp_container.material = sm
	add_child(_vp_container)

	_viewport = SubViewport.new()
	_viewport.size = Vector2i(676, 390)
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_vp_container.add_child(_viewport)

	# Camada 1: Fundo da estação/túnel + silhuetas da fila ao fundo
	_scene_root = Control.new()
	_scene_root.size = Vector2(676, 390)
	_scene_root.draw.connect(_draw_station_background)
	_viewport.add_child(_scene_root)

	# Camada 2: Personagem principal caminhando da neblina até a porta!
	_char_sprite = TextureRect.new()
	_char_sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_char_sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_char_sprite.pivot_offset = Vector2(180, 320)
	_char_sprite.size = Vector2(360, 340)
	if ResourceLoader.exists(CUTOUT_SHADER_PATH):
		var csh := load(CUTOUT_SHADER_PATH) as Shader
		if csh != null:
			_char_mat = ShaderMaterial.new()
			_char_mat.shader = csh
			_char_sprite.material = _char_mat
	_viewport.add_child(_char_sprite)

	# Camada 3: Moldura do vagão + Porta metálica vermelha enferrujada COM VIDROS TRANSPARENTES!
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


func set_resident_arriving(r: ResidentData, gate_index: int, remaining_in_queue: int) -> void:
	resident = r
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

	_portrait_tex = null
	if r != null and r.portrait_path != "" and ResourceLoader.exists(r.portrait_path):
		_portrait_tex = load(r.portrait_path) as Texture2D
	_char_sprite.texture = _portrait_tex
	_char_sprite.visible = (_portrait_tex != null)

	# Abre a porta vermelha enferrujada e faz o sobrevivente caminhar da neblina até a porta!
	_animate_door(1.0, 0.36)
	_walk_progress = 0.0
	_is_walking = true
	var tw := create_tween()
	tw.set_trans(Tween.TRANS_SINE)
	tw.set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "_walk_progress", 1.0, 0.95)
	tw.finished.connect(func() -> void:
		_is_walking = false
	)


func play_board_and_drive_sequence() -> void:
	# 1) Personagem passa pela porta para dentro do vagão (igual Last Route!)
	_is_boarding = true
	var tw_board := create_tween()
	tw_board.set_trans(Tween.TRANS_QUAD)
	tw_board.set_ease(Tween.EASE_IN)
	tw_board.tween_property(self, "_boarding_offset", 1.0, 0.42)
	await tw_board.finished
	_char_sprite.visible = false
	_is_boarding = false

	# 2) Porta fecha e o vagão acelera pelo túnel até a próxima parada
	_animate_door(0.0, 0.28)
	AudioManager.play_door_slam()
	await get_tree().create_timer(0.28).timeout
	await _play_driving_between_stops(0.55)


func play_reject_and_drive_sequence() -> void:
	# 1) Porta vermelha BATE na cara do candidato — rosto dele fica visível ATRÁS DO VIDRO!
	_rejected_behind_glass = true
	_shake_amount = 9.0
	_animate_door(0.0, 0.20)
	AudioManager.play_door_slam()
	await get_tree().create_timer(0.75).timeout

	# 2) Vagão arranca deixando o candidato barrado para trás na janela!
	_rejected_behind_glass = false
	_char_sprite.visible = false
	await _play_driving_between_stops(0.58)


func close_doors() -> void:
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

	_update_character_transform()
	_scene_root.queue_redraw()
	_door_overlay.queue_redraw()


func _update_character_transform() -> void:
	if _char_sprite == null or not _char_sprite.visible:
		return

	var w: float = _scene_root.size.x
	var h: float = _scene_root.size.y

	# Caminhada em perspectiva: começa pequeno no fundo do túnel (scale 0.24) e cresce até a porta (1.0)
	var sc: float = lerpf(0.24, 1.02, _walk_progress)
	var bob: float = 0.0
	if _is_walking:
		bob = absf(sin(_time * 11.5)) * -9.0 * _walk_progress
	elif _is_boarding:
		sc = lerpf(1.02, 1.32, _boarding_offset)
		bob = absf(sin(_time * 13.0)) * -6.0
	else:
		bob = sin(_time * 2.4) * 2.0

	var cx: float = w * 0.50
	if _is_boarding:
		cx += _boarding_offset * 290.0 # Passa pela porta entrando para o vagão!
	elif _rejected_behind_glass:
		# Encosta o rosto bem atrás da janela de vidro esquerda da porta fechada!
		cx = w * 0.36 + sin(_time * 26.0) * 2.5
		sc = 0.92

	var base_y: float = lerpf(h * 0.58, h * 0.98, _walk_progress) + bob
	_char_sprite.scale = Vector2(sc, sc)
	_char_sprite.position = Vector2(cx - _char_sprite.pivot_offset.x, base_y - _char_sprite.pivot_offset.y)

	if _char_mat != null:
		# Fica escuro como silhueta lá no fundo da neblina e se ilumina ao chegar na porta!
		var sil: float = lerpf(0.92, 0.0, clampf((_walk_progress - 0.15) / 0.85, 0.0, 1.0))
		if _rejected_behind_glass:
			sil = 0.18 # Levemente escurecido pelo vidro sujo da porta!
		var flick: float = 0.95 + 0.05 * sin(_time * (15.0 + urgency * 18.0))
		if fmod(_time, maxf(2.2, 5.4 - urgency * 3.2)) < 0.12:
			flick = 0.65
		_char_mat.set_shader_parameter("silhouette_mix", sil)
		_char_mat.set_shader_parameter("light_flicker", flick)


func _draw_station_background() -> void:
	var c: Control = _scene_root
	var w: float = c.size.x
	var h: float = c.size.y
	var total_shake: float = _shake_amount + (2.5 if _is_driving else urgency * 2.0)
	var sh := Vector2(_rng.randf_range(-total_shake, total_shake), _rng.randf_range(-total_shake, total_shake))

	c.draw_rect(Rect2(0, 0, w, h), Color(0.03, 0.035, 0.035))

	# Cenário da estação/túnel (com rolagem horizontal veloz quando o vagão está dirigindo!)
	if not _station_textures.is_empty():
		var tex: Texture2D = _station_textures[_current_bg_idx % _station_textures.size()]
		var tint := Color(0.94, 0.92 - urgency * 0.10, 0.88 - urgency * 0.16, 1.0)
		if _is_driving:
			var ox: float = -_drive_scroll
			c.draw_texture_rect(tex, Rect2(ox + sh.x, sh.y - 8, w, h + 16), false, tint.darkened(0.15))
			c.draw_texture_rect(tex, Rect2(ox + w + sh.x, sh.y - 8, w, h + 16), false, tint.darkened(0.15))
			# Postes e fachos de luz passando rápido pelo vidro
			for i in range(4):
				var lx: float = fmod(float(i) * 210.0 - _drive_scroll * 1.4 + w * 2.0, w + 120.0) - 60.0
				c.draw_rect(Rect2(lx, 40, 14, h), Color(0.04, 0.04, 0.045, 0.85))
				c.draw_circle(Vector2(lx + 40, 120), 46.0, Color(0.98, 0.68, 0.24, 0.22))
		else:
			c.draw_texture_rect(tex, Rect2(-12 + sh.x, -10 + sh.y, w + 24, h + 20), false, tint)
	else:
		# Fallback atmosférico de túnel em perspectiva caso a textura não carregue
		c.draw_rect(Rect2(0, 0, w, h), Color(0.07, 0.08, 0.07))
		c.draw_circle(Vector2(w * 0.5, h * 0.48), 54.0, Color(0.55, 0.88, 0.45, 0.25))

	# Silhuetas sombrias dos próximos sobreviventes aguardando na fila ao fundo na neblina!
	if not _is_driving:
		for s_idx in range(_queue_silhouettes):
			var side: float = -1.0 if s_idx % 2 == 0 else 1.0
			var sx: float = w * 0.5 + side * (54.0 + float(s_idx) * 28.0) + sh.x
			var sy: float = h * 0.60 + float(s_idx) * 8.0 + sh.y
			var sc: float = 0.72 - float(s_idx) * 0.14
			var sway: float = sin(_time * 2.0 + float(s_idx) * 1.7) * 2.0
			c.draw_circle(Vector2(sx + sway, sy - 46.0 * sc), 10.0 * sc, Color(0.03, 0.03, 0.035, 0.86))
			c.draw_rect(Rect2(sx - 13.0 * sc + sway, sy - 35.0 * sc, 26.0 * sc, 48.0 * sc), Color(0.03, 0.03, 0.035, 0.86))

	# Cinzas e chuva/poeira caindo no ar lá fora
	var ash_count: int = int(16 + urgency * 32)
	for i in range(ash_count):
		var ax: float = fmod(float(i) * 73.0 + sin(_time + float(i)) * 16.0, w)
		var ay: float = fmod(float(i) * 41.0 + _time * (48.0 + urgency * 90.0), h)
		c.draw_rect(Rect2(ax, ay, 2, 4), Color(0.76, 0.74, 0.68, 0.24 + urgency * 0.30))

	# Clarão de explosão nuclear distante
	if _blast_flash > 0.02:
		c.draw_rect(Rect2(0, 0, w, h), Color(1.0, 0.88, 0.64, _blast_flash * 0.74))


func _draw_wagon_door_and_frame() -> void:
	var c: Control = _door_overlay
	var w: float = c.size.x
	var h: float = c.size.y

	# Área útil do vão da porta do vagão
	var inner_l: float = 48.0
	var inner_r: float = w - 48.0
	var inner_t: float = 22.0
	var inner_b: float = h - 14.0
	var inner_w: float = inner_r - inner_l
	var inner_h: float = inner_b - inner_t

	# === PORTA METÁLICA VERMELHA ENFERRUJADA COM 2 JANELAS DE VIDRO TRANSPARENTE ===
	# Desliza horizontalmente para a esquerda conforme _door_open vai de 0.0 -> 1.0!
	var door_x: float = inner_l - _door_open * (inner_w - 18.0)
	if door_x + inner_w > inner_l + 4.0:
		var dw: float = inner_w
		var dh: float = inner_h
		var red_rust := Color(0.42, 0.11, 0.10)
		var creme_rust := Color(0.68, 0.64, 0.56)
		var grime := Color(0.18, 0.11, 0.09)

		# Recorte real de 2 janelas de vidro transparentes na metade superior da porta!
		var win_top: float = inner_t + 26.0
		var win_h: float = dh * 0.38
		var win_bot: float = win_top + win_h
		var pillar_w: float = 28.0
		var side_pad: float = 26.0
		var win_w: float = (dw - side_pad * 2.0 - pillar_w) * 0.5
		var win1_x: float = door_x + side_pad
		var win2_x: float = win1_x + win_w + pillar_w

		# Parte superior acima das janelas (creme descascado)
		c.draw_rect(Rect2(door_x, inner_t, dw, win_top - inner_t), creme_rust)
		# Molduras laterais e pilar central entre as duas janelas
		c.draw_rect(Rect2(door_x, win_top, side_pad, win_h), creme_rust)
		c.draw_rect(Rect2(win1_x + win_w, win_top, pillar_w, win_h), creme_rust)
		c.draw_rect(Rect2(win2_x + win_w, win_top, side_pad, win_h), creme_rust)

		# Metade inferior sólida da porta (faixa branca + aço vermelho enferrujado igual Last Route!)
		c.draw_rect(Rect2(door_x, win_bot, dw, 28.0), creme_rust)
		c.draw_rect(Rect2(door_x, win_bot + 28.0, dw, inner_b - (win_bot + 28.0)), red_rust)
		# Faixa branca horizontal desgastada no meio
		c.draw_rect(Rect2(door_x, win_bot + 48.0, dw, 18.0), creme_rust.darkened(0.08))
		# Manchas de ferrugem e desgaste industrial
		for r_idx in range(8):
			var rx: float = door_x + 28.0 + float(r_idx) * 68.0
			var ry: float = win_bot + 30.0 + float((r_idx * 37) % 120)
			c.draw_rect(Rect2(rx, ry, 24.0, 14.0), grime)
		c.draw_rect(Rect2(door_x, inner_b - 22.0, dw, 22.0), grime)

		# Vidros translúcidos + reflexo diagonal + borracha preta ao redor das 2 janelas!
		for wx in [win1_x, win2_x]:
			var wr := Rect2(wx, win_top, win_w, win_h)
			c.draw_rect(wr, Color(0.10, 0.14, 0.13, 0.18))
			c.draw_line(Vector2(wx + 12, win_top + win_h - 14), Vector2(wx + 56, win_top + 14), Color(0.85, 0.90, 0.86, 0.10), 6.0)
			c.draw_rect(wr, Color(0.06, 0.06, 0.06), false, 5.0)

		# Divisória vertical central e borda da porta
		c.draw_line(Vector2(door_x + dw * 0.5, inner_t), Vector2(door_x + dw * 0.5, inner_b), Color(0.08, 0.06, 0.06), 3.0)
		c.draw_rect(Rect2(door_x, inner_t, dw, dh), Color(0.08, 0.07, 0.07), false, 3.0)

	# === MOLDURA INTERNA DO VAGÃO DO TREM DA ARCA (sempre na frente!) ===
	var frame_dark := Color(0.09, 0.085, 0.08)
	var steel_trim := Color(0.20, 0.18, 0.16)
	c.draw_rect(Rect2(0, 0, inner_l, h), frame_dark)
	c.draw_rect(Rect2(inner_r, 0, w - inner_r, h), frame_dark)
	c.draw_rect(Rect2(0, 0, w, inner_t), frame_dark)
	c.draw_rect(Rect2(0, inner_b, w, h - inner_b), frame_dark)

	# Corrimão metálico vertical no canto esquerdo interno (detalhe icônico do vídeo!)
	c.draw_rect(Rect2(14, 70, 12, 165), Color(0.24, 0.23, 0.22))
	c.draw_rect(Rect2(14, 70, 4, 165), Color(0.40, 0.38, 0.35))
	c.draw_rect(Rect2(8, 76, 16, 10), steel_trim)
	c.draw_rect(Rect2(8, 220, 16, 10), steel_trim)

	# Batentes metálicos e faixa de segurança
	c.draw_rect(Rect2(inner_l - 4, inner_t, 4, inner_h), steel_trim)
	c.draw_rect(Rect2(inner_r, inner_t, 4, inner_h), steel_trim)
	for s in range(24):
		var col: Color = Color(0.76, 0.54, 0.12) if s % 2 == 0 else Color(0.09, 0.09, 0.09)
		c.draw_rect(Rect2(inner_l + s * 24, inner_t - 6, 24, 6), col)

	# Pulso vermelho de emergência nas bordas quando a onda de choque está perto
	if urgency > 0.40:
		var red_pulse: float = (urgency - 0.40) * (0.35 + 0.65 * (0.5 + 0.5 * sin(_time * (6.0 + urgency * 10.0))))
		c.draw_rect(Rect2(0, 0, w, h), Color(0.95, 0.14, 0.10, red_pulse * 0.28))

	# Medidor Geiger analógico sobre a janela quando ativo!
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

	# Luz de sirene no canto superior direito da porta
	var siren_on: float = 0.25 + 0.75 * (0.5 + 0.5 * sin(_time * (4.0 + urgency * 12.0)))
	var siren_col: Color = Color(0.98, 0.20, 0.16, siren_on) if urgency > 0.45 else Color(0.96, 0.62, 0.16, siren_on)
	c.draw_circle(Vector2(w - 24, 34), 8.0, siren_col)
	c.draw_rect(Rect2(0, 0, w, h), Color(0.05, 0.05, 0.05), false, 4.0)
