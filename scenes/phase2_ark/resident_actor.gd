class_name ResidentActor
extends Node2D

## Personagem em pixel art (Nearest) com suporte a duplas (Pai & Filha),
## aura messiânica do Líder estilo Duna e animações expressivas.

enum AnimState { IDLE, WALK, WORK, ENTERTAIN, SICK, SABOTAGE, PROTEST, PREACH }

var data: ResidentData
var assigned_room: String = "cafeteria"
var walk_bounds: Vector2 = Vector2(120.0, 560.0)
var show_name_tag: bool = false
var script_controlled: bool = false # Usado na animação da Fase 3 (caminhando para fora da Arca)

var _state: AnimState = AnimState.IDLE
var _target_x: float = 0.0
var _facing: float = 1.0
var _state_timer: float = 1.5
var _anim_time: float = 0.0
var _bubble_icon: String = ""
var _rng := RandomNumberGenerator.new()

var _name_badge: Panel
var _name_label: Label
var _bubble_label: Label


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_build_smooth_labels()


func _build_smooth_labels() -> void:
	_name_badge = Panel.new()
	_name_badge.position = Vector2(-56, 8)
	_name_badge.size = Vector2(112, 20)
	_name_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_name_badge.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_name_badge.visible = false
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.06, 0.07, 0.86)
	sb.set_corner_radius_all(3)
	_name_badge.add_theme_stylebox_override("panel", sb)
	add_child(_name_badge)

	_name_label = Label.new()
	_name_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_name_label.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_name_label.add_theme_font_size_override("font_size", 12)
	_name_label.add_theme_color_override("font_color", Color(0.92, 0.96, 0.94))
	_name_badge.add_child(_name_label)

	_bubble_label = Label.new()
	_bubble_label.position = Vector2(-18, -104)
	_bubble_label.size = Vector2(36, 22)
	_bubble_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_bubble_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bubble_label.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_bubble_label.add_theme_font_size_override("font_size", 15)
	add_child(_bubble_label)


func setup(p_data: ResidentData, p_room: String, p_pos: Vector2, p_bounds: Vector2) -> void:
	_rng.randomize()
	data = p_data
	assigned_room = p_room
	position = p_pos
	walk_bounds = p_bounds
	_target_x = p_pos.x
	if _name_label != null and data != null:
		_name_label.text = data.display_name.split(" ")[0]
	if not script_controlled:
		_pick_next_action()


func force_reaction(new_state: AnimState, icon: String, duration: float = 3.5) -> void:
	_state = new_state
	_bubble_icon = icon
	_state_timer = duration


func set_cinematic_walk(walking: bool, dir: float = 1.0) -> void:
	script_controlled = true
	_facing = dir
	_state = AnimState.WALK if walking else AnimState.IDLE
	_bubble_icon = ""


func _process(delta: float) -> void:
	_anim_time += delta
	if not script_controlled:
		_state_timer -= delta
		if _state == AnimState.WALK:
			var dir: float = signf(_target_x - position.x)
			if absf(_target_x - position.x) < 4.0:
				position.x = _target_x
				_pick_next_action()
			else:
				_facing = dir if dir != 0.0 else _facing
				position.x += dir * 64.0 * delta
		elif _state_timer <= 0.0:
			_pick_next_action()

	_update_smooth_labels()
	queue_redraw()


func _update_smooth_labels() -> void:
	if _name_badge != null:
		_name_badge.visible = show_name_tag
		if data != null and _name_label.text == "":
			_name_label.text = data.display_name.split(" ")[0]

	if _bubble_label != null:
		if _state == AnimState.ENTERTAIN:
			_bubble_label.text = "♪"
			_bubble_label.position = Vector2(2, -96 - fmod(_anim_time * 24.0, 18.0))
			_bubble_label.add_theme_color_override("font_color", Color(0.98, 0.85, 0.35))
			_bubble_label.visible = true
		elif _bubble_icon != "":
			_bubble_label.text = _bubble_icon
			_bubble_label.position = Vector2(-18, -104)
			var col: Color = Color(0.95, 0.85, 0.40)
			if _state == AnimState.PROTEST:
				col = Color(0.98, 0.35, 0.30)
			elif _state == AnimState.PREACH:
				col = Color(0.98, 0.72, 0.22)
			_bubble_label.add_theme_color_override("font_color", col)
			_bubble_label.visible = true
		else:
			_bubble_label.visible = false


func _pick_next_action() -> void:
	if data == null:
		return
	var roll: float = _rng.randf()

	if data.has_trait("future_despot") and roll < 0.45:
		_state = AnimState.PREACH
		_bubble_icon = "✦"
		_state_timer = _rng.randf_range(2.8, 4.4)
		return
	if (data.has_trait("contaminated") or data.has_trait("terminal_illness")) and roll < 0.42:
		_state = AnimState.SICK
		_bubble_icon = "♥" if data.has_trait("terminal_illness") else "!"
		_state_timer = _rng.randf_range(2.2, 3.8)
		return
	if data.has_trait("spy") and not data.exposed and roll < 0.35:
		_state = AnimState.SABOTAGE
		_bubble_icon = "..."
		_state_timer = _rng.randf_range(2.0, 3.4)
		return
	if data.profession_tag == "artist" and roll < 0.48:
		_state = AnimState.ENTERTAIN
		_bubble_icon = "♪"
		_state_timer = _rng.randf_range(3.0, 5.0)
		return
	if GameState.morale < 40 and roll < 0.45:
		_state = AnimState.PROTEST
		_bubble_icon = "!"
		_state_timer = _rng.randf_range(2.2, 3.5)
		return

	if roll < 0.45:
		_state = AnimState.WALK
		_target_x = _rng.randf_range(walk_bounds.x, walk_bounds.y)
		_bubble_icon = ""
		_state_timer = 5.5
	elif roll < 0.80:
		_state = AnimState.WORK
		_bubble_icon = "*" if data.profession_tag in ["nuclear_scientist", "computer_scientist", "engineer", "biologist", "medic"] else ""
		_state_timer = _rng.randf_range(2.5, 4.5)
	else:
		_state = AnimState.IDLE
		_bubble_icon = ""
		_state_timer = _rng.randf_range(1.6, 3.0)


func _draw() -> void:
	if data == null:
		return

	var s: float = 2.6

	# Aura sutil de liderança carismática/messiânica (estilo Duna)
	if _state == AnimState.PREACH and data.has_trait("future_despot"):
		var pulse: float = 0.12 + 0.08 * sin(_anim_time * 4.0)
		draw_circle(Vector2(0, -14 * s), 16 * s, Color(0.96, 0.68, 0.22, pulse))

	# Sombra no chão
	var shadow_w: float = 22 * s if data.is_pair else 14 * s
	draw_rect(Rect2(-7 * s, -2 * s, shadow_w, 3 * s), Color(0.0, 0.0, 0.0, 0.42))

	var bob: float = 0.0
	var leg_offset: float = 0.0
	var arm_raise: float = 0.0
	var crouch: float = 0.0
	var shiver_x: float = 0.0

	match _state:
		AnimState.WALK:
			bob = absf(sin(_anim_time * 10.0)) * -1.6
			leg_offset = sin(_anim_time * 10.0) * 2.5
		AnimState.WORK:
			arm_raise = sin(_anim_time * 8.0) * 2.0
		AnimState.ENTERTAIN:
			bob = sin(_anim_time * 5.0) * 1.2
			arm_raise = -2.0 + sin(_anim_time * 9.0) * 1.5
		AnimState.SICK:
			crouch = 1.8
			shiver_x = sin(_anim_time * 18.0) * 0.8
		AnimState.SABOTAGE:
			crouch = 3.0
		AnimState.PROTEST, AnimState.PREACH:
			bob = absf(sin(_anim_time * 5.5)) * -1.8
			arm_raise = -5.0
		_:
			bob = sin(_anim_time * 2.5) * 0.6

	var ox: float = floor(shiver_x * s)
	var oy: float = floor((bob + crouch) * s)

	# Pernas
	draw_rect(Rect2(ox + (-4 + leg_offset * 0.5) * s, -6 * s, 3 * s, 6 * s), data.suit_color.darkened(0.35))
	draw_rect(Rect2(ox + (1 - leg_offset * 0.5) * s, -6 * s, 3 * s, 6 * s), data.suit_color.darkened(0.35))

	# Tronco / Traje
	draw_rect(Rect2(ox - 5 * s, oy - 15 * s, 10 * s, 9 * s), data.suit_color)
	draw_rect(Rect2(ox - 2 * s, oy - 15 * s, 4 * s, 4 * s), data.accent_color)

	# Braços
	draw_rect(Rect2(ox - 7 * s, oy + (-14 + arm_raise) * s, 2 * s, 6 * s), data.suit_color.darkened(0.1))
	draw_rect(Rect2(ox + 5 * s, oy + (-14 - arm_raise * 0.5) * s, 2 * s, 6 * s), data.suit_color.darkened(0.1))

	# Violão animado
	if data.has_guitar and _state == AnimState.ENTERTAIN:
		draw_rect(Rect2(ox - 6 * s, oy - 12 * s, 12 * s, 4 * s), Color(0.62, 0.36, 0.16))
		draw_rect(Rect2(ox + 4 * s, oy - 13 * s, 4 * s, 2 * s), Color(0.88, 0.76, 0.32))

	# Cabeça
	var skin: Color = data.skin_color
	if _state == AnimState.SICK and data.has_trait("contaminated"):
		skin = skin.lerp(Color(0.55, 0.85, 0.45), 0.35)
	draw_rect(Rect2(ox - 4 * s, oy - 23 * s, 8 * s, 8 * s), skin)

	# Cabelo / Chapéu
	draw_rect(Rect2(ox - 4 * s, oy - 24 * s, 8 * s, 3 * s), data.hair_color)
	if data.has_hat:
		draw_rect(Rect2(ox - 5 * s, oy - 26 * s, 10 * s, 2 * s), data.suit_color)
		draw_rect(Rect2(ox - 4 * s, oy - 28 * s, 8 * s, 2 * s), data.suit_color.lightened(0.1))

	# Olhos
	var eye_shift: float = 1.0 if _facing > 0.0 else -1.0
	draw_rect(Rect2(ox + (-2 + eye_shift) * s, oy - 20 * s, 1.5 * s, 1.5 * s), Color(0.08, 0.08, 0.10))
	draw_rect(Rect2(ox + (1 + eye_shift) * s, oy - 20 * s, 1.5 * s, 1.5 * s), Color(0.08, 0.08, 0.10))

	if data.has_glasses:
		draw_rect(Rect2(ox + (-3 + eye_shift) * s, oy - 21 * s, 7 * s, 3 * s), Color(0.75, 0.92, 0.96, 0.55), false, 2.0)

	# Se for dupla (Marcos & pequena Sofia), desenha a filha de mãos dadas ao lado!
	if data.is_pair:
		var dx: float = ox + 9.5 * s
		var dy: float = floor(sin(_anim_time * 3.0 + 1.0) * 1.2)
		# Cobertor / vestidinho da filha
		draw_rect(Rect2(dx - 3 * s, dy - 10 * s, 6 * s, 7 * s), Color(0.58, 0.42, 0.46))
		draw_rect(Rect2(dx - 2 * s, -3 * s, 1.8 * s, 3 * s), Color(0.28, 0.24, 0.26))
		draw_rect(Rect2(dx + 0.4 * s, -3 * s, 1.8 * s, 3 * s), Color(0.28, 0.24, 0.26))
		# Cabeça pálida da Sofia
		draw_rect(Rect2(dx - 2.6 * s, dy - 15 * s, 5.2 * s, 5.2 * s), Color(0.90, 0.84, 0.80))
		draw_rect(Rect2(dx - 3 * s, dy - 16 * s, 6 * s, 2.5 * s), Color(0.24, 0.18, 0.14))
		draw_rect(Rect2(dx - 1.2 * s, dy - 13 * s, 1.0 * s, 1.0 * s), Color(0.10, 0.10, 0.12))
		draw_rect(Rect2(dx + 0.8 * s, dy - 13 * s, 1.0 * s, 1.0 * s), Color(0.10, 0.10, 0.12))

	# Partículas de contaminação / sabotagem
	if _state == AnimState.SICK and data.has_trait("contaminated"):
		var puff_y: float = oy - 24 * s - fmod(_anim_time * 24.0, 20.0)
		draw_rect(Rect2(ox + 12, puff_y, 5, 5), Color(0.50, 0.95, 0.38, 0.85))
	elif _state == AnimState.SABOTAGE:
		if sin(_anim_time * 14.0) > 0.2:
			draw_rect(Rect2(ox + 16 * _facing, oy - 12 * s, 6, 6), Color(0.98, 0.30, 0.24))
