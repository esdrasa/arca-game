class_name ResidentActor
extends Node2D

## Personagem em pixel art (Nearest) com animações ricas por profissão,
## ferramentas/props na mão, pânico sobrenatural, luto e suporte a duplas (Pai & Criança).

enum AnimState { IDLE, WALK, WORK, ENTERTAIN, SICK, SABOTAGE, PROTEST, PREACH, PANIC, MOURN, DEAD }

var data: ResidentData
var assigned_room: String = "cafeteria"
var walk_bounds: Vector2 = Vector2(120.0, 560.0)
var show_name_tag: bool = false
var script_controlled: bool = false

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
	if data != null and not data.alive:
		_state = AnimState.DEAD
		return
	_state = new_state
	_bubble_icon = icon
	_state_timer = duration


func set_cinematic_walk(walking: bool, dir: float = 1.0) -> void:
	script_controlled = true
	_facing = dir
	_state = AnimState.WALK if walking else AnimState.IDLE
	_bubble_icon = ""


func migrate_to_room(new_room: String, target_pos: Vector2, new_bounds: Vector2, shaft_x: float) -> void:
	## Faz o personagem caminhar até o poço do elevador, mudar de andar/sala e assumir a nova sala!
	if data != null and not data.alive:
		return
	if assigned_room == new_room:
		return
	assigned_room = new_room
	walk_bounds = new_bounds
	script_controlled = true
	_state = AnimState.WALK
	_bubble_icon = ""

	var tw := create_tween()
	var same_floor: bool = absf(position.y - target_pos.y) < 12.0
	if same_floor:
		_facing = signf(target_pos.x - position.x)
		tw.tween_property(self, "position:x", target_pos.x, 1.15)
	else:
		# Vai até o elevador -> sobe/desce de andar -> caminha para a nova sala!
		_facing = signf(shaft_x - position.x)
		tw.tween_property(self, "position:x", shaft_x, 0.65)
		tw.tween_property(self, "position:y", target_pos.y, 0.55)
		tw.tween_callback(func() -> void:
			_facing = signf(target_pos.x - position.x)
		)
		tw.tween_property(self, "position:x", target_pos.x, 0.65)

	tw.finished.connect(func() -> void:
		script_controlled = false
		_target_x = target_pos.x
		_pick_next_action()
	)


func _process(delta: float) -> void:
	_anim_time += delta
	if data != null and not data.alive:
		_state = AnimState.DEAD
		_bubble_icon = "✝"
		_update_smooth_labels()
		queue_redraw()
		return

	if not script_controlled:
		_state_timer -= delta
		if _state == AnimState.WALK or _state == AnimState.PANIC:
			var spd: float = 115.0 if _state == AnimState.PANIC else 64.0
			var dir: float = signf(_target_x - position.x)
			if absf(_target_x - position.x) < 5.0:
				position.x = _target_x
				if _state == AnimState.PANIC and _state_timer > 0.0:
					_target_x = _rng.randf_range(walk_bounds.x, walk_bounds.y)
				else:
					_pick_next_action()
			else:
				_facing = dir if dir != 0.0 else _facing
				position.x += dir * spd * delta
		elif _state_timer <= 0.0:
			_pick_next_action()

	_update_smooth_labels()
	queue_redraw()


func _update_smooth_labels() -> void:
	if _name_badge != null:
		_name_badge.visible = show_name_tag
		if data != null:
			var first: String = data.display_name.split(" ")[0]
			_name_label.text = (first + " ✝") if not data.alive else first
			_name_label.add_theme_color_override("font_color", Color(0.95, 0.35, 0.35) if not data.alive else Color(0.92, 0.96, 0.94))

	if _bubble_label != null:
		if _state == AnimState.DEAD:
			_bubble_label.text = "✝"
			_bubble_label.position = Vector2(-18, -56)
			_bubble_label.add_theme_color_override("font_color", Color(0.86, 0.32, 0.32))
			_bubble_label.visible = true
		elif _state == AnimState.ENTERTAIN:
			_bubble_label.text = "♪"
			_bubble_label.position = Vector2(2, -98 - fmod(_anim_time * 24.0, 18.0))
			_bubble_label.add_theme_color_override("font_color", Color(0.98, 0.85, 0.35))
			_bubble_label.visible = true
		elif _bubble_icon != "":
			_bubble_label.text = _bubble_icon
			_bubble_label.position = Vector2(-18, -106)
			var col: Color = Color(0.95, 0.85, 0.40)
			if _state in [AnimState.PROTEST, AnimState.PANIC]:
				col = Color(0.98, 0.32, 0.28)
			elif _state == AnimState.PREACH:
				col = Color(0.98, 0.72, 0.22)
			elif _state == AnimState.MOURN:
				col = Color(0.68, 0.76, 0.92)
			_bubble_label.add_theme_color_override("font_color", col)
			_bubble_label.visible = true
		else:
			_bubble_label.visible = false


func _pick_next_action() -> void:
	if data == null or not data.alive:
		return
	var roll: float = _rng.randf()

	# Se há Assombração ativa na Arca, moradores entram em pânico!
	if GameState.haunting_active and not GameState.haunting_pacified and not data.has_trait("terminal_illness") and roll < 0.42:
		_state = AnimState.PANIC
		_target_x = _rng.randf_range(walk_bounds.x, walk_bounds.y)
		_bubble_icon = "👁"
		_state_timer = _rng.randf_range(2.0, 3.2)
		return
	if GameState.deaths_count > 0 and roll < 0.22:
		_state = AnimState.MOURN
		_bubble_icon = "..."
		_state_timer = _rng.randf_range(2.2, 3.6)
		return
	if data.has_trait("future_despot") and roll < 0.45:
		_state = AnimState.PREACH
		_bubble_icon = "✦"
		_state_timer = _rng.randf_range(2.8, 4.4)
		return
	if (data.has_trait("contaminated") or data.has_trait("terminal_illness")) and roll < 0.42:
		_state = AnimState.SICK
		_bubble_icon = "♥" if data.has_trait("terminal_illness") else "☢"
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
	if GameState.morale < 38 and roll < 0.45:
		_state = AnimState.PROTEST
		_bubble_icon = "!"
		_state_timer = _rng.randf_range(2.2, 3.5)
		return

	if roll < 0.44:
		_state = AnimState.WALK
		_target_x = _rng.randf_range(walk_bounds.x, walk_bounds.y)
		_bubble_icon = ""
		_state_timer = 5.5
	elif roll < 0.82:
		_state = AnimState.WORK
		_bubble_icon = "⚙" if data.profession_tag in ["nuclear_scientist", "computer_scientist", "engineer", "biologist", "medic"] else ""
		_state_timer = _rng.randf_range(2.6, 4.6)
	else:
		_state = AnimState.IDLE
		_bubble_icon = ""
		_state_timer = _rng.randf_range(1.6, 3.0)


func _draw() -> void:
	if data == null:
		return

	var s: float = 2.6

	# Estado MORTO: corpo coberto por lençol/memorial no chão
	if _state == AnimState.DEAD:
		draw_rect(Rect2(-14 * s, -6 * s, 28 * s, 6 * s), Color(0.28, 0.28, 0.30))
		draw_rect(Rect2(-14 * s, -6 * s, 28 * s, 2 * s), Color(0.45, 0.20, 0.20))
		return

	# Aura messiânica (estilo Duna)
	if _state == AnimState.PREACH and data.has_trait("future_despot"):
		var pulse: float = 0.12 + 0.08 * sin(_anim_time * 4.0)
		draw_circle(Vector2(0, -14 * s), 16 * s, Color(0.96, 0.68, 0.22, pulse))

	# Sombra
	var shadow_w: float = 22 * s if data.is_pair else 14 * s
	draw_rect(Rect2(-7 * s, -2 * s, shadow_w, 3 * s), Color(0.0, 0.0, 0.0, 0.42))

	var bob: float = 0.0
	var leg_offset: float = 0.0
	var arm_l: float = 0.0
	var arm_r: float = 0.0
	var crouch: float = 0.0
	var shiver_x: float = 0.0
	var mouth_open: bool = false

	match _state:
		AnimState.WALK:
			bob = absf(sin(_anim_time * 10.0)) * -1.7
			leg_offset = sin(_anim_time * 10.0) * 2.8
			arm_l = -leg_offset * 0.7
			arm_r = leg_offset * 0.7
		AnimState.PANIC:
			bob = absf(sin(_anim_time * 18.0)) * -2.6
			leg_offset = sin(_anim_time * 18.0) * 3.8
			arm_l = -7.0
			arm_r = -7.0
			shiver_x = sin(_anim_time * 30.0) * 0.6
			mouth_open = true
		AnimState.WORK:
			bob = sin(_anim_time * 4.0) * 0.6
			arm_r = -3.0 + sin(_anim_time * 11.0) * 2.6
			arm_l = -1.5
		AnimState.ENTERTAIN:
			bob = sin(_anim_time * 5.0) * 1.4
			arm_l = -2.0
			arm_r = -2.5 + sin(_anim_time * 10.0) * 1.8
			mouth_open = sin(_anim_time * 7.0) > 0.2
		AnimState.SICK:
			crouch = 2.0
			shiver_x = sin(_anim_time * 18.0) * 0.9
		AnimState.MOURN:
			crouch = 4.0
			arm_l = 1.5
			arm_r = 1.5
		AnimState.SABOTAGE:
			crouch = 3.2
			arm_r = sin(_anim_time * 14.0) * 2.0
		AnimState.PROTEST, AnimState.PREACH:
			bob = absf(sin(_anim_time * 5.5)) * -1.8
			arm_l = -6.0
			arm_r = -6.0
			mouth_open = sin(_anim_time * 8.0) > 0.0
		_:
			bob = sin(_anim_time * 2.5) * 0.6

	var ox: float = floor(shiver_x * s)
	var oy: float = floor((bob + crouch) * s)

	# Pernas articuladas
	var leg_h: float = (6.0 - crouch * 0.5) * s
	draw_rect(Rect2(ox + (-4 + leg_offset * 0.5) * s, -leg_h, 3 * s, leg_h), data.suit_color.darkened(0.35))
	draw_rect(Rect2(ox + (1 - leg_offset * 0.5) * s, -leg_h, 3 * s, leg_h), data.suit_color.darkened(0.35))

	# Tronco / Traje com sombra lateral
	draw_rect(Rect2(ox - 5 * s, oy - 15 * s, 10 * s, 9 * s), data.suit_color)
	draw_rect(Rect2(ox - 5 * s, oy - 15 * s, 2 * s, 9 * s), data.suit_color.darkened(0.18))
	draw_rect(Rect2(ox - 2 * s, oy - 15 * s, 4 * s, 4 * s), data.accent_color)

	# Braços animados
	draw_rect(Rect2(ox - 7 * s, oy + (-14 + arm_l) * s, 2 * s, 6 * s), data.suit_color.darkened(0.12))
	draw_rect(Rect2(ox + 5 * s, oy + (-14 + arm_r) * s, 2 * s, 6 * s), data.suit_color.darkened(0.12))

	# Props / Ferramentas específicas na mão durante WORK ou ENTERTAIN!
	if _state == AnimState.WORK:
		if data.profession_tag == "computer_scientist":
			# Tablet luminoso ciano
			draw_rect(Rect2(ox + 6 * s * _facing, oy - 13 * s, 5 * s, 4 * s), Color(0.12, 0.16, 0.20))
			draw_rect(Rect2(ox + (6 * _facing + 1) * s, oy - 12 * s, 3 * s, 2 * s), Color(0.30, 0.95, 0.80))
		elif data.profession_tag in ["engineer", "nuclear_scientist"]:
			# Chave inglesa + faíscas
			draw_rect(Rect2(ox + 6 * s * _facing, oy + (-13 + arm_r) * s, 5 * s, 2 * s), Color(0.75, 0.78, 0.82))
			if sin(_anim_time * 16.0) > 0.35:
				draw_rect(Rect2(ox + 11 * s * _facing, oy + (-14 + arm_r) * s, 2 * s, 2 * s), Color(0.98, 0.85, 0.26))
		elif data.profession_tag in ["medic", "biologist"]:
			# Prancheta / frasco médico
			draw_rect(Rect2(ox + 6 * s * _facing, oy - 13 * s, 4 * s, 5 * s), Color(0.86, 0.88, 0.90))
			draw_rect(Rect2(ox + (6 * _facing + 1) * s, oy - 11 * s, 2 * s, 2 * s), Color(0.88, 0.24, 0.24))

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

	# Olhos (com piscada natural!)
	var blinking: bool = fmod(_anim_time + float(get_instance_id() % 7), 4.6) > 4.45
	var eye_h: float = 0.6 * s if blinking else 1.5 * s
	var eye_shift: float = 1.0 if _facing > 0.0 else -1.0
	draw_rect(Rect2(ox + (-2 + eye_shift) * s, oy - 20 * s, 1.5 * s, eye_h), Color(0.08, 0.08, 0.10))
	draw_rect(Rect2(ox + (1 + eye_shift) * s, oy - 20 * s, 1.5 * s, eye_h), Color(0.08, 0.08, 0.10))

	if mouth_open:
		draw_rect(Rect2(ox + (-0.8 + eye_shift * 0.5) * s, oy - 17.5 * s, 2.0 * s, 1.8 * s), Color(0.24, 0.10, 0.10))

	if data.has_glasses:
		draw_rect(Rect2(ox + (-3 + eye_shift) * s, oy - 21 * s, 7 * s, 3 * s), Color(0.75, 0.92, 0.96, 0.55), false, 2.0)

	# Criança doente junto ao pai (menina ou menino)
	if data.is_pair:
		var dx: float = ox + 9.5 * s
		var dy: float = floor(sin(_anim_time * 3.0 + 1.0) * 1.2)
		var is_boy: bool = data.display_name.contains("Pedro")
		var child_col: Color = Color(0.36, 0.48, 0.60) if is_boy else Color(0.58, 0.42, 0.46)
		draw_rect(Rect2(dx - 3 * s, dy - 10 * s, 6 * s, 7 * s), child_col)
		draw_rect(Rect2(dx - 2 * s, -3 * s, 1.8 * s, 3 * s), Color(0.28, 0.24, 0.26))
		draw_rect(Rect2(dx + 0.4 * s, -3 * s, 1.8 * s, 3 * s), Color(0.28, 0.24, 0.26))
		draw_rect(Rect2(dx - 2.6 * s, dy - 15 * s, 5.2 * s, 5.2 * s), Color(0.90, 0.84, 0.80))
		draw_rect(Rect2(dx - 3 * s, dy - 16 * s, 6 * s, 2.5 * s), Color(0.24, 0.18, 0.14))
		draw_rect(Rect2(dx - 1.2 * s, dy - 13 * s, 1.0 * s, 1.0 * s), Color(0.10, 0.10, 0.12))
		draw_rect(Rect2(dx + 0.8 * s, dy - 13 * s, 1.0 * s, 1.0 * s), Color(0.10, 0.10, 0.12))

	# Partículas de doença / sabotagem
	if _state == AnimState.SICK and data.has_trait("contaminated"):
		var puff_y: float = oy - 24 * s - fmod(_anim_time * 24.0, 20.0)
		draw_rect(Rect2(ox + 12, puff_y, 5, 5), Color(0.50, 0.95, 0.38, 0.85))
	elif _state == AnimState.SABOTAGE:
		if sin(_anim_time * 14.0) > 0.2:
			draw_rect(Rect2(ox + 16 * _facing, oy - 12 * s, 6, 6), Color(0.98, 0.30, 0.24))
