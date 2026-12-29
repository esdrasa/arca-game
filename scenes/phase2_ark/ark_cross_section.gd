class_name ArkCrossSection
extends Node2D

## Corte lateral HD (1280x720) da Arca Reserva #04 com 6 SALAS em 2 andares
## ligados por 2 poços de elevador + aparição rara da Assombração no escuro.

const ROOMS: Dictionary = {
	"lab": {
		"name": "LABORATÓRIO",
		"rect": Rect2(56, 98, 370, 240),
		"floor_y": 322.0,
		"accent": Color(0.25, 0.85, 0.78)
	},
	"medbay": {
		"name": "ENFERMARIA",
		"rect": Rect2(455, 98, 370, 240),
		"floor_y": 322.0,
		"accent": Color(0.92, 0.36, 0.38)
	},
	"command": {
		"name": "SALA DE COMANDO",
		"rect": Rect2(854, 98, 370, 240),
		"floor_y": 322.0,
		"accent": Color(0.42, 0.94, 0.56)
	},
	"reactor": {
		"name": "REATOR NUCLEAR",
		"rect": Rect2(56, 368, 370, 240),
		"floor_y": 592.0,
		"accent": Color(0.95, 0.72, 0.22)
	},
	"cafeteria": {
		"name": "REFEITÓRIO",
		"rect": Rect2(455, 368, 370, 240),
		"floor_y": 592.0,
		"accent": Color(0.95, 0.60, 0.30)
	},
	"hydroponics": {
		"name": "ESTUFA HIDROPÔNICA",
		"rect": Rect2(854, 368, 370, 240),
		"floor_y": 592.0,
		"accent": Color(0.56, 0.92, 0.38)
	}
}

const ELEVATOR_SHAFTS: Array[float] = [440.0, 839.0]

var emergency_room_id: String = ""
var highlighted_room_id: String = ""
var haunted_room_id: String = ""
var _time: float = 0.0
var _ghost_timer: float = 4.0
var _ghost_visible_time: float = 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	_create_room_labels()


func _create_room_labels() -> void:
	for room_id: String in ROOMS.keys():
		var data: Dictionary = ROOMS[room_id]
		var rect: Rect2 = data["rect"]
		var accent: Color = data["accent"]

		var badge := Panel.new()
		badge.position = Vector2(rect.position.x + 8, rect.position.y + 8)
		badge.size = Vector2(182, 24)
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.05, 0.07, 0.07, 0.88)
		sb.border_color = Color(accent.r, accent.g, accent.b, 0.55)
		sb.set_border_width_all(1)
		badge.add_theme_stylebox_override("panel", sb)
		add_child(badge)

		var lbl := Label.new()
		lbl.text = String(data["name"])
		lbl.position = Vector2(8, 2)
		lbl.size = Vector2(166, 20)
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lbl.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		lbl.add_theme_font_size_override("font_size", 13)
		lbl.add_theme_color_override("font_color", accent)
		badge.add_child(lbl)


func _process(delta: float) -> void:
	_time += delta

	if GameState.haunting_active and not GameState.haunting_pacified:
		if _ghost_visible_time > 0.0:
			_ghost_visible_time -= delta
			if _ghost_visible_time <= 0.0:
				haunted_room_id = ""
		else:
			_ghost_timer -= delta
			if _ghost_timer <= 0.0:
				var keys: Array = ROOMS.keys()
				haunted_room_id = String(keys[_rng.randi_range(0, keys.size() - 1)])
				_ghost_visible_time = _rng.randf_range(1.6, 2.8)
				_ghost_timer = _rng.randf_range(4.5, 8.0)
				AudioManager.play_ghost_whisper()
	else:
		haunted_room_id = ""

	queue_redraw()


func get_room_center(room_id: String) -> Vector2:
	if not ROOMS.has(room_id):
		return Vector2(640, 360)
	var rect: Rect2 = ROOMS[room_id]["rect"]
	return rect.position + rect.size * 0.5


func get_room_floor_y(room_id: String) -> float:
	if not ROOMS.has(room_id):
		return 592.0
	return float(ROOMS[room_id]["floor_y"])


func get_room_walk_bounds(room_id: String) -> Vector2:
	var rect: Rect2 = ROOMS[room_id]["rect"]
	return Vector2(rect.position.x + 36.0, rect.position.x + rect.size.x - 36.0)


func get_nearest_shaft_x(from_x: float) -> float:
	var best: float = ELEVATOR_SHAFTS[0]
	for sx: float in ELEVATOR_SHAFTS:
		if absf(sx - from_x) < absf(best - from_x):
			best = sx
	return best


func get_room_at_point(world_pos: Vector2) -> String:
	for room_id: String in ROOMS.keys():
		var rect: Rect2 = ROOMS[room_id]["rect"]
		if rect.has_point(world_pos):
			return room_id
	return ""


func _draw() -> void:
	draw_rect(Rect2(0, 0, 1280, 720), Color(0.055, 0.055, 0.06))
	for i in range(8):
		draw_rect(Rect2(0, 64.0 + i * 86.0, 1280, 10), Color(0.085, 0.08, 0.075))

	# Casco blindado externo da Arca
	draw_rect(Rect2(40, 78, 1200, 552), Color(0.15, 0.16, 0.17))
	draw_rect(Rect2(40, 78, 1200, 552), Color(0.32, 0.34, 0.34), false, 4.0)

	# Escotilha blindada superior + 2 poços verticais de elevador conectando os 2 andares!
	draw_rect(Rect2(576, 58, 128, 26), Color(0.24, 0.26, 0.27))
	draw_rect(Rect2(592, 64, 96, 8), Color(0.86, 0.68, 0.18))
	for sx: float in ELEVATOR_SHAFTS:
		draw_rect(Rect2(sx - 13.0, 82, 26, 544), Color(0.09, 0.10, 0.11))
		for ry in range(100, 616, 22):
			draw_rect(Rect2(sx - 9.0, ry, 18, 4), Color(0.24, 0.26, 0.26))

	_draw_lab_room()
	_draw_medbay_room()
	_draw_command_room()
	_draw_reactor_room()
	_draw_cafeteria_room()
	_draw_hydroponics_room()

	# Assombração rara espreitando no escuro
	if haunted_room_id != "" and ROOMS.has(haunted_room_id):
		var hr: Rect2 = ROOMS[haunted_room_id]["rect"]
		draw_rect(hr, Color(0.02, 0.01, 0.04, 0.58 + 0.18 * sin(_time * 24.0)))
		var gx: float = hr.position.x + hr.size.x - 52.0 + sin(_time * 18.0) * 3.0
		var gy: float = hr.position.y + hr.size.y - 16.0
		draw_rect(Rect2(gx - 18, gy - 118, 36, 118), Color(0.02, 0.01, 0.03, 0.92))
		draw_circle(Vector2(gx, gy - 122), 18.0, Color(0.02, 0.01, 0.03, 0.94))
		draw_circle(Vector2(gx - 6, gy - 126), 2.8, Color(0.96, 0.96, 1.0, 0.95))
		draw_circle(Vector2(gx + 6, gy - 126), 2.8, Color(0.96, 0.96, 1.0, 0.95))
		draw_rect(Rect2(gx - 4, gy - 118, 8, 22), Color(0.0, 0.0, 0.0, 0.98))

	for room_id: String in ROOMS.keys():
		var data: Dictionary = ROOMS[room_id]
		var rect: Rect2 = data["rect"]
		var accent: Color = data["accent"]
		if room_id == emergency_room_id:
			var pulse: float = 0.16 + 0.18 * (0.5 + 0.5 * sin(_time * 8.0))
			draw_rect(rect, Color(0.95, 0.15, 0.15, pulse))
			draw_rect(rect, Color(0.98, 0.28, 0.24, 0.95), false, 4.0)
		elif room_id == highlighted_room_id:
			draw_rect(rect, Color(accent.r, accent.g, accent.b, 0.92), false, 3.0)
		else:
			draw_rect(rect, Color(0.26, 0.30, 0.31), false, 2.0)


func _draw_lab_room() -> void:
	var r: Rect2 = ROOMS["lab"]["rect"]
	draw_rect(r, Color(0.09, 0.15, 0.16))
	draw_rect(Rect2(r.position.x, r.position.y + r.size.y - 16, r.size.x, 16), Color(0.18, 0.24, 0.25))
	for i in range(3):
		var tx: float = r.position.x + 28 + i * 48
		var ty: float = r.position.y + 66
		draw_rect(Rect2(tx, ty, 28, 96), Color(0.07, 0.25, 0.28))
		var bubble_y: float = ty + 80 - fmod(_time * (26.0 + i * 8.0), 66.0)
		draw_rect(Rect2(tx + 9, bubble_y, 7, 7), Color(0.45, 0.96, 0.86))
		draw_rect(Rect2(tx, ty, 28, 96), Color(0.32, 0.58, 0.60), false, 2.0)
	var cx: float = r.position.x + 196
	var cy: float = r.position.y + 72
	draw_rect(Rect2(cx, cy, 148, 100), Color(0.14, 0.18, 0.20))
	draw_rect(Rect2(cx + 10, cy + 12, 74, 44), Color(0.05, 0.18, 0.12))
	for b in range(5):
		var bh: float = 10.0 + 22.0 * (0.5 + 0.5 * sin(_time * 4.0 + b * 1.2))
		draw_rect(Rect2(cx + 16 + b * 12, cy + 50 - bh, 8, bh), Color(0.30, 0.92, 0.65))


func _draw_medbay_room() -> void:
	var r: Rect2 = ROOMS["medbay"]["rect"]
	draw_rect(r, Color(0.13, 0.15, 0.16))
	draw_rect(Rect2(r.position.x, r.position.y + r.size.y - 16, r.size.x, 16), Color(0.24, 0.27, 0.28))
	var mx: float = r.position.x + 170
	var my: float = r.position.y + 48
	draw_rect(Rect2(mx + 12, my, 12, 34), Color(0.86, 0.24, 0.26))
	draw_rect(Rect2(mx, my + 11, 36, 12), Color(0.86, 0.24, 0.26))
	for i in range(2):
		var bx: float = r.position.x + 28 + i * 194
		var by: float = r.position.y + 160
		draw_rect(Rect2(bx, by, 122, 28), Color(0.78, 0.83, 0.85))
		draw_rect(Rect2(bx + 6, by + 28, 8, 34), Color(0.34, 0.37, 0.40))
		draw_rect(Rect2(bx + 108, by + 28, 8, 34), Color(0.34, 0.37, 0.40))
		draw_rect(Rect2(bx + 10, by - 10, 28, 12), Color(0.90, 0.93, 0.95))
	var ecg_x: float = r.position.x + 236
	var ecg_y: float = r.position.y + 52
	draw_rect(Rect2(ecg_x, ecg_y, 108, 48), Color(0.05, 0.10, 0.08))
	var scan: float = fmod(_time * 60.0, 92.0)
	draw_line(Vector2(ecg_x + 8, ecg_y + 24), Vector2(ecg_x + 100, ecg_y + 24), Color(0.20, 0.55, 0.35), 2.0)
	draw_rect(Rect2(ecg_x + 8 + scan, ecg_y + 12, 4, 20), Color(0.40, 0.98, 0.55))


func _draw_command_room() -> void:
	var r: Rect2 = ROOMS["command"]["rect"]
	draw_rect(r, Color(0.09, 0.11, 0.10))
	draw_rect(Rect2(r.position.x, r.position.y + r.size.y - 16, r.size.x, 16), Color(0.18, 0.20, 0.19))
	# Parede de monitores táticos de fósforo verde + antena de rádio de superfície
	for i in range(3):
		var sx: float = r.position.x + 24 + i * 110
		var sy: float = r.position.y + 54
		draw_rect(Rect2(sx, sy, 96, 62), Color(0.03, 0.08, 0.05))
		draw_rect(Rect2(sx, sy, 96, 62), Color(0.26, 0.48, 0.32), false, 2.0)
		var pulse_y: float = sy + 12 + fmod(_time * 22.0 + float(i) * 14.0, 40.0)
		draw_line(Vector2(sx + 6, pulse_y), Vector2(sx + 90, pulse_y), Color(0.32, 0.94, 0.48, 0.55), 2.0)
	# Mesa tática central de decisão política
	draw_rect(Rect2(r.position.x + 96, r.position.y + 166, 178, 16), Color(0.26, 0.28, 0.26))
	draw_rect(Rect2(r.position.x + 114, r.position.y + 182, 12, 40), Color(0.18, 0.20, 0.18))
	draw_rect(Rect2(r.position.x + 244, r.position.y + 182, 12, 40), Color(0.18, 0.20, 0.18))


func _draw_reactor_room() -> void:
	var r: Rect2 = ROOMS["reactor"]["rect"]
	draw_rect(r, Color(0.14, 0.12, 0.10))
	draw_rect(Rect2(r.position.x, r.position.y + r.size.y - 16, r.size.x, 16), Color(0.24, 0.22, 0.18))
	for s in range(12):
		var col: Color = Color(0.85, 0.65, 0.16) if s % 2 == 0 else Color(0.14, 0.14, 0.14)
		draw_rect(Rect2(r.position.x + s * 30, r.position.y + r.size.y - 22, 30, 6), col)
	var core_x: float = r.position.x + 122
	var core_y: float = r.position.y + 44
	draw_rect(Rect2(r.position.x + 12, core_y + 54, 110, 20), Color(0.32, 0.30, 0.26))
	draw_rect(Rect2(core_x + 124, core_y + 54, 110, 20), Color(0.32, 0.30, 0.26))
	draw_rect(Rect2(core_x, core_y, 124, 170), Color(0.20, 0.22, 0.24))
	var glow_t: float = 0.5 + 0.5 * sin(_time * (8.0 if emergency_room_id == "reactor" else 3.2))
	var core_col: Color = Color(0.95, 0.28, 0.20) if emergency_room_id == "reactor" else Color(0.25, 0.88, 0.92)
	draw_rect(Rect2(core_x + 22, core_y + 20, 80, 126), Color(core_col.r, core_col.g, core_col.b, 0.40 + 0.45 * glow_t))
	draw_rect(Rect2(core_x + 38, core_y + 36, 48, 94), core_col.lightened(0.25))


func _draw_cafeteria_room() -> void:
	var r: Rect2 = ROOMS["cafeteria"]["rect"]
	var warmth: float = clampf(float(GameState.morale) / 100.0, 0.0, 1.0)
	var wall_col: Color = Color(0.11, 0.11, 0.14).lerp(Color(0.22, 0.17, 0.13), warmth)
	draw_rect(r, wall_col)
	draw_rect(Rect2(r.position.x, r.position.y + r.size.y - 16, r.size.x, 16), Color(0.28, 0.22, 0.18))
	for i in range(2):
		var lx: float = r.position.x + 100 + i * 170
		draw_rect(Rect2(lx, r.position.y + 4, 4, 24), Color(0.25, 0.25, 0.25))
		draw_rect(Rect2(lx - 14, r.position.y + 28, 32, 10), Color(0.95, 0.82, 0.42, 0.65 + 0.3 * warmth))
	var mx: float = r.position.x + 124
	var my: float = r.position.y + 60
	draw_rect(Rect2(mx, my, 122, 68), Color(0.14, 0.18, 0.24))
	if GameState.has_profession("artist"):
		draw_rect(Rect2(mx + 10, my + 32, 102, 26), Color(0.28, 0.62, 0.38))
		draw_circle(Vector2(mx + 86, my + 22), 13.0, Color(0.96, 0.80, 0.32))
	draw_rect(Rect2(mx, my, 122, 68), Color(0.45, 0.36, 0.26), false, 3.0)
	for t in range(2):
		var tx: float = r.position.x + 30 + t * 184
		var ty: float = r.position.y + 172
		draw_rect(Rect2(tx, ty, 124, 14), Color(0.48, 0.33, 0.22))
		draw_rect(Rect2(tx + 14, ty + 14, 8, 38), Color(0.32, 0.22, 0.16))
		draw_rect(Rect2(tx + 102, ty + 14, 8, 38), Color(0.32, 0.22, 0.16))


func _draw_hydroponics_room() -> void:
	var r: Rect2 = ROOMS["hydroponics"]["rect"]
	draw_rect(r, Color(0.10, 0.13, 0.11))
	draw_rect(Rect2(r.position.x, r.position.y + r.size.y - 16, r.size.x, 16), Color(0.18, 0.24, 0.20))
	# Lâmpadas UV de cultivo (brilho magenta/verde suave) + 3 bancadas hidropônicas com plantas!
	for i in range(3):
		var bx: float = r.position.x + 24 + i * 112
		# Luz UV superior
		draw_rect(Rect2(bx + 10, r.position.y + 44, 76, 8), Color(0.76, 0.38, 0.86, 0.85))
		draw_colored_polygon(
			PackedVector2Array([Vector2(bx + 12, r.position.y + 52), Vector2(bx + 84, r.position.y + 52), Vector2(bx + 94, r.position.y + 168), Vector2(bx + 2, r.position.y + 168)]),
			Color(0.68, 0.36, 0.82, 0.10)
		)
		# Bancada metálica + folhagem crescendo
		draw_rect(Rect2(bx + 6, r.position.y + 168, 84, 20), Color(0.24, 0.30, 0.28))
		draw_rect(Rect2(bx + 12, r.position.y + 188, 8, 34), Color(0.18, 0.22, 0.20))
		draw_rect(Rect2(bx + 76, r.position.y + 188, 8, 34), Color(0.18, 0.22, 0.20))
		for p in range(4):
			var px: float = bx + 16 + p * 18
			var sway: float = sin(_time * 2.0 + float(p + i)) * 2.0
			draw_line(Vector2(px, r.position.y + 168), Vector2(px + sway, r.position.y + 144), Color(0.32, 0.76, 0.34), 3.0)
			draw_circle(Vector2(px + sway, r.position.y + 142), 6.5, Color(0.42, 0.88, 0.38))
