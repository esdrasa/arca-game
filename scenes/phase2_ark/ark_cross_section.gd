class_name ArkCrossSection
extends Node2D

## Corte lateral HD (1280x720) da Arca subterrânea com placas de texto suaves (Label + fonte vetorial).

const ROOMS: Dictionary = {
	"lab": {
		"name": "LABORATÓRIO",
		"rect": Rect2(76, 98, 540, 240),
		"floor_y": 322.0,
		"accent": Color(0.25, 0.85, 0.78)
	},
	"medbay": {
		"name": "ENFERMARIA",
		"rect": Rect2(664, 98, 540, 240),
		"floor_y": 322.0,
		"accent": Color(0.92, 0.36, 0.38)
	},
	"reactor": {
		"name": "REATOR NUCLEAR",
		"rect": Rect2(76, 368, 540, 240),
		"floor_y": 592.0,
		"accent": Color(0.95, 0.72, 0.22)
	},
	"cafeteria": {
		"name": "REFEITÓRIO",
		"rect": Rect2(664, 368, 540, 240),
		"floor_y": 592.0,
		"accent": Color(0.95, 0.60, 0.30)
	}
}

var emergency_room_id: String = ""
var highlighted_room_id: String = ""
var _time: float = 0.0


func _ready() -> void:
	_create_room_labels()


func _create_room_labels() -> void:
	for room_id: String in ROOMS.keys():
		var data: Dictionary = ROOMS[room_id]
		var rect: Rect2 = data["rect"]
		var accent: Color = data["accent"]

		var badge := Panel.new()
		badge.position = Vector2(rect.position.x + 10, rect.position.y + 8)
		badge.size = Vector2(174, 26)
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.05, 0.07, 0.07, 0.86)
		sb.border_color = Color(accent.r, accent.g, accent.b, 0.55)
		sb.set_border_width_all(1)
		badge.add_theme_stylebox_override("panel", sb)
		add_child(badge)

		var lbl := Label.new()
		lbl.text = String(data["name"])
		lbl.position = Vector2(8, 2)
		lbl.size = Vector2(158, 22)
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lbl.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		lbl.add_theme_font_size_override("font_size", 14)
		lbl.add_theme_color_override("font_color", accent)
		badge.add_child(lbl)


func _process(delta: float) -> void:
	_time += delta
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
	return Vector2(rect.position.x + 48.0, rect.position.x + rect.size.x - 48.0)


func get_room_at_point(world_pos: Vector2) -> String:
	for room_id: String in ROOMS.keys():
		var rect: Rect2 = ROOMS[room_id]["rect"]
		if rect.has_point(world_pos):
			return room_id
	return ""


func _draw() -> void:
	# Subsolo / Rocha e concreto externo
	draw_rect(Rect2(0, 0, 1280, 720), Color(0.06, 0.06, 0.07))
	for i in range(8):
		var y: float = 64.0 + i * 86.0
		draw_rect(Rect2(0, y, 1280, 10), Color(0.09, 0.085, 0.085))

	# Casco blindado externo da Arca
	draw_rect(Rect2(54, 78, 1172, 552), Color(0.16, 0.18, 0.19))
	draw_rect(Rect2(54, 78, 1172, 552), Color(0.32, 0.36, 0.36), false, 4.0)

	# Escotilha blindada selada no topo central
	draw_rect(Rect2(576, 58, 128, 28), Color(0.26, 0.28, 0.29))
	draw_rect(Rect2(592, 64, 96, 10), Color(0.86, 0.68, 0.18))
	# Poço central do elevador
	draw_rect(Rect2(624, 80, 32, 548), Color(0.10, 0.11, 0.12))
	for rung_y in range(104, 614, 24):
		draw_rect(Rect2(628, rung_y, 24, 5), Color(0.24, 0.27, 0.28))

	# Desenha as 4 salas
	_draw_lab_room()
	_draw_medbay_room()
	_draw_reactor_room()
	_draw_cafeteria_room()

	# Bordas e efeitos de alerta / seleção por sala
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
	for p in range(6):
		draw_rect(Rect2(r.position.x + 16 + p * 86, r.position.y + 42, 74, 174), Color(0.11, 0.17, 0.18))
	draw_rect(Rect2(r.position.x, r.position.y + r.size.y - 16, r.size.x, 16), Color(0.18, 0.24, 0.25))

	for i in range(3):
		var tx: float = r.position.x + 48 + i * 64
		var ty: float = r.position.y + 66
		draw_rect(Rect2(tx, ty, 32, 98), Color(0.07, 0.25, 0.28))
		var bubble_y: float = ty + 82 - fmod(_time * (28.0 + i * 9.0) + i * 24.0, 68.0)
		draw_rect(Rect2(tx + 10, bubble_y, 8, 8), Color(0.45, 0.96, 0.86))
		draw_rect(Rect2(tx + 18, ty + 20 + fmod(_time * 18.0 + i * 15.0, 56.0), 5, 5), Color(0.35, 0.88, 0.80, 0.7))
		draw_rect(Rect2(tx, ty, 32, 98), Color(0.32, 0.58, 0.60), false, 2.0)

	var cx: float = r.position.x + 312
	var cy: float = r.position.y + 72
	draw_rect(Rect2(cx, cy, 184, 102), Color(0.14, 0.18, 0.20))
	draw_rect(Rect2(cx, cy, 184, 102), Color(0.26, 0.34, 0.36), false, 2.0)
	draw_rect(Rect2(cx + 12, cy + 12, 82, 46), Color(0.05, 0.18, 0.12))
	for b in range(6):
		var bh: float = 10.0 + 24.0 * (0.5 + 0.5 * sin(_time * 4.0 + b * 1.2))
		draw_rect(Rect2(cx + 18 + b * 12, cy + 52 - bh, 8, bh), Color(0.30, 0.92, 0.65))
	for led in range(5):
		var on: bool = sin(_time * 5.0 + led * 2.1) > 0.0
		var col: Color = Color(0.35, 0.95, 0.55) if on else Color(0.15, 0.30, 0.22)
		draw_rect(Rect2(cx + 110 + led * 13, cy + 20, 7, 7), col)


func _draw_medbay_room() -> void:
	var r: Rect2 = ROOMS["medbay"]["rect"]
	draw_rect(r, Color(0.13, 0.15, 0.16))
	draw_rect(Rect2(r.position.x, r.position.y + r.size.y - 16, r.size.x, 16), Color(0.24, 0.27, 0.28))

	var mx: float = r.position.x + 254
	var my: float = r.position.y + 48
	draw_rect(Rect2(mx + 12, my, 12, 36), Color(0.86, 0.24, 0.26))
	draw_rect(Rect2(mx, my + 12, 36, 12), Color(0.86, 0.24, 0.26))

	for i in range(2):
		var bx: float = r.position.x + 56 + i * 288
		var by: float = r.position.y + 158
		draw_rect(Rect2(bx, by, 144, 30), Color(0.78, 0.83, 0.85))
		draw_rect(Rect2(bx + 6, by + 30, 10, 34), Color(0.34, 0.37, 0.40))
		draw_rect(Rect2(bx + 128, by + 30, 10, 34), Color(0.34, 0.37, 0.40))
		draw_rect(Rect2(bx + 10, by - 12, 34, 14), Color(0.90, 0.93, 0.95))

	var ecg_x: float = r.position.x + 372
	var ecg_y: float = r.position.y + 52
	draw_rect(Rect2(ecg_x, ecg_y, 122, 54), Color(0.05, 0.10, 0.08))
	draw_rect(Rect2(ecg_x, ecg_y, 122, 54), Color(0.25, 0.42, 0.34), false, 2.0)
	var scan: float = fmod(_time * 66.0, 106.0)
	draw_line(Vector2(ecg_x + 8, ecg_y + 28), Vector2(ecg_x + 114, ecg_y + 28), Color(0.20, 0.55, 0.35), 2.0)
	draw_rect(Rect2(ecg_x + 8 + scan, ecg_y + 14, 5, 22), Color(0.40, 0.98, 0.55))


func _draw_reactor_room() -> void:
	var r: Rect2 = ROOMS["reactor"]["rect"]
	draw_rect(r, Color(0.14, 0.12, 0.10))
	draw_rect(Rect2(r.position.x, r.position.y + r.size.y - 16, r.size.x, 16), Color(0.24, 0.22, 0.18))

	for s in range(18):
		var col: Color = Color(0.85, 0.65, 0.16) if s % 2 == 0 else Color(0.14, 0.14, 0.14)
		draw_rect(Rect2(r.position.x + s * 30, r.position.y + r.size.y - 22, 30, 6), col)

	var core_x: float = r.position.x + 204
	var core_y: float = r.position.y + 44
	draw_rect(Rect2(r.position.x + 18, core_y + 54, 186, 22), Color(0.32, 0.30, 0.26))
	draw_rect(Rect2(core_x + 132, core_y + 54, 186, 22), Color(0.32, 0.30, 0.26))

	draw_rect(Rect2(core_x, core_y, 132, 170), Color(0.20, 0.22, 0.24))
	draw_rect(Rect2(core_x, core_y, 132, 170), Color(0.38, 0.40, 0.42), false, 3.0)
	var glow_t: float = 0.5 + 0.5 * sin(_time * (8.0 if emergency_room_id == "reactor" else 3.2))
	var core_col: Color = Color(0.95, 0.28, 0.20) if emergency_room_id == "reactor" else Color(0.25, 0.88, 0.92)
	draw_rect(Rect2(core_x + 24, core_y + 20, 84, 126), Color(core_col.r, core_col.g, core_col.b, 0.40 + 0.45 * glow_t))
	draw_rect(Rect2(core_x + 42, core_y + 36, 48, 94), core_col.lightened(0.25))


func _draw_cafeteria_room() -> void:
	var r: Rect2 = ROOMS["cafeteria"]["rect"]
	var warmth: float = clampf(float(GameState.morale) / 100.0, 0.0, 1.0)
	var wall_col: Color = Color(0.12, 0.12, 0.15).lerp(Color(0.22, 0.17, 0.13), warmth)
	draw_rect(r, wall_col)
	draw_rect(Rect2(r.position.x, r.position.y + r.size.y - 16, r.size.x, 16), Color(0.28, 0.22, 0.18))

	for i in range(2):
		var lx: float = r.position.x + 150 + i * 240
		draw_rect(Rect2(lx, r.position.y + 4, 4, 26), Color(0.25, 0.25, 0.25))
		draw_rect(Rect2(lx - 14, r.position.y + 30, 32, 10), Color(0.95, 0.82, 0.42, 0.65 + 0.3 * warmth))
		draw_circle(Vector2(lx + 2, r.position.y + 52), 48.0, Color(0.96, 0.78, 0.35, 0.08 * warmth))

	var mx: float = r.position.x + 204
	var my: float = r.position.y + 62
	draw_rect(Rect2(mx, my, 132, 72), Color(0.14, 0.18, 0.24))
	if GameState.has_profession("artist"):
		draw_rect(Rect2(mx + 10, my + 34, 112, 28), Color(0.28, 0.62, 0.38))
		draw_circle(Vector2(mx + 92, my + 24), 14.0, Color(0.96, 0.80, 0.32))
	draw_rect(Rect2(mx, my, 132, 72), Color(0.45, 0.36, 0.26), false, 3.0)

	for t in range(2):
		var tx: float = r.position.x + 60 + t * 276
		var ty: float = r.position.y + 172
		draw_rect(Rect2(tx, ty, 144, 14), Color(0.48, 0.33, 0.22))
		draw_rect(Rect2(tx + 16, ty + 14, 10, 38), Color(0.32, 0.22, 0.16))
		draw_rect(Rect2(tx + 118, ty + 14, 10, 38), Color(0.32, 0.22, 0.16))
