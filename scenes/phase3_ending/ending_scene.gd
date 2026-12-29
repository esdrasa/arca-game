extends Control

## Fase 3 — A Abertura (Layout HD 1280x720): apresenta o destino do Novo Mundo.


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var ending: Dictionary = GameState.evaluate_ending()
	var title_col: Color = ending["color"]

	var bg := ColorRect.new()
	bg.color = Color(0.06, 0.07, 0.08)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var frame := Panel.new()
	frame.position = Vector2(70, 42)
	frame.size = Vector2(1140, 560)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.09, 0.11, 0.12)
	sb.border_color = title_col
	sb.set_border_width_all(3)
	frame.add_theme_stylebox_override("panel", sb)
	add_child(frame)

	var lbl_title := Label.new()
	lbl_title.position = Vector2(30, 22)
	lbl_title.size = Vector2(1080, 46)
	lbl_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_title.add_theme_font_size_override("font_size", 32)
	lbl_title.add_theme_color_override("font_color", title_col)
	lbl_title.text = String(ending["title"])
	frame.add_child(lbl_title)

	var lbl_sub := Label.new()
	lbl_sub.position = Vector2(30, 74)
	lbl_sub.size = Vector2(1080, 30)
	lbl_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_sub.add_theme_font_size_override("font_size", 19)
	lbl_sub.add_theme_color_override("font_color", Color(0.84, 0.87, 0.86))
	lbl_sub.text = String(ending["subtitle"])
	frame.add_child(lbl_sub)

	var details := RichTextLabel.new()
	details.position = Vector2(44, 122)
	details.size = Vector2(1052, 412)
	details.bbcode_enabled = true
	details.add_theme_font_size_override("normal_font_size", 18)
	details.add_theme_color_override("default_color", Color(0.92, 0.94, 0.90))

	var residents_lines: Array[String] = []
	for r: ResidentData in GameState.approved_residents:
		var tag_note: String = ""
		if r.has_trait("spy"):
			tag_note = " [color=#ff595e](Espião %s)[/color]" % ("desmascarado" if r.exposed else "oculto")
		elif r.has_trait("contaminated"):
			tag_note = " [color=#a7f432](Contaminado)[/color]"
		elif r.has_trait("corrupt"):
			tag_note = " [color=#ffd166](Político influente)[/color]"
		residents_lines.append("• %s — %s%s" % [r.display_name, r.profession, tag_note])

	details.text = (
		"%s\n\n" % String(ending["summary"]) +
		"[color=#90e0ef]ESTADO FINAL DA ARCA:[/color] Energia %d | Suprimentos %d | Moral %d | Política %d | Radiação %d%%\n\n" % [
			GameState.power, GameState.supplies, GameState.morale, GameState.political_stability, GameState.internal_contamination
		] +
		"[color=#f4d35e]QUEM VOCÊ SALVOU NA FASE 1:[/color]\n%s" % "\n".join(residents_lines)
	)
	frame.add_child(details)

	var btn_retry := Button.new()
	btn_retry.text = "JOGAR NOVAMENTE (NOVA TRIAGEM)"
	btn_retry.position = Vector2(390, 626)
	btn_retry.size = Vector2(500, 62)
	btn_retry.add_theme_font_size_override("font_size", 20)
	var bsb := StyleBoxFlat.new()
	bsb.bg_color = Color(0.18, 0.46, 0.30)
	bsb.border_color = Color(0.36, 0.74, 0.50)
	bsb.set_border_width_all(2)
	btn_retry.add_theme_stylebox_override("normal", bsb)
	btn_retry.add_theme_stylebox_override("hover", bsb)
	btn_retry.pressed.connect(func() -> void:
		AudioManager.play_click()
		get_tree().change_scene_to_file("res://scenes/phase1_gate/gate_scene.tscn")
	)
	add_child(btn_retry)
