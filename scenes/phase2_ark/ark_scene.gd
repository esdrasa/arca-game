extends Node2D

## Fase 2 — O Confinamento (12 Ciclos, Fullscreen Mobile 720x1560):
## - Diálogos profundos em múltiplas falas (nível Detroit: Become Human) com seus moradores reais!
## - Perda real de especialistas dificulta mini-games seguintes (dificuldade dinâmica por ciclo!).
## - Assombração Surpresa pós-Ciclo 10 estilo Roxy (FNAF): aparece de surpresa, dá um susto,
##   trava as câmeras e exige reação rápida com os HOLOFOTES (ou ajuda da Criança)!

var _cross_section: ArkCrossSection
var _camera: ArkCamera
var _actors: Array[ResidentActor] = []

var _hud_layer: CanvasLayer
var _top_stats: Label
var _status_banner: Label
var _btn_next_cycle: Button
var _event_panel: Panel
var _event_title: Label
var _event_desc: RichTextLabel
var _event_options_box: VBoxContainer
var _minigame_panel: ArkMinigamePanel

# Overlay de susto repentino da Assombração (pós-Ciclo 10, estilo Roxy/FNAF!)
var _scare_overlay: Control
var _scare_timer_bar: ProgressBar
var _scare_btn_flash: Button
var _scare_btn_child: Button
var _scare_active: bool = false
var _scare_elapsed: float = 0.0
var _scare_duration: float = 2.65
var _scare_time: float = 0.0

var _current_event: ArkEvent = null
var _dialogue_idx: int = 0
var _focused_room_id: String = ""
var _awaiting_decision: bool = false


func _ready() -> void:
	if GameState.approved_residents.is_empty():
		var defaults := CandidatesFactory.create_mvp_candidates()
		for i in range(mini(8, defaults.size())):
			GameState.approve_resident(defaults[i])

	_setup_world()
	_spawn_residents()
	_build_hud()
	_build_roxy_scare_overlay()
	_refresh_hud()
	EventBus.resources_changed.connect(_refresh_hud)

	var t := get_tree().create_timer(1.1, false)
	await t.timeout
	if not is_inside_tree():
		return
	_trigger_cycle_event()


func _process(delta: float) -> void:
	if _scare_active:
		_scare_time += delta
		_scare_elapsed += delta
		var p: float = clampf(_scare_elapsed / _scare_duration, 0.0, 1.0)
		_scare_timer_bar.value = (1.0 - p) * 100.0
		_scare_overlay.queue_redraw()
		if p >= 1.0:
			_on_roxy_scare_caught()


func _unhandled_input(event: InputEvent) -> void:
	if _scare_active:
		if event is InputEventKey and event.pressed and event.keycode == KEY_SPACE:
			_on_scare_flash_pressed()
			get_viewport().set_input_as_handled()
		return
	if _awaiting_decision:
		return
	if event is InputEventKey and event.pressed:
		match event.keycode:
			KEY_0, KEY_ESCAPE:
				_focus_overview()
			KEY_1:
				_focus_on_room("lab")
			KEY_2:
				_focus_on_room("medbay")
			KEY_3:
				_focus_on_room("command")
			KEY_4:
				_focus_on_room("reactor")
			KEY_5:
				_focus_on_room("cafeteria")
			KEY_6:
				_focus_on_room("hydroponics")

	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var world_pos: Vector2 = get_global_mouse_position()
		var clicked_room: String = _cross_section.get_room_at_point(world_pos)
		if clicked_room != "":
			if _focused_room_id == clicked_room:
				_focus_overview()
			else:
				_focus_on_room(clicked_room)


func _setup_world() -> void:
	_cross_section = ArkCrossSection.new()
	add_child(_cross_section)

	_camera = ArkCamera.new()
	add_child(_camera)


func _spawn_residents() -> void:
	var by_room: Dictionary = {"lab": [], "medbay": [], "command": [], "reactor": [], "cafeteria": [], "hydroponics": []}
	for r: ResidentData in GameState.approved_residents:
		var room_id: String = r.preferred_room
		if not by_room.has(room_id):
			room_id = "cafeteria"
		(by_room[room_id] as Array).append(r)

	for room_id: String in by_room.keys():
		var group: Array = by_room[room_id]
		if group.is_empty():
			continue
		var bounds: Vector2 = _cross_section.get_room_walk_bounds(room_id)
		var floor_y: float = _cross_section.get_room_floor_y(room_id)
		var span: float = bounds.y - bounds.x
		for i in range(group.size()):
			var r: ResidentData = group[i]
			var frac: float = (float(i) + 0.5) / float(group.size())
			var start_x: float = bounds.x + span * frac
			var actor := ResidentActor.new()
			add_child(actor)
			actor.setup(r, room_id, Vector2(start_x, floor_y), bounds)
			_actors.append(actor)


func _build_hud() -> void:
	_hud_layer = CanvasLayer.new()
	add_child(_hud_layer)

	var top_bar := SkeuoUI.make_panel(Vector2(0, 0), Vector2(720, 124), "riveted", Color(0.92, 0.90, 0.88))
	_hud_layer.add_child(top_bar)
	_hud_layer.add_child(SkeuoUI.make_hazard_strip(Vector2(0, 120), Vector2(720, 5), 0.75))

	var top_crt := SkeuoUI.make_panel(Vector2(12, 34), Vector2(634, 80), "crt_green")
	_hud_layer.add_child(top_crt)

	_top_stats = Label.new()
	_top_stats.position = Vector2(10, 8)
	_top_stats.size = Vector2(614, 64)
	_top_stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_top_stats.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_top_stats.add_theme_font_size_override("font_size", 18)
	_top_stats.add_theme_color_override("font_color", Color(0.56, 0.98, 0.64))
	top_crt.add_child(_top_stats)

	var btn_pause := SkeuoUI.make_button("⏸", Vector2(654, 34), Vector2(54, 80), "steel", Color(0.96, 0.98, 0.92), 22)
	btn_pause.pressed.connect(PauseManager.open_pause)
	_hud_layer.add_child(btn_pause)

	var bot_bar := SkeuoUI.make_panel(Vector2(0, 1320), Vector2(720, 240), "riveted", Color(0.92, 0.90, 0.88))
	_hud_layer.add_child(bot_bar)
	_hud_layer.add_child(SkeuoUI.make_hazard_strip(Vector2(0, 1320), Vector2(720, 5), 0.72))

	var banner_crt := SkeuoUI.make_panel(Vector2(14, 1332), Vector2(692, 46), "crt_amber")
	_hud_layer.add_child(banner_crt)

	_status_banner = Label.new()
	_status_banner.position = Vector2(12, 7)
	_status_banner.size = Vector2(668, 32)
	_status_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_banner.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_status_banner.add_theme_font_size_override("font_size", 17)
	_status_banner.add_theme_color_override("font_color", Color(0.98, 0.86, 0.44))
	_status_banner.text = "Toque em uma sala para dar zoom e inspecionar"
	banner_crt.add_child(_status_banner)

	var room_btns: Array = [
		["GERAL", ""],
		["LAB", "lab"],
		["ENF", "medbay"],
		["CMD", "command"],
		["REAT", "reactor"],
		["REF", "cafeteria"],
		["EST", "hydroponics"]
	]
	for idx in range(room_btns.size()):
		var item: Array = room_btns[idx]
		var bx: float = 16.0 + float(idx) * 99.0
		var btn := SkeuoUI.make_button(String(item[0]), Vector2(bx, 1388), Vector2(94, 62), "steel", Color(0.90, 0.96, 0.88), 16)
		var target_room: String = String(item[1])
		btn.pressed.connect(func() -> void:
			if _awaiting_decision or _scare_active:
				return
			if target_room == "":
				_focus_overview()
			else:
				_focus_on_room(target_room)
		)
		_hud_layer.add_child(btn)

	_btn_next_cycle = SkeuoUI.make_button("PRÓXIMO CICLO ->", Vector2(14, 1462), Vector2(692, 82), "green", Color(0.84, 1.0, 0.88), 23)
	_btn_next_cycle.pressed.connect(_on_next_cycle_pressed)
	_btn_next_cycle.disabled = true
	_hud_layer.add_child(_btn_next_cycle)

	_event_panel = SkeuoUI.make_panel(Vector2(18, 534), Vector2(684, 774), "riveted")
	_event_panel.visible = false
	_hud_layer.add_child(_event_panel)
	_event_panel.add_child(SkeuoUI.make_hazard_strip(Vector2(14, 6), Vector2(656, 7), 0.80))

	var ev_crt := SkeuoUI.make_panel(Vector2(18, 20), Vector2(648, 274), "crt_amber")
	_event_panel.add_child(ev_crt)

	_event_title = Label.new()
	_event_title.position = Vector2(18, 14)
	_event_title.size = Vector2(612, 42)
	_event_title.add_theme_font_size_override("font_size", 22)
	_event_title.add_theme_color_override("font_color", Color(0.98, 0.80, 0.32))
	ev_crt.add_child(_event_title)

	_event_desc = RichTextLabel.new()
	_event_desc.position = Vector2(18, 60)
	_event_desc.size = Vector2(612, 202)
	_event_desc.bbcode_enabled = true
	_event_desc.add_theme_font_size_override("normal_font_size", 20)
	_event_desc.add_theme_color_override("default_color", Color(0.94, 0.96, 0.90))
	ev_crt.add_child(_event_desc)

	_event_options_box = VBoxContainer.new()
	_event_options_box.position = Vector2(22, 306)
	_event_options_box.size = Vector2(640, 450)
	_event_options_box.add_theme_constant_override("separation", 14)
	_event_panel.add_child(_event_options_box)

	_minigame_panel = ArkMinigamePanel.new()
	_minigame_panel.minigame_finished.connect(_on_minigame_finished)
	_hud_layer.add_child(_minigame_panel)


func _build_roxy_scare_overlay() -> void:
	## Susto repentino pós-Ciclo 10 (estilo Roxy de FNAF): trava a visão com estática/silhueta saltando
	## e exige acionar os HOLOFOTES rápido (ou chamar a criança doente para acalmar a presença)!
	_scare_overlay = Control.new()
	_scare_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_scare_overlay.visible = false
	_scare_overlay.draw.connect(_draw_roxy_scare)
	_hud_layer.add_child(_scare_overlay)

	var alert_lbl := Label.new()
	alert_lbl.position = Vector2(24, 150)
	alert_lbl.size = Vector2(672, 86)
	alert_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	alert_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	alert_lbl.add_theme_font_size_override("font_size", 28)
	alert_lbl.add_theme_color_override("font_color", Color(0.96, 0.38, 1.0))
	alert_lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.01, 0.04, 0.98))
	alert_lbl.add_theme_constant_override("outline_size", 5)
	alert_lbl.text = "👁 ALGO SALTOU SOBRE AS CÂMERAS!\nREAÇÃO IMEDIATA!"
	_scare_overlay.add_child(alert_lbl)

	_scare_timer_bar = ProgressBar.new()
	_scare_timer_bar.position = Vector2(44, 1080)
	_scare_timer_bar.size = Vector2(632, 24)
	_scare_timer_bar.min_value = 0.0
	_scare_timer_bar.max_value = 100.0
	_scare_timer_bar.show_percentage = false
	SkeuoUI.style_progress_bar(_scare_timer_bar, Color(0.86, 0.28, 0.96), Color(0.08, 0.02, 0.10))
	_scare_overlay.add_child(_scare_timer_bar)

	_scare_btn_flash = SkeuoUI.make_button("⚡ DISPARAR HOLOFOTES DE EMERGÊNCIA! (-6 Energia)", Vector2(36, 1126), Vector2(648, 118), "amber", Color(1.0, 0.98, 0.86), 22)
	_scare_btn_flash.pressed.connect(_on_scare_flash_pressed)
	_scare_overlay.add_child(_scare_btn_flash)

	_scare_btn_child = SkeuoUI.make_button("♥ CHAMAR A CRIANÇA PARA ACALMAR A PRESENÇA", Vector2(36, 1264), Vector2(648, 102), "green", Color(0.88, 1.0, 0.94), 20)
	_scare_btn_child.pressed.connect(_on_scare_child_pressed)
	_scare_overlay.add_child(_scare_btn_child)


func _draw_roxy_scare() -> void:
	var c: Control = _scare_overlay
	var w: float = 720.0
	var h: float = 1560.0
	var lunge: float = clampf(_scare_elapsed / _scare_duration, 0.0, 1.0)
	var j_mult: float = 0.0 if SaveManager.reduce_motion else 1.0
	var jx: float = sin(_scare_time * 68.0) * (10.0 + lunge * 16.0) * j_mult
	var jy: float = cos(_scare_time * 54.0) * (8.0 + lunge * 12.0) * j_mult

	c.draw_rect(Rect2(0, 0, w, h), Color(0.02, 0.01, 0.03, 0.88))
	# Barras de glitch/estática roxa e branca
	for i in range(44):
		var sy: float = fmod(float(i) * 41.0 + _scare_time * 420.0, h)
		c.draw_rect(Rect2(0, sy, w, 4.0 + float(i % 4) * 3.0), Color(0.76, 0.34, 0.98, 0.14))

	# Rosto sombrio ENORME avançando contra a lente da câmera!
	var sc: float = lerpf(0.85, 1.52, lunge)
	var cx: float = w * 0.5 + jx
	var cy: float = 640.0 + jy
	c.draw_circle(Vector2(cx, cy), 170.0 * sc, Color(0.015, 0.01, 0.025, 0.97))
	c.draw_rect(Rect2(cx - 190.0 * sc, cy + 95.0 * sc, 380.0 * sc, 480.0 * sc), Color(0.015, 0.01, 0.025, 0.97))
	# Olhos brancos perfurantes brilhando na escuridão
	c.draw_circle(Vector2(cx - 56.0 * sc, cy - 32.0 * sc), 20.0 * sc, Color(0.95, 0.92, 1.0, 0.96))
	c.draw_circle(Vector2(cx + 56.0 * sc, cy - 32.0 * sc), 20.0 * sc, Color(0.95, 0.92, 1.0, 0.96))
	c.draw_circle(Vector2(cx - 56.0 * sc, cy - 32.0 * sc), 6.0 * sc, Color(0.04, 0.01, 0.08))
	c.draw_circle(Vector2(cx + 56.0 * sc, cy - 32.0 * sc), 6.0 * sc, Color(0.04, 0.01, 0.08))
	# Boca vertical escancarada (estilo The Last Elevator / FNAF!)
	var mouth_h: float = (95.0 + 48.0 * lunge + absf(sin(_scare_time * 32.0)) * 22.0) * sc
	c.draw_rect(Rect2(cx - 34.0 * sc, cy + 16.0 * sc, 68.0 * sc, mouth_h), Color(0.0, 0.0, 0.0, 0.99))
	c.draw_rect(Rect2(cx - 34.0 * sc, cy + 16.0 * sc, 68.0 * sc, mouth_h), Color(0.75, 0.25, 0.95, 0.45), false, 3.0)


func _trigger_roxy_scare() -> void:
	_scare_active = true
	_scare_elapsed = 0.0
	_scare_time = 0.0
	_scare_duration = 2.65
	_scare_btn_child.visible = GameState.has_active_trait("terminal_illness")
	_scare_overlay.visible = true
	_camera.shake(22.0)
	AudioManager.play_roxy_scare()
	AudioManager.vibrate(260)
	for actor: ResidentActor in _actors:
		if actor.data != null and actor.data.alive and not actor.data.has_trait("terminal_illness"):
			actor.force_reaction(ResidentActor.AnimState.PANIC, "👁", 4.0)


func _on_scare_flash_pressed() -> void:
	if not _scare_active:
		return
	_scare_active = false
	_scare_overlay.visible = false
	AudioManager.play_stamp_approve()
	AudioManager.vibrate(35)
	GameState.apply_delta(-6, 0, -4, 0, 0)
	GameState.haunting_active = false
	_status_banner.text = "⚡ Holofotes disparados! A presença recuou para os dutos (-6 Energia)."
	_refresh_hud()


func _on_scare_child_pressed() -> void:
	if not _scare_active:
		return
	_scare_active = false
	_scare_overlay.visible = false
	AudioManager.play_stamp_approve()
	GameState.haunting_pacified = true
	GameState.haunting_active = false
	GameState.apply_delta(4, 0, 18, 10, 0)
	_status_banner.text = "♥ A criança sussurrou no escuro e acalmou a sombra para sempre! (+18 Moral)"
	_refresh_hud()


func _on_roxy_scare_caught() -> void:
	_scare_active = false
	_scare_overlay.visible = false
	GameState.haunting_strikes += 1
	GameState.haunting_active = false
	AudioManager.play_distant_explosion()
	_camera.shake(24.0)
	if GameState.haunting_strikes >= 2:
		GameState.haunting_defeat = true
		_go_to_defeat()
		return
	var victim := GameState.kill_resident_in_room("command", "desapareceu no apagão da presença")
	GameState.apply_delta(-16, 0, -20, -10, 0)
	var vname: String = victim.display_name if victim != null else "um morador"
	_status_banner.text = "👁 TARDE DEMAIS! A sombra atacou as câmeras — ÓBITO: %s!" % vname
	_refresh_hud()
	if GameState.is_ark_collapsed():
		_go_to_defeat()


func _refresh_hud() -> void:
	var alive_n: int = GameState.count_alive()
	_top_stats.text = "CICLO %d/%d (VIVOS: %d)  |  ENE: %d  |  SUP: %d\nMORAL: %d  |  POLÍT.: %d  |  RAD: %d%%" % [
		GameState.current_cycle,
		GameState.TOTAL_CYCLES,
		alive_n,
		GameState.power,
		GameState.supplies,
		GameState.morale,
		GameState.political_stability,
		GameState.internal_contamination
	]


func _focus_overview() -> void:
	AudioManager.play_click()
	_focused_room_id = ""
	_cross_section.highlighted_room_id = ""
	_camera.zoom_to_overview()
	for actor: ResidentActor in _actors:
		actor.show_name_tag = false


func _focus_on_room(room_id: String, for_event: bool = false) -> void:
	AudioManager.play_click()
	_focused_room_id = room_id
	_cross_section.highlighted_room_id = room_id
	EventBus.room_selected.emit(room_id)
	var center: Vector2 = _cross_section.get_room_center(room_id)
	_camera.focus_room(center, 1.15 if for_event else 1.85, for_event)
	for actor: ResidentActor in _actors:
		actor.show_name_tag = (actor.assigned_room == room_id)


func _trigger_cycle_event() -> void:
	_current_event = EventsFactory.get_event_for_cycle(GameState.current_cycle)
	GameState.triggered_event_ids.append(_current_event.id)
	EventBus.crisis_started.emit(_current_event.room_id, _current_event)
	_awaiting_decision = true
	_btn_next_cycle.disabled = true
	_dialogue_idx = 0

	if _current_event.is_emergency:
		_cross_section.emergency_room_id = _current_event.room_id
		_camera.shake(10.0)
		AudioManager.play_alert()
	else:
		_cross_section.emergency_room_id = ""

	_relocate_residents_for_event(_current_event)
	_focus_on_room(_current_event.room_id, true)
	_show_event_stage()


func _relocate_residents_for_event(ev: ArkEvent) -> void:
	var target_room: String = ev.room_id
	var bounds: Vector2 = _cross_section.get_room_walk_bounds(target_room)
	var floor_y: float = _cross_section.get_room_floor_y(target_room)
	var moved_count: int = 0

	for actor: ResidentActor in _actors:
		if actor.data == null or not actor.data.alive:
			continue
		var should_move: bool = false
		if ev.id in ["c2_ration_war", "c5_prophet_sermon", "c8_faction_brawl", "c11_new_world_assembly"]:
			should_move = (moved_count < 5)
		elif ev.id == "secret_marrow_cure":
			should_move = actor.data.profession_tag == "medic" or actor.data.has_trait("terminal_illness") or actor.data.has_trait("bone_marrow_match")
		elif not ev.minigame_specialist_tags.is_empty():
			should_move = ev.minigame_specialist_tags.has(actor.data.profession_tag) or actor.data.has_trait("spy")
		elif moved_count < 2:
			should_move = true

		if should_move and actor.assigned_room != target_room:
			var tx: float = lerpf(bounds.x + 18.0, bounds.y - 18.0, fmod(0.20 + float(moved_count) * 0.20, 0.92))
			var shaft: float = _cross_section.get_nearest_shaft_x(actor.position.x)
			actor.migrate_to_room(target_room, Vector2(tx, floor_y), bounds, shaft)
			moved_count += 1


func _find_specialist_for(tags: Array[String]) -> ResidentData:
	for tag: String in tags:
		var r := GameState.get_first_by_profession(tag)
		if r != null:
			return r
	return null


func _show_event_stage() -> void:
	## Exibe primeiro o diálogo dramático em múltiplas falas (Detroit: Become Human), depois as decisões!
	var ev := _current_event
	_event_title.text = ev.title
	for child in _event_options_box.get_children():
		child.queue_free()

	if _dialogue_idx < ev.dialogue_lines.size():
		var dl: Dictionary = ev.dialogue_lines[_dialogue_idx]
		var spk: String = String(dl.get("speaker", "SOBREVIVENTE")).to_upper()
		var role: String = String(dl.get("role", ""))
		var col_hex: String = String(dl.get("color", "#ffd166"))
		var txt: String = String(dl.get("text", ""))
		_event_desc.text = (
			"[color=%s][b]%s[/b][/color]  [color=#9fb3a8](%s — fala %d/%d)[/color]\n\n%s" % [
				col_hex, spk, role, _dialogue_idx + 1, ev.dialogue_lines.size(), txt
			]
		)
		AudioManager.play_data_beep(0.88 + float(_dialogue_idx) * 0.08)

		var next_txt: String = "CONTINUAR DIÁLOGO >>" if (_dialogue_idx + 1 < ev.dialogue_lines.size()) else "TOMAR DECISÃO ->"
		var btn_next := SkeuoUI.make_button(next_txt, Vector2.ZERO, Vector2(640, 118), "amber", Color(1.0, 0.96, 0.86), 22)
		btn_next.pressed.connect(func() -> void:
			AudioManager.play_click()
			_dialogue_idx += 1
			_show_event_stage()
		)
		_event_options_box.add_child(btn_next)

		if _dialogue_idx + 1 < ev.dialogue_lines.size():
			var btn_skip := SkeuoUI.make_button("PULAR PARA AS OPÇÕES >>", Vector2.ZERO, Vector2(640, 74), "steel", Color(0.86, 0.92, 0.88), 18)
			btn_skip.pressed.connect(func() -> void:
				AudioManager.play_click()
				_dialogue_idx = ev.dialogue_lines.size()
				_show_event_stage()
			)
			_event_options_box.add_child(btn_skip)

		_event_panel.visible = true
		return

	# Fase de escolhas / Mini-Game!
	_event_desc.text = ev.description

	if ev.minigame_type != "":
		var spec := _find_specialist_for(ev.minigame_specialist_tags)
		var mg_label: String = "⚡ ASSUMIR PAINEL MANUAL (MINI-GAME — CICLO %d)" % GameState.current_cycle
		if spec != null:
			mg_label += "\n★ Ajuda de %s (%s)" % [spec.display_name, spec.profession]
		else:
			mg_label += "\n⚠ SEM ESPECIALISTA VIVO — DIFICULDADE MÁXIMA!"

		var mg_btn := _make_button(mg_label, Vector2.ZERO, Vector2(640, 116), Color(0.56, 0.24, 0.14), 19)
		mg_btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		mg_btn.pressed.connect(func() -> void:
			AudioManager.play_click()
			_event_panel.visible = false
			_minigame_panel.start_minigame(ev.minigame_type, spec != null, spec.display_name if spec != null else "", GameState.current_cycle)
		)
		_event_options_box.add_child(mg_btn)

	for opt_var in ev.options:
		var opt: Dictionary = opt_var
		var reqs: Array = opt.get("required_professions", [])
		var unlocked: bool = true
		if not reqs.is_empty():
			unlocked = false
			for req_tag in reqs:
				if GameState.has_profession(String(req_tag)):
					unlocked = true
					break

		var label_txt: String = String(opt["label"])
		if not unlocked:
			label_txt = "[ESPECIALISTA AUSENTE/MORTO] " + label_txt

		var col: Color = Color(0.16, 0.36, 0.30) if (unlocked and not reqs.is_empty()) else Color(0.19, 0.22, 0.25)
		var btn := _make_button(label_txt, Vector2.ZERO, Vector2(640, 102), col, 18)
		btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		btn.disabled = not unlocked
		btn.pressed.connect(_on_event_option_chosen.bind(opt))
		_event_options_box.add_child(btn)

	_event_panel.visible = true


func _on_minigame_finished(success: bool, summary: String) -> void:
	if not success:
		_camera.shake(14.0)
	var result_dict: Dictionary = _current_event.minigame_success if success else _current_event.minigame_fail
	if result_dict.is_empty():
		result_dict = {"outcome": summary}
	else:
		result_dict = result_dict.duplicate()
		result_dict["outcome"] = summary
	_apply_event_resolution(result_dict)


func _on_event_option_chosen(opt: Dictionary) -> void:
	AudioManager.play_stamp_approve()
	_apply_event_resolution(opt)


func _apply_event_resolution(opt: Dictionary) -> void:
	GameState.apply_delta(
		int(opt.get("delta_power", 0)),
		int(opt.get("delta_supplies", 0)),
		int(opt.get("delta_morale", 0)),
		int(opt.get("delta_politics", 0)),
		int(opt.get("delta_contamination", 0))
	)
	GameState.authoritarian_score += int(opt.get("auth_delta", 0))
	GameState.democratic_score += int(opt.get("demo_delta", 0))
	GameState.despot_influence = maxi(GameState.despot_influence + int(opt.get("despot_delta", 0)), 0)

	if bool(opt.get("sets_technocrat_pact", false)):
		GameState.technocrat_pact = true
		GameState.peace_charter = false
	if bool(opt.get("sets_peace_charter", false)):
		GameState.peace_charter = true
		GameState.technocrat_pact = false

	if bool(opt.get("exposes_spy", false)):
		var spy := GameState.get_first_by_trait("spy")
		if spy != null:
			spy.exposed = true
			GameState.spies_exposed += 1

	if bool(opt.get("comforts_daughter", false)):
		var fam := GameState.get_first_by_trait("terminal_illness")
		if fam != null:
			fam.daughter_comforted = true

	if bool(opt.get("cures_child", false)):
		GameState.child_cured = true
		GameState.marrow_donor_name = String(opt.get("donor_name", "um doador compatível"))
		var fam := GameState.get_first_by_trait("terminal_illness")
		if fam != null:
			fam.daughter_comforted = true

	var death_note: String = ""
	var spec_kill_tags: Array = opt.get("kills_specialist_tags", [])
	if not spec_kill_tags.is_empty():
		var typed_tags: Array[String] = []
		for t in spec_kill_tags:
			typed_tags.append(String(t))
		var victim := GameState.kill_specialist_by_tags(typed_tags, _current_event.title)
		if victim != null:
			death_note = " [ÓBITO: %s (%s)]" % [victim.display_name, victim.profession]
	elif bool(opt.get("kills_in_room", false)):
		var victim := GameState.kill_resident_in_room(_current_event.room_id, _current_event.title)
		if victim != null:
			death_note = " [ÓBITO: %s]" % victim.display_name

	GameState.apply_cycle_upkeep()

	var outcome: String = String(opt.get("outcome", "Decisão aplicada.")) + death_note
	GameState.log_entry(outcome)
	EventBus.crisis_resolved.emit(_current_event.room_id, outcome)

	for actor: ResidentActor in _actors:
		if actor.data != null and not actor.data.alive:
			actor.force_reaction(ResidentActor.AnimState.DEAD, "✝", 99.0)
		elif actor.assigned_room == _current_event.room_id:
			if int(opt.get("delta_morale", 0)) >= 8:
				actor.force_reaction(ResidentActor.AnimState.ENTERTAIN, "♥", 4.0)
			elif int(opt.get("delta_morale", 0)) <= -10:
				actor.force_reaction(ResidentActor.AnimState.PANIC, "!", 4.0)

	_cross_section.emergency_room_id = ""
	_event_panel.visible = false
	_awaiting_decision = false
	_status_banner.text = outcome.left(48) + ("..." if outcome.length() > 48 else "")
	_refresh_hud()
	_focus_overview()

	if GameState.is_ark_collapsed():
		_go_to_defeat()
		return

	if GameState.current_cycle >= GameState.TOTAL_CYCLES:
		_btn_next_cycle.text = "ABRIR A ARCA!"
	_btn_next_cycle.disabled = false

	# Pós-Ciclo 10: chance surpresa de susto repentino da Assombração (estilo Roxy/FNAF!)
	if GameState.current_cycle >= 10 and GameState.current_cycle < GameState.TOTAL_CYCLES and GameState.maybe_roll_late_haunting():
		var delay_scare: float = randf_range(0.65, 1.45)
		await get_tree().create_timer(delay_scare, false).timeout
		if not is_inside_tree():
			return
		if not _awaiting_decision and not _scare_active:
			_trigger_roxy_scare()


func _on_next_cycle_pressed() -> void:
	if _awaiting_decision or _scare_active:
		return
	AudioManager.play_click()
	if GameState.current_cycle >= GameState.TOTAL_CYCLES:
		_go_to_ending()
		return
	GameState.current_cycle += 1
	_refresh_hud()
	_trigger_cycle_event()


func _go_to_defeat() -> void:
	get_tree().change_scene_to_file("res://scenes/phase3_ending/defeat_scene.tscn")


func _go_to_ending() -> void:
	get_tree().change_scene_to_file("res://scenes/phase3_ending/ending_scene.tscn")


func _make_button(txt: String, pos: Vector2, sz: Vector2, bg_col: Color, font_sz: int = 19) -> Button:
	var variant: String = "steel"
	var txt_col := Color(0.94, 0.95, 0.90)
	if bg_col.r > 0.45 and bg_col.g < 0.32:
		variant = "amber"
		txt_col = Color(1.0, 0.94, 0.78)
	elif bg_col.g > bg_col.r * 1.4:
		variant = "green"
		txt_col = Color(0.76, 1.0, 0.82)
	return SkeuoUI.make_button(txt, pos, sz, variant, txt_col, font_sz)
