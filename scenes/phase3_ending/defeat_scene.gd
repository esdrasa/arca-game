extends Control

## Cena de Derrota Dramática: luzes morrendo, estática/glitch de câmera de segurança,
## alerta de perda total da Arca #04 (incluindo versão sobrenatural se a Assombração venceu!).

var _defeat: Dictionary = {}
var _time: float = 0.0
var _powerdown: float = 0.0
var _rng := RandomNumberGenerator.new()

var _panel: Panel


func _ready() -> void:
	_rng.randomize()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_defeat = GameState.evaluate_defeat()
	if String(_defeat.get("kind", "")) == "haunting":
		AudioManager.play_ghost_whisper()
	else:
		AudioManager.play_distant_explosion()

	_build_ui()
	var tw := create_tween()
	tw.tween_property(self, "_powerdown", 1.0, 1.3)
	await get_tree().create_timer(1.1).timeout
	_panel.visible = true
	_panel.modulate.a = 0.0
	var tw2 := create_tween()
	tw2.tween_property(_panel, "modulate:a", 1.0, 0.55)


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	var w: float = 1280.0
	var h: float = 720.0
	var accent: Color = _defeat.get("color", Color(0.95, 0.28, 0.25))
	var is_ghost: bool = String(_defeat.get("kind", "")) == "haunting"

	draw_rect(Rect2(0, 0, w, h), Color(0.03, 0.025, 0.03))

	# Ruído estático / barras de câmera morta (estilo monitor quebrado)
	for i in range(42):
		var sy: float = _rng.randf_range(0.0, h)
		var sh: float = _rng.randf_range(1.0, 6.0)
		var alpha: float = _rng.randf_range(0.04, 0.18)
		draw_rect(Rect2(0, sy, w, sh), Color(accent.r, accent.g, accent.b, alpha))

	# Se for derrota sobrenatural, desenha uma silhueta sombria piscando no fundo!
	if is_ghost and sin(_time * 13.0) > 0.35:
		var cx: float = 640.0 + _rng.randf_range(-14.0, 14.0)
		draw_circle(Vector2(cx, 220), 68.0, Color(0.02, 0.01, 0.03, 0.9))
		draw_rect(Rect2(cx - 88, 260, 176, 380), Color(0.02, 0.01, 0.03, 0.9))
		# Olhos pálidos e boca alongada estilo The Last Elevator
		draw_circle(Vector2(cx - 22, 206), 7.0, Color(0.96, 0.96, 0.98, 0.85))
		draw_circle(Vector2(cx + 22, 206), 7.0, Color(0.96, 0.96, 0.98, 0.85))
		draw_rect(Rect2(cx - 14, 232, 28, 62), Color(0.0, 0.0, 0.0, 0.95))

	# Alerta vermelho/roxo pulsante nas bordas
	var pulse: float = 0.16 + 0.16 * (0.5 + 0.5 * sin(_time * 6.0))
	draw_rect(Rect2(0, 0, w, 18), Color(accent.r, accent.g, accent.b, pulse + 0.35))
	draw_rect(Rect2(0, h - 18, w, 18), Color(accent.r, accent.g, accent.b, pulse + 0.35))

	# Flash inicial de apagão
	if _powerdown < 0.95:
		var a: float = (1.0 - _powerdown) * 0.75
		draw_rect(Rect2(0, 0, w, h), Color(accent.r, accent.g * 0.4, accent.b * 0.4, a))


func _build_ui() -> void:
	var accent: Color = _defeat.get("color", Color(0.95, 0.28, 0.25))

	_panel = Panel.new()
	_panel.position = Vector2(120, 74)
	_panel.size = Vector2(1040, 566)
	_panel.visible = false
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.04, 0.05, 0.92)
	sb.border_color = accent
	sb.set_border_width_all(3)
	_panel.add_theme_stylebox_override("panel", sb)
	add_child(_panel)

	var tag := Label.new()
	tag.position = Vector2(24, 18)
	tag.size = Vector2(992, 28)
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tag.add_theme_font_size_override("font_size", 16)
	tag.add_theme_color_override("font_color", Color(0.95, 0.55, 0.45))
	tag.text = "✕  DERROTA — TRANSMISSÃO ENCERRADA NO CICLO %d/%d  ✕" % [GameState.current_cycle, GameState.TOTAL_CYCLES]
	_panel.add_child(tag)

	var title := Label.new()
	title.position = Vector2(24, 52)
	title.size = Vector2(992, 48)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 34)
	title.add_theme_color_override("font_color", accent)
	title.text = String(_defeat["title"])
	_panel.add_child(title)

	var sub := Label.new()
	sub.position = Vector2(24, 102)
	sub.size = Vector2(992, 28)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 17)
	sub.add_theme_color_override("font_color", Color(0.84, 0.80, 0.80))
	sub.text = String(_defeat["subtitle"])
	_panel.add_child(sub)

	var details := RichTextLabel.new()
	details.position = Vector2(40, 146)
	details.size = Vector2(960, 324)
	details.bbcode_enabled = true
	details.add_theme_font_size_override("normal_font_size", 17)
	details.add_theme_color_override("default_color", Color(0.90, 0.88, 0.86))

	var roster: Array[String] = []
	for r: ResidentData in GameState.approved_residents:
		var st: String = "[color=#ff595e]FALECIDO[/color]" if not r.alive else "[color=#b5b5b5]SEM SINAL[/color]"
		roster.append("• %s (%s) — %s" % [r.display_name, r.profession, st])

	details.text = (
		"%s\n\n" % String(_defeat["summary"]) +
		"[color=#ff9f9f]ÚLTIMA LEITURA DOS SENSORES:[/color] Energia %d | Suprimentos %d | Moral %d | Política %d | Radiação %d%%\n\n" % [
			GameState.power, GameState.supplies, GameState.morale, GameState.political_stability, GameState.internal_contamination
		] +
		"[color=#f4d35e]REGISTRO DOS MORADORES DA ARCA #04:[/color]\n%s" % "\n".join(roster)
	)
	_panel.add_child(details)

	var btn_retry := Button.new()
	btn_retry.text = "TENTAR NOVAMENTE (REINICIAR TRILHO DOS PORTÕES)"
	btn_retry.position = Vector2(260, 488)
	btn_retry.size = Vector2(520, 56)
	btn_retry.add_theme_font_size_override("font_size", 18)
	var bsb := StyleBoxFlat.new()
	bsb.bg_color = Color(0.50, 0.16, 0.16)
	bsb.border_color = Color(0.88, 0.34, 0.30)
	bsb.set_border_width_all(2)
	btn_retry.add_theme_stylebox_override("normal", bsb)
	btn_retry.add_theme_stylebox_override("hover", bsb)
	btn_retry.pressed.connect(func() -> void:
		AudioManager.play_click()
		get_tree().change_scene_to_file("res://scenes/phase1_gate/gate_scene.tscn")
	)
	_panel.add_child(btn_retry)
