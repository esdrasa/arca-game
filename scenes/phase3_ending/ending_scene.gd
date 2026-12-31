extends Control

## Fase 3 — A Abertura da Arca & Epílogo em 4 Atos Cinemáticos (Fullscreen Mobile 720x1560):
## 1) Comporta blindada despressuriza e desce a rampa hidráulica + sobreviventes saem ao Novo Mundo
## 2) 4 ATOS ILUSTRADOS (estilo Intro) narrando o futuro criado pelas suas decisões (6 finais distintos!)
## 3) Relatório completo com o destino de cada morador da Arca #04.

const WORLD_TEX_PATH: String = "res://assets/textures/ark_world_opening.jpg"
const RAIDER_TEX_PATH: String = "res://assets/textures/chars/char_raider_invader.png"

var _ending: Dictionary = {}
var _acts: Array = []
var _act_idx: int = 0

var _world_tex: Texture2D = null
var _steel_tex: Texture2D = null
var _hazard_tex: Texture2D = null
var _raider_tex: Texture2D = null
var _led_amber_on: Texture2D = null

var _time: float = 0.0
var _phase: int = 0 # 0=despressurizando, 1=rampa abrindo, 2=sobreviventes saindo, 3=atos do epílogo, 4=relatório final
var _ramp_open: float = 0.0
var _cam_zoom: float = 1.18
var _steam_alpha: float = 0.0
var _shake: float = 0.0

var _survivor_nodes: Array[ResidentActor] = []
var _subtitle_label: Label
var _skip_btn: Button

# UI dos 4 Atos Cinemáticos (estilo Intro!)
var _acts_layer: Control
var _act_tag_lbl: Label
var _act_title_lbl: Label
var _act_body_lbl: RichTextLabel
var _act_dots_lbl: Label
var _act_btn_next: Button

var _report_panel: Panel
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	set_anchors_preset(Control.PRESET_FULL_RECT)
	if GameState.approved_residents.is_empty():
		var defaults := CandidatesFactory.create_mvp_candidates()
		for i in range(5):
			GameState.approve_resident(defaults[i])

	_ending = GameState.evaluate_ending()
	_acts = _ending.get("acts", [])
	SaveManager.record_ending(
		String(_ending.get("id", "")),
		GameState.count_alive(),
		GameState.has_active_trait("terminal_illness")
	)

	if ResourceLoader.exists(WORLD_TEX_PATH):
		_world_tex = load(WORLD_TEX_PATH) as Texture2D
	if ResourceLoader.exists(RAIDER_TEX_PATH):
		_raider_tex = load(RAIDER_TEX_PATH) as Texture2D
	_steel_tex = SkeuoUI.tex("tex_riveted_rust_steel.png")
	_hazard_tex = SkeuoUI.tex("tex_hazard_grunge.png")
	_led_amber_on = SkeuoUI.tex("led_amber_on.png")

	_build_cinematic_ui()
	_build_epilogue_acts_ui()
	_build_report_panel()
	_spawn_exiting_survivors()
	_run_opening_sequence()


func _build_cinematic_ui() -> void:
	_subtitle_label = Label.new()
	_subtitle_label.position = Vector2(28, 1384)
	_subtitle_label.size = Vector2(664, 118)
	_subtitle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_subtitle_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_subtitle_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_subtitle_label.add_theme_font_size_override("font_size", 24)
	_subtitle_label.add_theme_color_override("font_color", Color(0.98, 0.92, 0.74))
	_subtitle_label.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.02, 0.95))
	_subtitle_label.add_theme_constant_override("outline_size", 4)
	_subtitle_label.text = "DESPRESSURIZANDO COMPORTA PRINCIPAL — ARCA COMPACTA #04..."
	add_child(_subtitle_label)

	_skip_btn = _make_button("PULAR >>", Vector2(502, 42), Vector2(192, 54), Color(0.14, 0.16, 0.18), 19)
	_skip_btn.pressed.connect(_on_skip_pressed)
	add_child(_skip_btn)


func _build_epilogue_acts_ui() -> void:
	_acts_layer = Control.new()
	_acts_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_acts_layer.visible = false
	add_child(_acts_layer)

	var top_strip := SkeuoUI.make_panel(Vector2(0, 0), Vector2(720, 92), "riveted", Color(0.90, 0.88, 0.86))
	_acts_layer.add_child(top_strip)
	_acts_layer.add_child(SkeuoUI.make_hazard_strip(Vector2(0, 88), Vector2(720, 6), 0.82))

	_act_tag_lbl = Label.new()
	_act_tag_lbl.position = Vector2(18, 38)
	_act_tag_lbl.size = Vector2(510, 34)
	_act_tag_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_act_tag_lbl.add_theme_font_size_override("font_size", 17)
	_act_tag_lbl.add_theme_color_override("font_color", _ending.get("color", Color(0.98, 0.78, 0.32)))
	_act_tag_lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.02, 0.9))
	_act_tag_lbl.add_theme_constant_override("outline_size", 2)
	_acts_layer.add_child(_act_tag_lbl)

	var btn_skip_acts := SkeuoUI.make_button("RELATÓRIO >>", Vector2(534, 34), Vector2(170, 44), "steel", Color(0.92, 0.94, 0.90), 16)
	btn_skip_acts.pressed.connect(_show_report)
	_acts_layer.add_child(btn_skip_acts)

	var box := SkeuoUI.make_panel(Vector2(16, 876), Vector2(688, 666), "riveted")
	_acts_layer.add_child(box)
	box.add_child(SkeuoUI.make_hazard_strip(Vector2(14, 8), Vector2(660, 7), 0.82))

	var crt := SkeuoUI.make_panel(Vector2(20, 26), Vector2(648, 496), "crt_amber")
	box.add_child(crt)

	_act_title_lbl = Label.new()
	_act_title_lbl.position = Vector2(20, 20)
	_act_title_lbl.size = Vector2(608, 78)
	_act_title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_act_title_lbl.add_theme_font_size_override("font_size", 30)
	_act_title_lbl.add_theme_color_override("font_color", _ending.get("color", Color(0.98, 0.82, 0.34)))
	crt.add_child(_act_title_lbl)

	_act_body_lbl = RichTextLabel.new()
	_act_body_lbl.position = Vector2(20, 108)
	_act_body_lbl.size = Vector2(608, 330)
	_act_body_lbl.bbcode_enabled = true
	_act_body_lbl.add_theme_font_size_override("normal_font_size", 24)
	_act_body_lbl.add_theme_color_override("default_color", Color(0.94, 0.96, 0.90))
	crt.add_child(_act_body_lbl)

	_act_dots_lbl = Label.new()
	_act_dots_lbl.position = Vector2(20, 450)
	_act_dots_lbl.size = Vector2(608, 30)
	_act_dots_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_act_dots_lbl.add_theme_font_size_override("font_size", 17)
	_act_dots_lbl.add_theme_color_override("font_color", Color(0.84, 0.84, 0.76))
	crt.add_child(_act_dots_lbl)

	_act_btn_next = SkeuoUI.make_button("PRÓXIMO ATO ->", Vector2(24, 544), Vector2(640, 98), "amber", Color(1.0, 0.96, 0.84), 23)
	_act_btn_next.pressed.connect(_on_next_act_pressed)
	box.add_child(_act_btn_next)


func _spawn_exiting_survivors() -> void:
	var count: int = GameState.approved_residents.size()
	for i in range(count):
		var r: ResidentData = GameState.approved_residents[i]
		if not r.alive:
			continue
		var actor := ResidentActor.new()
		actor.script_controlled = true
		actor.visible = false
		actor.scale = Vector2(0.90, 0.90)
		add_child(actor)
		var start_x: float = 220.0 + float(i % 4) * 90.0
		actor.setup(r, "opening", Vector2(start_x, 1490.0), Vector2(110.0, 610.0))
		actor.set_cinematic_walk(true, 1.0 if i % 2 == 0 else -1.0)
		_survivor_nodes.append(actor)

	move_child(_subtitle_label, get_child_count() - 1)
	move_child(_skip_btn, get_child_count() - 1)
	move_child(_acts_layer, get_child_count() - 1)
	move_child(_report_panel, get_child_count() - 1)


func _run_opening_sequence() -> void:
	_phase = 0
	_shake = 0.0 if SaveManager.reduce_motion else 5.0
	AudioManager.play_alert()
	await get_tree().create_timer(1.4, false).timeout
	if not is_inside_tree() or _phase >= 3:
		return

	_phase = 1
	_subtitle_label.text = "ABRINDO RAMPA HIDRÁULICA PARA A SUPERFÍCIE..."
	_shake = 0.0 if SaveManager.reduce_motion else 7.0
	AudioManager.play_stamp_approve()
	AudioManager.vibrate(60)

	var tw := create_tween()
	tw.set_parallel(true)
	tw.set_trans(Tween.TRANS_SINE)
	tw.set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(self, "_ramp_open", 1.0, 2.6)
	tw.tween_property(self, "_cam_zoom", 1.0, 3.4)
	tw.tween_property(self, "_steam_alpha", 1.0, 0.7)
	await get_tree().create_timer(1.3, false).timeout
	if not is_inside_tree() or _phase >= 3:
		return
	var tw_steam := create_tween()
	tw_steam.tween_property(self, "_steam_alpha", 0.0, 1.6)
	await get_tree().create_timer(1.4, false).timeout
	if not is_inside_tree() or _phase >= 3:
		return

	_phase = 2
	var mode: String = String(_ending.get("cinematic_mode", "hope_dawn"))
	var alive_count: int = _survivor_nodes.size()
	if _survivor_nodes.is_empty():
		_subtitle_label.text = "A RAMPA TOCA O SOLO... MAS NINGUÉM RESPONDE DO INTERIOR DA ARCA."
	elif mode == "zombies":
		AudioManager.play_alert()
		_subtitle_label.text = "⚠ ALERTA BIOLÓGICO! MUTANTES RADIOATIVOS AVANÇAM PELA NEBLINA!"
		var per_row_z: int = ceili(float(alive_count) / 2.0) if alive_count > 4 else alive_count
		var spread_z: float = 500.0 / maxf(float(per_row_z), 1.0)
		for i in range(alive_count):
			var actor: ResidentActor = _survivor_nodes[i]
			actor.visible = true
			var row: int = 0 if i < per_row_z else 1
			var col_i: int = i if row == 0 else (i - per_row_z)
			actor.position = Vector2(110.0 + spread_z * (float(col_i) + 0.5), 1160.0 + float(row) * 86.0)
			actor.force_reaction(ResidentActor.AnimState.PANIC, "!", 5.0)
	elif mode == "secret_cure":
		_subtitle_label.text = "★ FINAL SECRETO: A CRIANÇA CURADA CORRE LIVRE SOB O NOVO AMANHECER!"
		var per_row_c: int = ceili(float(alive_count) / 2.0) if alive_count > 4 else alive_count
		var spread_c: float = 500.0 / maxf(float(per_row_c), 1.0)
		for i in range(alive_count):
			var actor: ResidentActor = _survivor_nodes[i]
			actor.visible = true
			actor.show_name_tag = true
			var row: int = 0 if i < per_row_c else 1
			var col_i: int = i if row == 0 else (i - per_row_c)
			var target_pos := Vector2(110.0 + spread_c * (float(col_i) + 0.5), 1140.0 + float(row) * 86.0)
			var walk_tw := create_tween()
			walk_tw.set_trans(Tween.TRANS_QUAD)
			walk_tw.set_ease(Tween.EASE_OUT)
			walk_tw.tween_property(actor, "position", target_pos, 1.8 + float(i) * 0.08)
			walk_tw.finished.connect(func() -> void:
				actor.force_reaction(ResidentActor.AnimState.ENTERTAIN, "♥", 6.0)
			)
	else:
		if mode == "destroyed":
			_subtitle_label.text = "AS PORTAS SE ABREM DIANTE DE UM MUNDO TRANSFORMADO PELAS SUAS ESCOLHAS."
		else:
			_subtitle_label.text = "ENTRE AS RUÍNAS, UM NOVO AMANHECER ROMPE AS NUVENS."
		var per_row: int = ceili(float(alive_count) / 2.0) if alive_count > 4 else alive_count
		var spread: float = 500.0 / maxf(float(per_row), 1.0)
		for i in range(alive_count):
			var actor: ResidentActor = _survivor_nodes[i]
			actor.visible = true
			actor.show_name_tag = (alive_count <= 8)
			var row: int = 0 if i < per_row else 1
			var col_i: int = i if row == 0 else (i - per_row)
			var target_pos := Vector2(110.0 + spread * (float(col_i) + 0.5), 1140.0 + float(row) * 86.0)
			var walk_tw := create_tween()
			walk_tw.set_trans(Tween.TRANS_QUAD)
			walk_tw.set_ease(Tween.EASE_OUT)
			walk_tw.tween_property(actor, "position", target_pos, 1.8 + float(i) * 0.08)
			walk_tw.finished.connect(func() -> void:
				actor.set_cinematic_walk(false, 1.0)
			)

	await get_tree().create_timer(2.6, false).timeout
	if not is_inside_tree() or _phase >= 3:
		return
	_start_epilogue_acts()


func _on_skip_pressed() -> void:
	_ramp_open = 1.0
	_cam_zoom = 1.0
	_steam_alpha = 0.0
	_shake = 0.0
	if not _acts.is_empty():
		_start_epilogue_acts()
	else:
		_show_report()


func _start_epilogue_acts() -> void:
	if _acts.is_empty():
		_show_report()
		return
	_phase = 3
	_subtitle_label.visible = false
	_skip_btn.visible = false
	for actor: ResidentActor in _survivor_nodes:
		actor.visible = false
	_acts_layer.visible = true
	_apply_epilogue_act(0)


func _apply_epilogue_act(idx: int) -> void:
	_act_idx = idx
	var act: Dictionary = _acts[idx]
	_act_tag_lbl.text = String(act.get("tag", "EPÍLOGO"))
	_act_title_lbl.text = String(act.get("title", String(_ending["title"])))
	_act_body_lbl.text = String(act.get("text", ""))
	_act_dots_lbl.text = "EPÍLOGO — ATO %d / %d  (%s)" % [idx + 1, _acts.size(), String(_ending["title"])]
	if idx == _acts.size() - 1:
		_act_btn_next.text = "VER DESTINO DOS SOBREVIVENTES ->"
		SkeuoUI.style_button(_act_btn_next, "green", Color(0.94, 1.0, 0.96), 21)
	else:
		_act_btn_next.text = "PRÓXIMO ATO ->"
		SkeuoUI.style_button(_act_btn_next, "amber", Color(1.0, 0.96, 0.84), 23)
	AudioManager.play_data_beep(0.85 + float(idx) * 0.08)


func _on_next_act_pressed() -> void:
	AudioManager.play_click()
	if _act_idx + 1 >= _acts.size():
		_show_report()
	else:
		_apply_epilogue_act(_act_idx + 1)


func _show_report() -> void:
	_phase = 4
	_subtitle_label.visible = false
	_skip_btn.visible = false
	_acts_layer.visible = false
	_report_panel.visible = true
	_report_panel.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(_report_panel, "modulate:a", 1.0, 0.50)


func _process(delta: float) -> void:
	_time += delta
	if _shake > 0.1:
		_shake = lerpf(_shake, 0.0, delta * 2.2)
	queue_redraw()


func _draw() -> void:
	var w: float = 720.0
	var h: float = 1560.0

	if _phase == 3 and _act_idx < _acts.size():
		_draw_epilogue_act_artwork(w, 876.0, String(_acts[_act_idx].get("art", "horizon_gold")))
		return

	var shake_off := Vector2(_rng.randf_range(-_shake, _shake), _rng.randf_range(-_shake, _shake))
	var sky_tint: Color = _ending.get("sky_tint", Color(0.88, 0.84, 0.78))

	var mode: String = String(_ending.get("cinematic_mode", "hope_dawn"))
	if _world_tex != null:
		var ts: Vector2 = _world_tex.get_size()
		var sc: float = maxf(w / maxf(ts.x, 1.0), h / maxf(ts.y, 1.0)) * _cam_zoom
		var zw: float = ts.x * sc
		var zh: float = ts.y * sc
		var dest := Rect2((w - zw) * 0.5 + shake_off.x, (h - zh) * 0.5 + shake_off.y, zw, zh)
		draw_texture_rect(_world_tex, dest, false, sky_tint)
	else:
		draw_rect(Rect2(0, 0, w, h), sky_tint.darkened(0.45))

	if mode == "hope_dawn" or mode == "secret_cure":
		for r_i in range(4):
			var rx: float = 80.0 + float(r_i) * 165.0
			draw_colored_polygon(
				PackedVector2Array([Vector2(rx, 0), Vector2(rx + 75, 0), Vector2(rx + 185, 1120), Vector2(rx - 35, 1120)]),
				Color(1.0, 0.90, 0.62, 0.09 if mode == "hope_dawn" else 0.14)
			)
		for b_i in range(6):
			var bx: float = fmod(float(b_i) * 130.0 + _time * (42.0 + float(b_i % 3) * 10.0), w + 80.0) - 40.0
			var by: float = 220.0 + float(b_i) * 38.0 + sin(_time * 4.0 + float(b_i)) * 10.0
			var wing: float = sin(_time * 11.0 + float(b_i)) * 6.0
			draw_line(Vector2(bx - 8, by + wing), Vector2(bx, by), Color(0.16, 0.14, 0.12), 2.2)
			draw_line(Vector2(bx, by), Vector2(bx + 8, by + wing), Color(0.16, 0.14, 0.12), 2.2)
	elif mode == "destroyed":
		draw_rect(Rect2(0, 0, w, 1120), Color(0.32, 0.10, 0.06, 0.25))
		for s_i in range(5):
			var sx: float = 90.0 + float(s_i) * 135.0
			for p_i in range(4):
				var sy: float = 1000.0 - fmod(_time * 38.0 + float(p_i) * 180.0, 820.0)
				draw_circle(Vector2(sx + sin(_time + float(p_i)) * 18.0, sy), 42.0 + float(p_i) * 10.0, Color(0.08, 0.07, 0.07, 0.45))
	elif mode == "zombies":
		draw_rect(Rect2(0, 0, w, 1140), Color(0.14, 0.34, 0.10, 0.34))
		for z_i in range(5):
			var zx: float = 110.0 + float(z_i) * 125.0 + sin(_time * 2.2 + float(z_i) * 1.4) * 14.0
			var zy: float = 1060.0 + float(z_i % 3) * 24.0 - minf(_time * 5.0, 48.0)
			var lean: float = sin(_time * 5.0 + float(z_i)) * 6.0
			if _raider_tex != null:
				var zw: float = 92.0 + float(z_i % 2) * 16.0
				var zh: float = zw * 1.52
				draw_texture_rect(_raider_tex, Rect2(zx - zw * 0.5 + lean, zy - zh, zw, zh), false, Color(0.28, 0.42, 0.24, 0.92))
				draw_circle(Vector2(zx - 4 + lean, zy - zh * 0.84), 2.8, Color(0.55, 1.0, 0.30))
				draw_circle(Vector2(zx + 4 + lean, zy - zh * 0.84), 2.8, Color(0.55, 1.0, 0.30))

	var dust_col: Color = Color(0.98, 0.88, 0.55, 0.48)
	if mode == "zombies":
		dust_col = Color(0.52, 0.98, 0.32, 0.55)
	elif mode == "destroyed":
		dust_col = Color(0.98, 0.44, 0.18, 0.55)
	for p in range(34):
		var px: float = fmod(float(p) * 97.0 + _time * (18.0 + float(p % 5) * 6.0), w)
		var py: float = fmod(float(p) * 89.0 + _time * (10.0 + float(p % 3) * 5.0), h * 0.78)
		draw_rect(Rect2(px, py, 3.5, 3.5), dust_col)

	var deck_top: float = lerpf(1560.0, 1080.0, _ramp_open)
	draw_colored_polygon(
		PackedVector2Array([
			Vector2(90, deck_top) + shake_off,
			Vector2(630, deck_top) + shake_off,
			Vector2(720, 1560) + shake_off,
			Vector2(0, 1560) + shake_off
		]),
		Color(0.14, 0.15, 0.16, 0.94)
	)
	draw_line(Vector2(102, deck_top) + shake_off, Vector2(28, 1560) + shake_off, Color(0.84, 0.62, 0.18), 5.0)
	draw_line(Vector2(618, deck_top) + shake_off, Vector2(692, 1560) + shake_off, Color(0.84, 0.62, 0.18), 5.0)

	if _ramp_open < 0.99:
		var door_top_y: float = lerpf(0.0, 1520.0, _ramp_open)
		var door_rect := Rect2(shake_off.x, door_top_y + shake_off.y, w, h - door_top_y + 40.0)
		if _steel_tex != null:
			draw_texture_rect_region(_steel_tex, door_rect, Rect2(0, 0, w, maxf(door_rect.size.y, 16.0)), Color(0.88, 0.86, 0.84))
		else:
			draw_rect(door_rect, Color(0.10, 0.105, 0.11))
		draw_rect(Rect2(shake_off.x, door_top_y + shake_off.y, w, 28), Color(0.18, 0.18, 0.19))
		if _hazard_tex != null:
			draw_texture_rect_region(_hazard_tex, Rect2(shake_off.x, door_top_y + 28 + shake_off.y, w, 16), Rect2(0, 0, w, 40), Color.WHITE)
		draw_rect(Rect2(30 + shake_off.x, door_top_y + 48, 26, h), Color(0.24, 0.24, 0.25))
		draw_rect(Rect2(w - 56 + shake_off.x, door_top_y + 48, 26, h), Color(0.24, 0.24, 0.25))

		var blink: bool = sin(_time * 9.0) > 0.0
		if _led_amber_on != null:
			draw_texture_rect(_led_amber_on, Rect2(92 + shake_off.x, door_top_y + 88, 44, 44), false, Color.WHITE if blink else Color(0.35, 0.35, 0.35))
			draw_texture_rect(_led_amber_on, Rect2(w - 136 + shake_off.x, door_top_y + 88, 44, 44), false, Color.WHITE if blink else Color(0.35, 0.35, 0.35))

	if _steam_alpha > 0.02:
		for i in range(8):
			var sx: float = 55.0 + float(i) * 86.0 + sin(_time * 2.0 + float(i)) * 22.0
			var sy: float = 1090.0 - _ramp_open * 280.0 + cos(_time * 1.6 + float(i)) * 18.0
			draw_circle(Vector2(sx, sy), 80.0 + float(i % 3) * 24.0, Color(0.86, 0.88, 0.86, 0.18 * _steam_alpha))

	draw_rect(Rect2(0, 0, w, 28), Color(0.07, 0.075, 0.08))
	draw_rect(Rect2(0, 0, 20, h), Color(0.07, 0.075, 0.08))
	draw_rect(Rect2(w - 20, 0, 20, h), Color(0.07, 0.075, 0.08))


func _draw_epilogue_act_artwork(w: float, h: float, art_key: String) -> void:
	## Ilustrações cinematográficas exclusivas para cada ato dos 6 finais (estilo Intro!)
	draw_rect(Rect2(0, 0, w, 1560.0), Color(0.04, 0.045, 0.05))
	var sky_tint: Color = _ending.get("sky_tint", Color(0.86, 0.82, 0.72))

	if _world_tex != null:
		var ts: Vector2 = _world_tex.get_size()
		var sc: float = maxf(w / maxf(ts.x, 1.0), h / maxf(ts.y, 1.0)) * (1.06 + sin(_time * 0.25) * 0.03)
		var zw: float = ts.x * sc
		var zh: float = ts.y * sc
		draw_texture_rect(_world_tex, Rect2((w - zw) * 0.5, (h - zh) * 0.5, zw, zh), false, sky_tint.darkened(0.18))

	match art_key:
		"dawn_child", "horizon_gold":
			# Sol dourado nascente + pássaros + raios quentes
			draw_circle(Vector2(360, 420), 140.0 + sin(_time * 2.0) * 8.0, Color(1.0, 0.88, 0.52, 0.34))
			draw_circle(Vector2(360, 420), 74.0, Color(1.0, 0.94, 0.72, 0.72))
			for b in range(7):
				var bx: float = fmod(float(b) * 118.0 + _time * 48.0, w + 80.0) - 40.0
				var by: float = 210.0 + float(b) * 32.0 + sin(_time * 4.5 + float(b)) * 8.0
				var wg: float = sin(_time * 11.0 + float(b)) * 6.0
				draw_line(Vector2(bx - 10, by + wg), Vector2(bx, by), Color(0.12, 0.10, 0.08), 2.5)
				draw_line(Vector2(bx, by), Vector2(bx + 10, by + wg), Color(0.12, 0.10, 0.08), 2.5)
		"lab_hope":
			# Monitor cardíaco estável + cruz de esperança esmeralda
			draw_rect(Rect2(70, 180, 580, 560), Color(0.04, 0.10, 0.09, 0.86))
			draw_rect(Rect2(70, 180, 580, 560), Color(0.38, 0.96, 0.78), false, 3.0)
			draw_rect(Rect2(338, 250, 44, 150), Color(0.40, 0.98, 0.78, 0.85))
			draw_rect(Rect2(285, 303, 150, 44), Color(0.40, 0.98, 0.78, 0.85))
			var prev := Vector2(100, 560)
			for i in range(1, 48):
				var px: float = 100.0 + float(i) * 11.0
				var beat: float = sin(_time * 5.0 + float(i) * 0.45)
				var spike: float = -75.0 if absf(fmod(float(i) + _time * 14.0, 20.0) - 10.0) < 1.2 else beat * 12.0
				var pt := Vector2(px, 560.0 + spike)
				draw_line(prev, pt, Color(0.42, 1.0, 0.78), 3.0)
				prev = pt
		"city_reborn":
			# Nova cidade verde renascendo entre as ruínas com moinhos girando!
			draw_rect(Rect2(0, 620, w, 256), Color(0.14, 0.28, 0.16, 0.92))
			for i in range(8):
				var bx: float = 48.0 + float(i) * 86.0
				var bh: float = 120.0 + float((i * 47) % 160)
				draw_rect(Rect2(bx, 640 - bh, 62, bh), Color(0.18, 0.24, 0.26, 0.94))
				for wy in range(3):
					draw_rect(Rect2(bx + 12, 640 - bh + 20 + wy * 26, 38, 12), Color(0.98, 0.86, 0.46, 0.72))
		"toxic_fog", "mutants_horde", "toxic_end":
			draw_rect(Rect2(0, 92, w, h - 92), Color(0.10, 0.28, 0.08, 0.52))
			for z_i in range(6):
				var zx: float = 80.0 + float(z_i) * 112.0 + sin(_time * 2.2 + float(z_i)) * 16.0
				var zy: float = 790.0 + float(z_i % 2) * 32.0
				if _raider_tex != null:
					draw_texture_rect(_raider_tex, Rect2(zx - 46, zy - 148, 92, 148), false, Color(0.24, 0.42, 0.20, 0.90))
			for p in range(32):
				var px: float = fmod(float(p) * 83.0 + _time * 22.0, w)
				var py: float = fmod(float(p) * 57.0 - _time * 18.0 + h, h)
				draw_circle(Vector2(px, py), 4.0, Color(0.56, 1.0, 0.30, 0.55))
		"despot_march", "techno_citadel", "surveillance_eye", "despot_throne":
			# Estética monumental tecnocrática dourado-e-ferro + olho vigilante!
			draw_rect(Rect2(0, 92, w, h - 92), Color(0.16, 0.10, 0.06, 0.52))
			# Torres monolíticas simétricas
			draw_rect(Rect2(64, 240, 120, 636), Color(0.08, 0.08, 0.09, 0.94))
			draw_rect(Rect2(536, 240, 120, 636), Color(0.08, 0.08, 0.09, 0.94))
			draw_rect(Rect2(246, 170, 228, 706), Color(0.11, 0.10, 0.10, 0.96))
			# Olho/Símbolo da Paz Tecnocrática pulsante no centro!
			var pulse: float = 0.7 + 0.3 * sin(_time * 4.0)
			draw_circle(Vector2(360, 390), 92.0, Color(0.98, 0.68, 0.18, 0.22 * pulse))
			draw_arc(Vector2(360, 390), 74.0, 0.0, TAU, 48, Color(0.98, 0.70, 0.20, 0.92), 4.0)
			draw_circle(Vector2(360, 390), 26.0, Color(0.98, 0.26, 0.16, 0.90))
			# Bandeiras vermelhas/douradas
			draw_rect(Rect2(96, 300, 56, 220), Color(0.68, 0.14, 0.12, 0.90))
			draw_rect(Rect2(568, 300, 56, 220), Color(0.68, 0.14, 0.12, 0.90))
		"fragile_question":
			# Amanhecer bonito, mas uma sombra de muro e arame crescendo no horizonte...
			draw_circle(Vector2(360, 380), 115.0, Color(1.0, 0.86, 0.56, 0.45))
			draw_rect(Rect2(0, 610, w, 266), Color(0.07, 0.07, 0.08, 0.92))
			for x in range(0, 720, 64):
				draw_line(Vector2(x, 550), Vector2(x, 620), Color(0.24, 0.24, 0.26), 4.0)
			draw_line(Vector2(0, 566), Vector2(w, 566), Color(0.32, 0.30, 0.28), 3.0)
			draw_line(Vector2(0, 590), Vector2(w, 590), Color(0.32, 0.30, 0.28), 3.0)
		_:
			# Ruínas solitárias, cinzas caindo e silêncio
			draw_rect(Rect2(0, 92, w, h - 92), Color(0.10, 0.07, 0.07, 0.55))
			for i in range(12):
				var bx: float = float(i) * 64.0
				var bh: float = 130.0 + float((i * 53) % 210)
				draw_rect(Rect2(bx, h - bh, 50, bh), Color(0.05, 0.05, 0.06, 0.94))
			for p in range(36):
				var px: float = fmod(float(p) * 71.0 + sin(_time + float(p)) * 18.0, w)
				var py: float = fmod(float(p) * 53.0 + _time * 42.0, h)
				draw_rect(Rect2(px, py, 3, 3), Color(0.78, 0.72, 0.66, 0.38))


func _build_report_panel() -> void:
	var title_col: Color = _ending["color"]

	_report_panel = SkeuoUI.make_panel(Vector2(18, 86), Vector2(684, 1388), "riveted", Color(0.96, 0.94, 0.92, 0.96))
	_report_panel.visible = false
	add_child(_report_panel)
	_report_panel.add_child(SkeuoUI.make_hazard_strip(Vector2(14, 6), Vector2(656, 7), 0.78))

	var rep_crt := SkeuoUI.make_panel(Vector2(20, 24), Vector2(644, 1110), "crt_amber")
	_report_panel.add_child(rep_crt)

	var lbl_title := Label.new()
	lbl_title.position = Vector2(18, 18)
	lbl_title.size = Vector2(608, 78)
	lbl_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_title.add_theme_font_size_override("font_size", 30)
	lbl_title.add_theme_color_override("font_color", title_col)
	lbl_title.text = String(_ending["title"])
	rep_crt.add_child(lbl_title)

	var lbl_sub := Label.new()
	lbl_sub.position = Vector2(18, 102)
	lbl_sub.size = Vector2(608, 56)
	lbl_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_sub.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_sub.add_theme_font_size_override("font_size", 20)
	lbl_sub.add_theme_color_override("font_color", Color(0.88, 0.90, 0.86))
	lbl_sub.text = String(_ending["subtitle"])
	rep_crt.add_child(lbl_sub)

	var details := RichTextLabel.new()
	details.position = Vector2(22, 170)
	details.size = Vector2(600, 920)
	details.bbcode_enabled = true
	details.add_theme_font_size_override("normal_font_size", 20)
	details.add_theme_color_override("default_color", Color(0.92, 0.94, 0.90))

	var residents_lines: Array[String] = []
	for r: ResidentData in GameState.approved_residents:
		var note: String = ""
		if not r.alive:
			note = " [color=#ff595e](FALECIDO NOS 12 CICLOS)[/color]"
		elif r.has_trait("future_despot"):
			if GameState.technocrat_pact or GameState.despot_influence >= 5:
				note = " [color=#ffb703](Comandante Supremo da Paz Tecnocrática)[/color]"
			else:
				note = " [color=#90e0ef](Ambição messiânica contida)[/color]"
		elif r.has_trait("terminal_illness"):
			if GameState.child_cured:
				note = " [color=#55ff99](CURADA pelo transplante de medula!)[/color]"
			elif r.daughter_comforted:
				note = " [color=#7ae582](Partiu em paz cercada de amor)[/color]"
			else:
				note = " [color=#ff9f9f](Marcados pela dor do racionamento)[/color]"
		elif r.has_trait("bone_marrow_match") and GameState.child_cured:
			note = " [color=#72efdd](Doador de medula compatível — herói da Arca!)[/color]"
		elif r.has_trait("spy"):
			note = " [color=#ff595e](Espião %s)[/color]" % ("desmascarado" if r.exposed else "oculto")
		elif r.has_trait("contaminated"):
			note = " [color=#a7f432](Contaminado)[/color]"
		elif r.has_trait("corrupt"):
			note = " [color=#ffd166](Político influente)[/color]"
		residents_lines.append("• %s — %s%s" % [r.display_name, r.profession, note])

	details.text = (
		"%s\n\n" % String(_ending["summary"]) +
		"[color=#90e0ef]BALANÇO DOS %d CICLOS (SEED #%06d):[/color]\nSobreviventes: %d/%d  |  Óbitos: %d  |  Finais desbloqueados: %d/%d\nEnergia %d | Suprim. %d | Moral %d | Polít. %d | Rad %d%%\n\n" % [
			GameState.TOTAL_CYCLES, GameState.run_seed,
			GameState.count_alive(), GameState.approved_residents.size(), GameState.deaths_count,
			SaveManager.get_unlocked_endings_count(), Tags.ALL_ENDINGS.size(),
			GameState.power, GameState.supplies, GameState.morale, GameState.political_stability, GameState.internal_contamination
		] +
		"[color=#f4d35e]DESTINO DOS MORADORES DA ARCA #04:[/color]\n%s" % "\n".join(residents_lines)
	)
	rep_crt.add_child(details)

	var btn_new := SkeuoUI.make_button("NOVA PARTIDA (ESTAÇÕES)", Vector2(20, 1156), Vector2(644, 96), "green", Color(0.92, 1.0, 0.94), 23)
	btn_new.pressed.connect(func() -> void:
		AudioManager.play_click()
		get_tree().change_scene_to_file("res://scenes/phase1_gate/gate_scene.tscn")
	)
	_report_panel.add_child(btn_new)

	var btn_replay := SkeuoUI.make_button("REVER ABERTURA & ATOS", Vector2(20, 1270), Vector2(314, 86), "amber", Color(1.0, 0.96, 0.86), 18)
	btn_replay.pressed.connect(func() -> void:
		AudioManager.play_click()
		get_tree().reload_current_scene()
	)
	_report_panel.add_child(btn_replay)

	var btn_menu := SkeuoUI.make_button("MENU PRINCIPAL", Vector2(350, 1270), Vector2(314, 86), "steel", Color(0.92, 0.94, 0.90), 19)
	btn_menu.pressed.connect(func() -> void:
		AudioManager.play_click()
		get_tree().change_scene_to_file("res://scenes/menu/main_menu.tscn")
	)
	_report_panel.add_child(btn_menu)


func _make_button(txt: String, pos: Vector2, sz: Vector2, bg_col: Color, font_sz: int = 19) -> Button:
	var variant: String = "green" if bg_col.g > bg_col.r * 1.4 else "steel"
	return SkeuoUI.make_button(txt, pos, sz, variant, Color(0.94, 0.95, 0.90), font_sz)
