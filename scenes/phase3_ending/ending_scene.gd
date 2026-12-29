extends Control

## Fase 3 — A Abertura da Arca Compacta (animação cinematográfica inspirada no final de "2012"):
## 1) Comporta blindada despressuriza com luzes âmbar e tremor
## 2) Rampa hidráulica desce revelando o Novo Mundo + jatos de vapor + luz solar
## 3) Os sobreviventes escolhidos saem pela rampa olhando o horizonte
## 4) Relatório final do destino da sociedade e de cada personagem

const WORLD_TEX_PATH: String = "res://assets/textures/ark_world_opening.jpg"

var _ending: Dictionary = {}
var _world_tex: Texture2D = null
var _time: float = 0.0
var _phase: int = 0 # 0=despressurizando, 1=rampa abrindo, 2=sobreviventes saindo, 3=epílogo
var _ramp_open: float = 0.0 # 0.0=fechada, 1.0=aberta
var _cam_zoom: float = 1.18
var _steam_alpha: float = 0.0
var _shake: float = 0.0

var _survivor_nodes: Array[ResidentActor] = []
var _subtitle_label: Label
var _skip_btn: Button
var _report_panel: Panel
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	if GameState.approved_residents.is_empty():
		var defaults := CandidatesFactory.create_mvp_candidates()
		for i in range(5):
			GameState.approve_resident(defaults[i])

	_ending = GameState.evaluate_ending()
	if ResourceLoader.exists(WORLD_TEX_PATH):
		_world_tex = load(WORLD_TEX_PATH) as Texture2D

	_build_cinematic_ui()
	_spawn_exiting_survivors()
	_run_opening_sequence()


func _build_cinematic_ui() -> void:
	_subtitle_label = Label.new()
	_subtitle_label.position = Vector2(120, 628)
	_subtitle_label.size = Vector2(1040, 46)
	_subtitle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_subtitle_label.add_theme_font_size_override("font_size", 22)
	_subtitle_label.add_theme_color_override("font_color", Color(0.96, 0.90, 0.72))
	_subtitle_label.text = "DESPRESSURIZANDO COMPORTA PRINCIPAL — ARCA COMPACTA #04..."
	add_child(_subtitle_label)

	_skip_btn = _make_button("PULAR ANIMAÇÃO >>", Vector2(1078, 18), Vector2(184, 38), Color(0.14, 0.16, 0.18), 14)
	_skip_btn.pressed.connect(_skip_to_report)
	add_child(_skip_btn)

	_build_report_panel()


func _spawn_exiting_survivors() -> void:
	var is_dead_ark: bool = String(_ending.get("id", "")) in ["radioactive_tomb", "collapse"]
	if is_dead_ark:
		return

	var count: int = GameState.approved_residents.size()
	for i in range(count):
		var r: ResidentData = GameState.approved_residents[i]
		if not r.alive:
			continue
		var actor := ResidentActor.new()
		actor.script_controlled = true
		actor.visible = false
		actor.scale = Vector2(0.75, 0.75)
		add_child(actor)
		var start_x: float = 540.0 + float(i) * 46.0
		actor.setup(r, "opening", Vector2(start_x, 690.0), Vector2(400.0, 880.0))
		actor.set_cinematic_walk(true, 1.0 if i % 2 == 0 else -1.0)
		_survivor_nodes.append(actor)

	# Mantém painel de relatório e legendas acima dos sobreviventes
	move_child(_subtitle_label, get_child_count() - 1)
	move_child(_skip_btn, get_child_count() - 1)
	move_child(_report_panel, get_child_count() - 1)


func _run_opening_sequence() -> void:
	# Etapa 0: Despressurização
	_phase = 0
	_shake = 5.0
	AudioManager.play_alert()
	await get_tree().create_timer(1.5).timeout
	if _phase == 3:
		return

	# Etapa 1: Rampa blindada da Arca compacta desce lentamente (estilo 2012!)
	_phase = 1
	_subtitle_label.text = "ABRINDO RAMPA HIDRÁULICA PARA A SUPERFÍCIE..."
	_shake = 7.0
	AudioManager.play_stamp_approve()

	var tw := create_tween()
	tw.set_parallel(true)
	tw.set_trans(Tween.TRANS_SINE)
	tw.set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(self, "_ramp_open", 1.0, 2.8)
	tw.tween_property(self, "_cam_zoom", 1.0, 3.6)
	tw.tween_property(self, "_steam_alpha", 1.0, 0.7)
	await get_tree().create_timer(1.4).timeout
	if _phase == 3:
		return
	var tw_steam := create_tween()
	tw_steam.tween_property(self, "_steam_alpha", 0.0, 1.8)
	await get_tree().create_timer(1.5).timeout
	if _phase == 3:
		return

	# Etapa 2: Os sobreviventes escolhidos caminham na rampa (ou recuam diante dos zumbis radioativos!)
	_phase = 2
	var mode: String = String(_ending.get("cinematic_mode", "hope_dawn"))
	var alive_count: int = _survivor_nodes.size()
	if _survivor_nodes.is_empty():
		_subtitle_label.text = "A RAMPA TOCA O SOLO... MAS NINGUÉM RESPONDE DO INTERIOR DA ARCA."
	elif mode == "zombies":
		AudioManager.play_alert()
		_subtitle_label.text = "⚠ ALERTA BIOLÓGICO! MUTANTES RADIOATIVOS AVANÇAM PELA NEBLINA LÁ FORA!"
		for i in range(alive_count):
			var actor: ResidentActor = _survivor_nodes[i]
			actor.visible = true
			actor.position = Vector2(380.0 + float(i) * 76.0, 560.0)
			actor.force_reaction(ResidentActor.AnimState.PANIC, "!", 5.0)
	elif mode == "secret_cure":
		_subtitle_label.text = "★ FINAL SECRETO: A CRIANÇA CURADA CORRE LIVRE SOB O NOVO AMANHECER!"
		var spread: float = 600.0 / maxf(float(alive_count), 1.0)
		for i in range(alive_count):
			var actor: ResidentActor = _survivor_nodes[i]
			actor.visible = true
			actor.show_name_tag = true
			var target_pos := Vector2(340.0 + spread * (float(i) + 0.5), 548.0 + float(i % 2) * 20.0)
			var walk_tw := create_tween()
			walk_tw.set_trans(Tween.TRANS_QUAD)
			walk_tw.set_ease(Tween.EASE_OUT)
			walk_tw.tween_property(actor, "position", target_pos, 1.9 + float(i) * 0.08)
			walk_tw.finished.connect(func() -> void:
				actor.force_reaction(ResidentActor.AnimState.ENTERTAIN, "♥", 6.0)
			)
	else:
		if mode == "destroyed":
			_subtitle_label.text = "AS PORTAS SE ABREM DIANTE DE UM MUNDO EM RUÍNAS E CINZAS."
		else:
			_subtitle_label.text = "ENTRE AS RUÍNAS, UM NOVO AMANHECER ROMPE AS NUVENS — HÁ ESPERANÇA."
		var per_row: int = ceili(float(alive_count) / 2.0) if alive_count > 6 else alive_count
		var spread: float = 640.0 / maxf(float(per_row), 1.0)
		for i in range(alive_count):
			var actor: ResidentActor = _survivor_nodes[i]
			actor.visible = true
			actor.show_name_tag = (alive_count <= 8)
			var row: int = 0 if i < per_row else 1
			var col_i: int = i if row == 0 else (i - per_row)
			var target_pos := Vector2(320.0 + spread * (float(col_i) + 0.5), 544.0 + float(row) * 34.0)
			var walk_tw := create_tween()
			walk_tw.set_trans(Tween.TRANS_QUAD)
			walk_tw.set_ease(Tween.EASE_OUT)
			walk_tw.tween_property(actor, "position", target_pos, 2.0 + float(i) * 0.08)
			walk_tw.finished.connect(func() -> void:
				actor.set_cinematic_walk(false, 1.0)
			)

	await get_tree().create_timer(2.8).timeout
	if _phase == 3:
		return
	_show_report()


func _skip_to_report() -> void:
	_ramp_open = 1.0
	_cam_zoom = 1.0
	_steam_alpha = 0.0
	_shake = 0.0
	for i in range(_survivor_nodes.size()):
		var actor: ResidentActor = _survivor_nodes[i]
		actor.visible = true
		actor.show_name_tag = true
		actor.position = Vector2(420.0 + float(i) * 86.0, 560.0)
		actor.set_cinematic_walk(false, 1.0)
	_show_report()


func _show_report() -> void:
	_phase = 3
	_subtitle_label.visible = false
	_skip_btn.visible = false
	_report_panel.visible = true
	_report_panel.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(_report_panel, "modulate:a", 1.0, 0.55)


func _process(delta: float) -> void:
	_time += delta
	if _shake > 0.1:
		_shake = lerpf(_shake, 0.0, delta * 2.2)
	queue_redraw()


func _draw() -> void:
	var w: float = 1280.0
	var h: float = 720.0
	var shake_off := Vector2(_rng.randf_range(-_shake, _shake), _rng.randf_range(-_shake, _shake))
	var sky_tint: Color = _ending.get("sky_tint", Color(0.88, 0.84, 0.78))

	# 1) Paisagem do Novo Mundo ao fundo + variações cinemáticas por final!
	var mode: String = String(_ending.get("cinematic_mode", "hope_dawn"))
	if _world_tex != null:
		var zw: float = w * _cam_zoom
		var zh: float = h * _cam_zoom
		var dest := Rect2((w - zw) * 0.5 + shake_off.x, (h - zh) * 0.5 + shake_off.y, zw, zh)
		draw_texture_rect(_world_tex, dest, false, sky_tint)
	else:
		draw_rect(Rect2(0, 0, w, h), sky_tint.darkened(0.45))

	# Elementos cinemáticos exclusivos de cada mundo final!
	if mode == "hope_dawn" or mode == "secret_cure":
		# Raios de sol dourados rompendo as nuvens + pássaros voando ao longe!
		for r_i in range(4):
			var rx: float = 260.0 + float(r_i) * 230.0
			draw_colored_polygon(
				PackedVector2Array([Vector2(rx, 0), Vector2(rx + 90, 0), Vector2(rx + 220, 520), Vector2(rx - 40, 520)]),
				Color(1.0, 0.90, 0.62, 0.09 if mode == "hope_dawn" else 0.14)
			)
		for b_i in range(6):
			var bx: float = fmod(float(b_i) * 190.0 + _time * (42.0 + float(b_i % 3) * 10.0), w + 80.0) - 40.0
			var by: float = 110.0 + float(b_i) * 24.0 + sin(_time * 4.0 + float(b_i)) * 8.0
			var wing: float = sin(_time * 11.0 + float(b_i)) * 6.0
			draw_line(Vector2(bx - 8, by + wing), Vector2(bx, by), Color(0.16, 0.14, 0.12), 2.0)
			draw_line(Vector2(bx, by), Vector2(bx + 8, by + wing), Color(0.16, 0.14, 0.12), 2.0)
	elif mode == "destroyed":
		# Mundo em ruínas: fumaça negra densa e brasas incandescentes
		draw_rect(Rect2(0, 0, w, 520), Color(0.32, 0.10, 0.06, 0.25))
		for s_i in range(5):
			var sx: float = 160.0 + float(s_i) * 240.0
			for p_i in range(4):
				var sy: float = 440.0 - fmod(_time * 28.0 + float(p_i) * 90.0, 360.0)
				draw_circle(Vector2(sx + sin(_time + float(p_i)) * 18.0, sy), 34.0 + float(p_i) * 10.0, Color(0.08, 0.07, 0.07, 0.45))
	elif mode == "zombies":
		# Neblina verde radioativa + horda de ZUMBIS/MUTANTES RADIOATIVOS cambaleando na névoa!
		draw_rect(Rect2(0, 0, w, 540), Color(0.16, 0.36, 0.12, 0.32))
		for z_i in range(7):
			var zx: float = 180.0 + float(z_i) * 155.0 + sin(_time * 2.2 + float(z_i) * 1.4) * 16.0
			var zy: float = 470.0 + float(z_i % 3) * 14.0 - minf(_time * 4.0, 34.0)
			var lean: float = sin(_time * 5.0 + float(z_i)) * 8.0
			# Corpo cambaleante + braços estendidos + olhos verdes brilhando!
			draw_rect(Rect2(zx - 12 + lean * 0.4, zy - 68, 24, 48), Color(0.08, 0.11, 0.08, 0.90))
			draw_rect(Rect2(zx - 10, zy - 22, 8, 22), Color(0.06, 0.08, 0.06, 0.90))
			draw_rect(Rect2(zx + 2, zy - 22, 8, 22), Color(0.06, 0.08, 0.06, 0.90))
			draw_line(Vector2(zx - 12 + lean * 0.4, zy - 56), Vector2(zx - 32 + lean, zy - 44), Color(0.08, 0.12, 0.08, 0.9), 6.0)
			draw_line(Vector2(zx + 12 + lean * 0.4, zy - 56), Vector2(zx + 32 + lean, zy - 46), Color(0.08, 0.12, 0.08, 0.9), 6.0)
			draw_circle(Vector2(zx + lean * 0.6, zy - 78), 11.0, Color(0.10, 0.14, 0.10, 0.92))
			draw_circle(Vector2(zx - 4 + lean * 0.6, zy - 80), 2.5, Color(0.55, 1.0, 0.30))
			draw_circle(Vector2(zx + 4 + lean * 0.6, zy - 80), 2.5, Color(0.55, 1.0, 0.30))

	# Partículas atmosféricas (poeira dourada, brasas ou esporos radioativos)
	var dust_col: Color = Color(0.98, 0.88, 0.55, 0.48)
	if mode == "zombies":
		dust_col = Color(0.52, 0.98, 0.32, 0.55)
	elif mode == "destroyed":
		dust_col = Color(0.98, 0.44, 0.18, 0.55)
	for p in range(30):
		var px: float = fmod(float(p) * 97.0 + _time * (18.0 + float(p % 5) * 6.0), w)
		var py: float = fmod(float(p) * 53.0 + _time * (8.0 + float(p % 3) * 5.0), h * 0.78)
		draw_rect(Rect2(px, py, 3, 3), dust_col)

	# 2) Deck / Rampa hidráulica metálica da Arca compacta em primeiro plano (base da tela)
	var deck_top: float = lerpf(720.0, 520.0, _ramp_open)
	draw_colored_polygon(
		PackedVector2Array([
			Vector2(220, deck_top) + shake_off,
			Vector2(1060, deck_top) + shake_off,
			Vector2(1280, 720) + shake_off,
			Vector2(0, 720) + shake_off
		]),
		Color(0.14, 0.15, 0.16, 0.94)
	)
	# Faixas laterais de segurança na rampa
	draw_line(Vector2(236, deck_top) + shake_off, Vector2(64, 720) + shake_off, Color(0.84, 0.62, 0.18), 5.0)
	draw_line(Vector2(1044, deck_top) + shake_off, Vector2(1216, 720) + shake_off, Color(0.84, 0.62, 0.18), 5.0)

	# 3) Grande comporta blindada que desce (estilo rampa frontal de 2012!)
	if _ramp_open < 0.99:
		var door_top_y: float = lerpf(0.0, 690.0, _ramp_open)
		var door_rect := Rect2(shake_off.x, door_top_y + shake_off.y, w, h - door_top_y + 40.0)
		draw_rect(door_rect, Color(0.10, 0.105, 0.11))
		# Vigas hidráulicas e textura industrial
		draw_rect(Rect2(shake_off.x, door_top_y + shake_off.y, w, 26), Color(0.20, 0.21, 0.22))
		for s in range(36):
			var col: Color = Color(0.82, 0.58, 0.14) if s % 2 == 0 else Color(0.09, 0.09, 0.09)
			draw_rect(Rect2(s * 36 + shake_off.x, door_top_y + 26 + shake_off.y, 36, 10), col)
		# Pistões laterais
		draw_rect(Rect2(60 + shake_off.x, door_top_y + 40, 28, h), Color(0.24, 0.24, 0.25))
		draw_rect(Rect2(w - 88 + shake_off.x, door_top_y + 40, 28, h), Color(0.24, 0.24, 0.25))

		# Luz de alerta âmbar piscando na comporta fechada
		var blink: float = 0.35 + 0.65 * (0.5 + 0.5 * sin(_time * 9.0))
		draw_circle(Vector2(180 + shake_off.x, door_top_y + 90), 16.0, Color(0.98, 0.45, 0.14, blink))
		draw_circle(Vector2(w - 180 + shake_off.x, door_top_y + 90), 16.0, Color(0.98, 0.45, 0.14, blink))

	# 4) Vapor / poeira saindo pelas frestas hidráulicas durante a abertura
	if _steam_alpha > 0.02:
		for i in range(10):
			var sx: float = 80.0 + float(i) * 124.0 + sin(_time * 2.0 + float(i)) * 22.0
			var sy: float = 520.0 - _ramp_open * 160.0 + cos(_time * 1.6 + float(i)) * 18.0
			draw_circle(Vector2(sx, sy), 76.0 + float(i % 3) * 24.0, Color(0.86, 0.88, 0.86, 0.18 * _steam_alpha))

	# 5) Arco metálico superior da moldura da comporta da Arca compacta
	draw_rect(Rect2(0, 0, w, 24), Color(0.07, 0.075, 0.08))
	draw_rect(Rect2(0, 0, 28, h), Color(0.07, 0.075, 0.08))
	draw_rect(Rect2(w - 28, 0, 28, h), Color(0.07, 0.075, 0.08))


func _build_report_panel() -> void:
	var title_col: Color = _ending["color"]

	_report_panel = Panel.new()
	_report_panel.position = Vector2(90, 38)
	_report_panel.size = Vector2(1100, 444)
	_report_panel.visible = false
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.06, 0.07, 0.86)
	sb.border_color = title_col
	sb.set_border_width_all(3)
	_report_panel.add_theme_stylebox_override("panel", sb)
	add_child(_report_panel)

	var lbl_title := Label.new()
	lbl_title.position = Vector2(24, 16)
	lbl_title.size = Vector2(1052, 42)
	lbl_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_title.add_theme_font_size_override("font_size", 30)
	lbl_title.add_theme_color_override("font_color", title_col)
	lbl_title.text = String(_ending["title"])
	_report_panel.add_child(lbl_title)

	var lbl_sub := Label.new()
	lbl_sub.position = Vector2(24, 60)
	lbl_sub.size = Vector2(1052, 28)
	lbl_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_sub.add_theme_font_size_override("font_size", 18)
	lbl_sub.add_theme_color_override("font_color", Color(0.86, 0.88, 0.86))
	lbl_sub.text = String(_ending["subtitle"])
	_report_panel.add_child(lbl_sub)

	var details := RichTextLabel.new()
	details.position = Vector2(36, 98)
	details.size = Vector2(1028, 270)
	details.bbcode_enabled = true
	details.add_theme_font_size_override("normal_font_size", 16)
	details.add_theme_color_override("default_color", Color(0.92, 0.94, 0.90))

	var residents_lines: Array[String] = []
	for r: ResidentData in GameState.approved_residents:
		var note: String = ""
		if r.has_trait("future_despot"):
			if GameState.despot_influence >= 5:
				note = " [color=#ffb703](Tornou-se o Déspota da Arca)[/color]"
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
		"[color=#90e0ef]ESTADO FINAL:[/color] Energia %d  |  Suprimentos %d  |  Moral %d  |  Política %d  |  Radiação %d%%\n\n" % [
			GameState.power, GameState.supplies, GameState.morale, GameState.political_stability, GameState.internal_contamination
		] +
		"[color=#f4d35e]DESTINO DOS MORADORES DA ARCA #04:[/color]\n%s" % "\n".join(residents_lines)
	)
	_report_panel.add_child(details)

	var btn_replay := _make_button("REVER ABERTURA", Vector2(210, 380), Vector2(260, 48), Color(0.20, 0.24, 0.28), 16)
	btn_replay.pressed.connect(func() -> void:
		AudioManager.play_click()
		get_tree().reload_current_scene()
	)
	_report_panel.add_child(btn_replay)

	var btn_new := _make_button("NOVA PARTIDA (PORTÃO)", Vector2(510, 380), Vector2(360, 48), Color(0.18, 0.44, 0.28), 17)
	btn_new.pressed.connect(func() -> void:
		AudioManager.play_click()
		get_tree().change_scene_to_file("res://scenes/phase1_gate/gate_scene.tscn")
	)
	_report_panel.add_child(btn_new)


func _make_button(txt: String, pos: Vector2, sz: Vector2, bg_col: Color, font_sz: int = 16) -> Button:
	var btn := Button.new()
	btn.text = txt
	btn.position = pos
	btn.size = sz
	btn.add_theme_font_size_override("font_size", font_sz)
	var normal := StyleBoxFlat.new()
	normal.bg_color = bg_col
	normal.border_color = bg_col.lightened(0.30)
	normal.set_border_width_all(2)
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = bg_col.lightened(0.16)
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", hover)
	return btn
