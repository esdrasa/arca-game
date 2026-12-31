extends Node

## Gerenciador Global de Pausa e Botão "Voltar" do Android:
## - Intercepta NOTIFICATION_WM_GO_BACK_REQUEST para nunca fechar a partida acidentalmente!
## - Pausa automaticamente em chamadas/notificações (NOTIFICATION_APPLICATION_FOCUS_OUT / PAUSED)
##   durante a Fase 1 e Fase 2, congelando cronômetros e invasões.
## - Oferece controles rápidos de Áudio, Vibração e Reduzir Tremores/Flashes.

var _layer: CanvasLayer
var _backdrop: ColorRect
var _vol_slider: HSlider
var _vol_lbl: Label
var _btn_mute: Button
var _btn_vib: Button
var _btn_motion: Button
var _is_open: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_pause_ui()


func _build_pause_ui() -> void:
	_layer = CanvasLayer.new()
	_layer.layer = 120
	_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_layer)

	_backdrop = ColorRect.new()
	_backdrop.color = Color(0.02, 0.025, 0.025, 0.90)
	_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_backdrop.visible = false
	_layer.add_child(_backdrop)

	var frame := SkeuoUI.make_panel(Vector2(30, 310), Vector2(660, 920), "riveted")
	_backdrop.add_child(frame)
	frame.add_child(SkeuoUI.make_hazard_strip(Vector2(14, 8), Vector2(632, 8), 0.85))
	frame.add_child(SkeuoUI.make_hazard_strip(Vector2(14, 904), Vector2(632, 8), 0.85))

	var crt := SkeuoUI.make_panel(Vector2(22, 26), Vector2(616, 616), "crt_amber")
	frame.add_child(crt)

	var title := Label.new()
	title.position = Vector2(18, 18)
	title.size = Vector2(580, 46)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 30)
	title.add_theme_color_override("font_color", Color(0.98, 0.82, 0.34))
	title.text = "⏸  SISTEMA EM PAUSA"
	crt.add_child(title)

	var sub := Label.new()
	sub.position = Vector2(18, 66)
	sub.size = Vector2(580, 28)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 16)
	sub.add_theme_color_override("font_color", Color(0.76, 0.92, 0.80))
	sub.text = "Cronômetros e ameaças congelados com segurança."
	crt.add_child(sub)

	var vol_title := Label.new()
	vol_title.position = Vector2(28, 118)
	vol_title.size = Vector2(360, 32)
	vol_title.add_theme_font_size_override("font_size", 20)
	vol_title.add_theme_color_override("font_color", Color(0.94, 0.94, 0.88))
	vol_title.text = "VOLUME DOS EFEITOS:"
	crt.add_child(vol_title)

	_vol_lbl = Label.new()
	_vol_lbl.position = Vector2(440, 118)
	_vol_lbl.size = Vector2(148, 32)
	_vol_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_vol_lbl.add_theme_font_size_override("font_size", 21)
	_vol_lbl.add_theme_color_override("font_color", Color(0.56, 0.98, 0.66))
	crt.add_child(_vol_lbl)

	_vol_slider = HSlider.new()
	_vol_slider.position = Vector2(28, 160)
	_vol_slider.size = Vector2(560, 44)
	_vol_slider.min_value = 0.0
	_vol_slider.max_value = 100.0
	_vol_slider.step = 5.0
	_vol_slider.value_changed.connect(func(v: float) -> void:
		AudioManager.set_master_volume_percent(v)
		_vol_lbl.text = "%d%%" % int(v)
	)
	crt.add_child(_vol_slider)

	_btn_mute = SkeuoUI.make_button("ÁUDIO: LIGADO", Vector2(28, 224), Vector2(560, 74), "green", Color(0.92, 1.0, 0.94), 21)
	_btn_mute.pressed.connect(func() -> void:
		AudioManager.set_muted(not AudioManager.is_muted())
		_refresh_controls()
		AudioManager.play_click()
	)
	crt.add_child(_btn_mute)

	_btn_vib = SkeuoUI.make_button("VIBRAÇÃO TÁTIL: LIGADA", Vector2(28, 316), Vector2(560, 74), "green", Color(0.92, 1.0, 0.94), 20)
	_btn_vib.pressed.connect(func() -> void:
		SaveManager.set_vibration(not SaveManager.vibration_enabled)
		_refresh_controls()
		AudioManager.play_click()
		AudioManager.vibrate(65, 0.95)
	)
	crt.add_child(_btn_vib)

	_btn_motion = SkeuoUI.make_button("REDUZIR TREMORES/FLASHES: NÃO", Vector2(28, 408), Vector2(560, 74), "steel", Color(0.92, 0.96, 0.94), 19)
	_btn_motion.pressed.connect(func() -> void:
		SaveManager.set_reduce_motion(not SaveManager.reduce_motion)
		_refresh_controls()
		AudioManager.play_click()
	)
	crt.add_child(_btn_motion)

	var seed_lbl := Label.new()
	seed_lbl.name = "SeedLbl"
	seed_lbl.position = Vector2(28, 504)
	seed_lbl.size = Vector2(560, 34)
	seed_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	seed_lbl.add_theme_font_size_override("font_size", 17)
	seed_lbl.add_theme_color_override("font_color", Color(0.74, 0.88, 0.78))
	crt.add_child(seed_lbl)

	var hint_lbl := Label.new()
	hint_lbl.position = Vector2(28, 548)
	hint_lbl.size = Vector2(560, 48)
	hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint_lbl.add_theme_font_size_override("font_size", 15)
	hint_lbl.add_theme_color_override("font_color", Color(0.78, 0.78, 0.72))
	hint_lbl.text = "Dica: o botão Voltar do celular abre este menu sem fechar o jogo."
	crt.add_child(hint_lbl)

	var btn_resume := SkeuoUI.make_button("▶  CONTINUAR PARTIDA", Vector2(26, 668), Vector2(608, 96), "green", Color(0.94, 1.0, 0.96), 24)
	btn_resume.pressed.connect(close_pause)
	frame.add_child(btn_resume)

	var btn_menu := SkeuoUI.make_button("✕  VOLTAR AO MENU PRINCIPAL", Vector2(26, 784), Vector2(608, 86), "red", Color(1.0, 0.92, 0.90), 21)
	btn_menu.pressed.connect(_return_to_main_menu)
	frame.add_child(btn_menu)


func _current_scene_path() -> String:
	var cs := get_tree().current_scene
	if cs == null:
		return ""
	return cs.scene_file_path


func _is_pausable_gameplay_scene() -> bool:
	var p := _current_scene_path()
	return p.ends_with("gate_scene.tscn") or p.ends_with("ark_scene.tscn") or p.ends_with("intro_scene.tscn")


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_handle_go_back()
	elif what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		var p := _current_scene_path()
		if (p.ends_with("gate_scene.tscn") or p.ends_with("ark_scene.tscn")) and not _is_open:
			open_pause()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		if _is_open:
			close_pause()
			get_viewport().set_input_as_handled()
		elif _current_scene_path().ends_with("gate_scene.tscn"):
			open_pause()
			get_viewport().set_input_as_handled()


func _handle_go_back() -> void:
	if _is_open:
		close_pause()
		return
	var p := _current_scene_path()
	if _is_pausable_gameplay_scene():
		open_pause()
	elif p.ends_with("main_menu.tscn"):
		var cs := get_tree().current_scene
		if cs != null and cs.has_method("handle_back_pressed"):
			cs.call("handle_back_pressed")
	elif p.ends_with("ending_scene.tscn") or p.ends_with("defeat_scene.tscn"):
		AudioManager.play_click()
		get_tree().change_scene_to_file("res://scenes/menu/main_menu.tscn")


func is_pause_open() -> bool:
	return _is_open


func open_pause() -> void:
	if _is_open:
		return
	_is_open = true
	_refresh_controls()
	_backdrop.visible = true
	get_tree().paused = true
	AudioManager.play_click()


func close_pause() -> void:
	if not _is_open:
		return
	_is_open = false
	_backdrop.visible = false
	get_tree().paused = false
	AudioManager.play_click()


func _return_to_main_menu() -> void:
	_is_open = false
	_backdrop.visible = false
	get_tree().paused = false
	AudioManager.play_click()
	get_tree().change_scene_to_file("res://scenes/menu/main_menu.tscn")


func _refresh_controls() -> void:
	var vol: float = AudioManager.get_master_volume_percent()
	_vol_slider.set_value_no_signal(vol)
	_vol_lbl.text = "%d%%" % int(vol)

	var m: bool = AudioManager.is_muted()
	_btn_mute.text = "ÁUDIO: MUDO" if m else "ÁUDIO: LIGADO"
	SkeuoUI.style_button(_btn_mute, "red" if m else "green", Color(0.96, 0.98, 0.94), 21)

	var v: bool = SaveManager.vibration_enabled
	_btn_vib.text = "VIBRAÇÃO TÁTIL: LIGADA" if v else "VIBRAÇÃO TÁTIL: DESLIGADA"
	SkeuoUI.style_button(_btn_vib, "green" if v else "steel", Color(0.96, 0.98, 0.94), 20)

	var rm: bool = SaveManager.reduce_motion
	_btn_motion.text = "REDUZIR TREMORES/FLASHES: SIM" if rm else "REDUZIR TREMORES/FLASHES: NÃO"
	SkeuoUI.style_button(_btn_motion, "amber" if rm else "steel", Color(0.96, 0.98, 0.94), 19)

	var seed_lbl := _backdrop.find_child("SeedLbl", true, false) as Label
	if seed_lbl != null:
		seed_lbl.text = "SEED DA EXPEDIÇÃO: #%06d  |  CICLO %d/%d" % [GameState.run_seed, GameState.current_cycle, GameState.TOTAL_CYCLES]
