class_name ArkCrossSection
extends Node2D

## Corte lateral Fullscreen Mobile (720x1560) da Arca Reserva #04 em estilo PS1/PS2 Industrial Texturizado:
## - 6 salas altas (316x356) em 3 andares x 2 colunas + poço central de elevador + Assombração!

const ROOMS: Dictionary = {
	"lab": {
		"name": "LABORATÓRIO",
		"rect": Rect2(26, 172, 316, 356),
		"floor_y": 512.0,
		"accent": Color(0.32, 0.90, 0.82)
	},
	"medbay": {
		"name": "ENFERMARIA",
		"rect": Rect2(378, 172, 316, 356),
		"floor_y": 512.0,
		"accent": Color(0.95, 0.40, 0.42)
	},
	"command": {
		"name": "SALA DE COMANDO",
		"rect": Rect2(26, 548, 316, 356),
		"floor_y": 888.0,
		"accent": Color(0.42, 0.98, 0.56)
	},
	"reactor": {
		"name": "REATOR NUCLEAR",
		"rect": Rect2(378, 548, 316, 356),
		"floor_y": 888.0,
		"accent": Color(0.98, 0.74, 0.24)
	},
	"cafeteria": {
		"name": "REFEITÓRIO",
		"rect": Rect2(26, 924, 316, 356),
		"floor_y": 1264.0,
		"accent": Color(0.98, 0.64, 0.34)
	},
	"hydroponics": {
		"name": "ESTUFA HIDROPÔNICA",
		"rect": Rect2(378, 924, 316, 356),
		"floor_y": 1264.0,
		"accent": Color(0.56, 0.94, 0.38)
	}
}

const ELEVATOR_SHAFTS: Array[float] = [360.0]

var emergency_room_id: String = ""
var highlighted_room_id: String = ""
var haunted_room_id: String = ""
var _time: float = 0.0
var _ghost_timer: float = 3.2
var _ghost_visible_time: float = 0.0
var _rng := RandomNumberGenerator.new()

var _concrete_tex: Texture2D
var _steel_tex: Texture2D
var _hazard_tex: Texture2D
var _console_tex: Texture2D


func _ready() -> void:
	_rng.randomize()
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_concrete_tex = SkeuoUI.tex("tex_bunker_concrete.png")
	_steel_tex = SkeuoUI.tex("tex_riveted_rust_steel.png")
	_hazard_tex = SkeuoUI.tex("tex_hazard_grunge.png")
	_console_tex = SkeuoUI.tex("tex_brushed_console_metal.png")
	_create_room_labels()


func _create_room_labels() -> void:
	for room_id: String in ROOMS.keys():
		var data: Dictionary = ROOMS[room_id]
		var rect: Rect2 = data["rect"]
		var accent: Color = data["accent"]

		var badge := SkeuoUI.make_panel(Vector2(rect.position.x + 8, rect.position.y + 8), Vector2(210, 30), "crt_green", Color(0.92, 0.92, 0.92, 0.94))
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		add_child(badge)

		var lbl := Label.new()
		lbl.text = String(data["name"])
		lbl.position = Vector2(10, 4)
		lbl.size = Vector2(190, 22)
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lbl.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		lbl.add_theme_font_size_override("font_size", 14)
		lbl.add_theme_color_override("font_color", accent)
		lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.02, 0.9))
		lbl.add_theme_constant_override("outline_size", 2)
		badge.add_child(lbl)


func _process(delta: float) -> void:
	_time += delta
	# A Assombração NÃO fica mais pairando constantemente nas salas antes do Ciclo 10!
	# Só dá um brevíssimo vislumbre fantasmagórico raro quando ativa no pós-Ciclo 10.
	if GameState.current_cycle >= 10 and GameState.haunting_active and not GameState.haunting_pacified:
		if _ghost_visible_time > 0.0:
			_ghost_visible_time -= delta
			if _ghost_visible_time <= 0.0:
				haunted_room_id = ""
		else:
			_ghost_timer -= delta
			if _ghost_timer <= 0.0:
				var keys: Array = ROOMS.keys()
				haunted_room_id = String(keys[_rng.randi_range(0, keys.size() - 1)])
				_ghost_visible_time = _rng.randf_range(0.55, 0.95)
				_ghost_timer = _rng.randf_range(6.5, 11.0)
				AudioManager.play_ghost_whisper()
	else:
		haunted_room_id = ""

	queue_redraw()


func get_room_center(room_id: String) -> Vector2:
	if not ROOMS.has(room_id):
		return Vector2(360, 780)
	var rect: Rect2 = ROOMS[room_id]["rect"]
	return rect.position + rect.size * 0.5


func get_room_floor_y(room_id: String) -> float:
	if not ROOMS.has(room_id):
		return 1264.0
	return float(ROOMS[room_id]["floor_y"])


func get_room_walk_bounds(room_id: String) -> Vector2:
	var rect: Rect2 = ROOMS[room_id]["rect"]
	return Vector2(rect.position.x + 34.0, rect.position.x + rect.size.x - 34.0)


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


func _draw_room_shell(r: Rect2, wall_tint: Color, lamp_col: Color) -> void:
	if _concrete_tex != null:
		draw_texture_rect_region(_concrete_tex, r, Rect2(0, 0, r.size.x, r.size.y), wall_tint)
	else:
		draw_rect(r, wall_tint.darkened(0.65))

	draw_rect(Rect2(r.position.x, r.position.y, r.size.x, 18), Color(0.0, 0.0, 0.0, 0.42))
	draw_rect(Rect2(r.position.x, r.position.y + r.size.y - 46, r.size.x, 30), Color(0.0, 0.0, 0.0, 0.25))

	var fl_r := Rect2(r.position.x, r.position.y + r.size.y - 16, r.size.x, 16)
	if _steel_tex != null:
		draw_texture_rect_region(_steel_tex, fl_r, Rect2(0, 0, r.size.x, 32), Color(0.88, 0.86, 0.82))
	else:
		draw_rect(fl_r, Color(0.20, 0.22, 0.22))
	draw_line(Vector2(r.position.x, fl_r.position.y), Vector2(r.end.x, fl_r.position.y), Color(0.55, 0.52, 0.46, 0.45), 1.5)

	var cx: float = r.position.x + r.size.x * 0.5
	draw_colored_polygon(
		PackedVector2Array([
			Vector2(cx - 30, r.position.y + 4),
			Vector2(cx + 30, r.position.y + 4),
			Vector2(cx + 135, r.position.y + r.size.y - 16),
			Vector2(cx - 135, r.position.y + r.size.y - 16)
		]),
		Color(lamp_col.r, lamp_col.g, lamp_col.b, 0.075)
	)
	draw_rect(Rect2(cx - 24, r.position.y + 2, 48, 5), Color(lamp_col.r, lamp_col.g, lamp_col.b, 0.72))


func _draw() -> void:
	if _concrete_tex != null:
		draw_texture_rect_region(_concrete_tex, Rect2(0, 0, 720, 1560), Rect2(0, 0, 720, 1560), Color(0.24, 0.23, 0.22))
	else:
		draw_rect(Rect2(0, 0, 720, 1560), Color(0.055, 0.055, 0.06))

	var hull_r := Rect2(14, 154, 692, 1146)
	if _steel_tex != null:
		draw_texture_rect_region(_steel_tex, hull_r, Rect2(0, 0, 692, 1146), Color(0.86, 0.84, 0.80))
	else:
		draw_rect(hull_r, Color(0.15, 0.16, 0.17))
	draw_rect(hull_r, Color(0.38, 0.30, 0.22), false, 4.0)

	var hatch_r := Rect2(288, 128, 144, 30)
	if _steel_tex != null:
		draw_texture_rect_region(_steel_tex, hatch_r, Rect2(0, 0, 180, 48), Color(0.95, 0.92, 0.86))
	else:
		draw_rect(hatch_r, Color(0.24, 0.26, 0.27))
	if _hazard_tex != null:
		draw_texture_rect_region(_hazard_tex, Rect2(296, 138, 128, 10), Rect2(0, 0, 180, 28), Color.WHITE)
	draw_rect(hatch_r, Color(0.05, 0.05, 0.05), false, 2.0)

	for sx: float in ELEVATOR_SHAFTS:
		draw_rect(Rect2(sx - 13.0, 160, 26, 1134), Color(0.06, 0.065, 0.07))
		draw_line(Vector2(sx - 6.0, 160), Vector2(sx - 6.0, 1294), Color(0.24, 0.22, 0.20), 2.0)
		draw_line(Vector2(sx + 6.0, 160), Vector2(sx + 6.0, 1294), Color(0.24, 0.22, 0.20), 2.0)
		for ry in range(174, 1284, 24):
			draw_rect(Rect2(sx - 9.0, ry, 18, 4), Color(0.32, 0.28, 0.24))

	_draw_lab_room()
	_draw_medbay_room()
	_draw_command_room()
	_draw_reactor_room()
	_draw_cafeteria_room()
	_draw_hydroponics_room()

	# Assombração rara espreitando no escuro
	if haunted_room_id != "" and ROOMS.has(haunted_room_id):
		var hr: Rect2 = ROOMS[haunted_room_id]["rect"]
		draw_rect(hr, Color(0.02, 0.01, 0.04, 0.62 + 0.18 * sin(_time * 24.0)))
		var gx: float = hr.position.x + hr.size.x - 52.0 + sin(_time * 18.0) * 3.0
		var gy: float = hr.position.y + hr.size.y - 16.0
		draw_rect(Rect2(gx - 20, gy - 140, 40, 140), Color(0.02, 0.01, 0.03, 0.92))
		draw_circle(Vector2(gx, gy - 144), 20.0, Color(0.02, 0.01, 0.03, 0.94))
		draw_circle(Vector2(gx - 7, gy - 148), 3.2, Color(0.96, 0.96, 1.0, 0.95))
		draw_circle(Vector2(gx + 7, gy - 148), 3.2, Color(0.96, 0.96, 1.0, 0.95))
		draw_rect(Rect2(gx - 5, gy - 138, 10, 26), Color(0.0, 0.0, 0.0, 0.98))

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
			draw_rect(rect, Color(0.10, 0.09, 0.08), false, 3.0)
			draw_rect(Rect2(rect.position + Vector2(2, 2), rect.size - Vector2(4, 4)), Color(0.32, 0.30, 0.26, 0.55), false, 1.0)


func _draw_lab_room() -> void:
	var r: Rect2 = ROOMS["lab"]["rect"]
	_draw_room_shell(r, Color(0.46, 0.64, 0.66), Color(0.45, 0.96, 0.90))
	for i in range(3):
		var tx: float = r.position.x + 18 + i * 42
		var ty: float = r.position.y + 92
		draw_rect(Rect2(tx - 2, ty - 6, 30, 8), Color(0.24, 0.26, 0.26))
		draw_rect(Rect2(tx - 2, ty + 136, 30, 10), Color(0.24, 0.26, 0.26))
		draw_rect(Rect2(tx, ty, 26, 136), Color(0.05, 0.22, 0.25))
		draw_rect(Rect2(tx + 4, ty + 4, 5, 128), Color(0.65, 0.98, 0.94, 0.20))
		var bubble_y: float = ty + 118 - fmod(_time * (26.0 + i * 8.0), 102.0)
		draw_circle(Vector2(tx + 13, bubble_y), 3.6, Color(0.48, 0.98, 0.88, 0.85))
		draw_rect(Rect2(tx, ty, 26, 136), Color(0.38, 0.62, 0.64), false, 2.0)
	var cx: float = r.position.x + 150
	var cy: float = r.position.y + 118
	if _console_tex != null:
		draw_texture_rect_region(_console_tex, Rect2(cx, cy, 148, 132), Rect2(0, 0, 148, 132), Color(0.55, 0.60, 0.58))
	else:
		draw_rect(Rect2(cx, cy, 148, 132), Color(0.14, 0.18, 0.20))
	draw_rect(Rect2(cx, cy, 148, 132), Color(0.06, 0.07, 0.07), false, 2.5)
	draw_rect(Rect2(cx + 10, cy + 16, 78, 56), Color(0.03, 0.14, 0.09))
	draw_rect(Rect2(cx + 10, cy + 16, 78, 56), Color(0.18, 0.24, 0.22), false, 2.0)
	for b in range(5):
		var bh: float = 12.0 + 26.0 * (0.5 + 0.5 * sin(_time * 4.0 + b * 1.2))
		draw_rect(Rect2(cx + 16 + b * 13, cy + 66 - bh, 8, bh), Color(0.32, 0.96, 0.62))


func _draw_medbay_room() -> void:
	var r: Rect2 = ROOMS["medbay"]["rect"]
	_draw_room_shell(r, Color(0.62, 0.64, 0.64), Color(0.92, 0.96, 0.94))
	var mx: float = r.position.x + 132
	var my: float = r.position.y + 66
	draw_rect(Rect2(mx + 12, my, 12, 34), Color(0.76, 0.20, 0.20))
	draw_rect(Rect2(mx, my + 11, 36, 12), Color(0.76, 0.20, 0.20))
	for i in range(2):
		var bx: float = r.position.x + 20 + i * 158
		var by: float = r.position.y + 272
		draw_rect(Rect2(bx + 4, by + 62, 110, 8), Color(0.0, 0.0, 0.0, 0.35))
		draw_rect(Rect2(bx, by, 118, 26), Color(0.74, 0.78, 0.78))
		draw_rect(Rect2(bx, by + 20, 118, 6), Color(0.42, 0.46, 0.48))
		draw_rect(Rect2(bx + 6, by + 26, 8, 42), Color(0.28, 0.30, 0.32))
		draw_rect(Rect2(bx + 104, by + 26, 8, 42), Color(0.28, 0.30, 0.32))
		draw_rect(Rect2(bx + 10, by - 10, 28, 12), Color(0.86, 0.88, 0.88))
	var ecg_x: float = r.position.x + 194
	var ecg_y: float = r.position.y + 64
	draw_rect(Rect2(ecg_x - 4, ecg_y - 4, 108, 56), Color(0.09, 0.09, 0.10))
	draw_rect(Rect2(ecg_x, ecg_y, 100, 48), Color(0.03, 0.10, 0.07))
	var scan: float = fmod(_time * 60.0, 84.0)
	draw_line(Vector2(ecg_x + 8, ecg_y + 24), Vector2(ecg_x + 92, ecg_y + 24), Color(0.20, 0.55, 0.35), 2.0)
	draw_rect(Rect2(ecg_x + 8 + scan, ecg_y + 11, 4, 22), Color(0.42, 0.98, 0.56))


func _draw_command_room() -> void:
	var r: Rect2 = ROOMS["command"]["rect"]
	_draw_room_shell(r, Color(0.48, 0.56, 0.50), Color(0.44, 0.96, 0.56))
	for i in range(3):
		var sx: float = r.position.x + 18 + i * 96
		var sy: float = r.position.y + 74
		draw_rect(Rect2(sx - 4, sy - 4, 92, 74), Color(0.09, 0.10, 0.09))
		draw_rect(Rect2(sx, sy, 84, 66), Color(0.025, 0.09, 0.045))
		draw_rect(Rect2(sx, sy, 84, 66), Color(0.24, 0.48, 0.30), false, 1.5)
		var pulse_y: float = sy + 12 + fmod(_time * 22.0 + float(i) * 14.0, 44.0)
		draw_line(Vector2(sx + 6, pulse_y), Vector2(sx + 78, pulse_y), Color(0.34, 0.98, 0.50, 0.62), 2.0)
	draw_rect(Rect2(r.position.x + 76, r.position.y + 274, 164, 16), Color(0.26, 0.28, 0.25))
	draw_rect(Rect2(r.position.x + 76, r.position.y + 274, 164, 4), Color(0.44, 0.46, 0.42))
	draw_rect(Rect2(r.position.x + 92, r.position.y + 290, 12, 50), Color(0.16, 0.18, 0.16))
	draw_rect(Rect2(r.position.x + 212, r.position.y + 290, 12, 50), Color(0.16, 0.18, 0.16))


func _draw_reactor_room() -> void:
	var r: Rect2 = ROOMS["reactor"]["rect"]
	_draw_room_shell(r, Color(0.58, 0.50, 0.42), Color(0.98, 0.72, 0.28))
	if _hazard_tex != null:
		draw_texture_rect_region(_hazard_tex, Rect2(r.position.x, r.position.y + r.size.y - 24, r.size.x, 8), Rect2(0, 0, r.size.x, 26), Color.WHITE)
	var core_x: float = r.position.x + 100
	var core_y: float = r.position.y + 78
	draw_rect(Rect2(r.position.x + 8, core_y + 84, 92, 24), Color(0.28, 0.26, 0.22))
	draw_rect(Rect2(r.position.x + 8, core_y + 86, 92, 5), Color(0.48, 0.45, 0.40))
	draw_rect(Rect2(core_x + 116, core_y + 84, 92, 24), Color(0.28, 0.26, 0.22))
	draw_rect(Rect2(core_x + 116, core_y + 86, 92, 5), Color(0.48, 0.45, 0.40))
	if _steel_tex != null:
		draw_texture_rect_region(_steel_tex, Rect2(core_x, core_y, 116, 232), Rect2(0, 0, 160, 240), Color(0.92, 0.90, 0.86))
	else:
		draw_rect(Rect2(core_x, core_y, 116, 232), Color(0.20, 0.22, 0.24))
	var glow_t: float = 0.5 + 0.5 * sin(_time * (8.0 if emergency_room_id == "reactor" else 3.2))
	var core_col: Color = Color(0.98, 0.28, 0.18) if emergency_room_id == "reactor" else Color(0.26, 0.90, 0.96)
	draw_rect(Rect2(core_x + 18, core_y + 22, 80, 184), Color(0.04, 0.08, 0.10))
	draw_rect(Rect2(core_x + 20, core_y + 24, 76, 180), Color(core_col.r, core_col.g, core_col.b, 0.38 + 0.45 * glow_t))
	draw_rect(Rect2(core_x + 34, core_y + 44, 48, 140), core_col.lightened(0.28))
	draw_rect(Rect2(core_x + 18, core_y + 22, 80, 184), Color(0.14, 0.14, 0.14), false, 3.0)


func _draw_cafeteria_room() -> void:
	var r: Rect2 = ROOMS["cafeteria"]["rect"]
	var warmth: float = clampf(float(GameState.morale) / 100.0, 0.0, 1.0)
	var wall_t: Color = Color(0.46, 0.46, 0.50).lerp(Color(0.76, 0.62, 0.48), warmth)
	_draw_room_shell(r, wall_t, Color(0.98, 0.80, 0.42))
	for i in range(2):
		var lx: float = r.position.x + 82 + i * 152
		draw_rect(Rect2(lx, r.position.y + 4, 4, 28), Color(0.20, 0.20, 0.20))
		draw_rect(Rect2(lx - 14, r.position.y + 32, 32, 10), Color(0.98, 0.82, 0.44, 0.70 + 0.25 * warmth))
	var mx: float = r.position.x + 98
	var my: float = r.position.y + 78
	draw_rect(Rect2(mx, my, 120, 74), Color(0.14, 0.18, 0.22))
	if GameState.has_profession("artist"):
		draw_rect(Rect2(mx + 10, my + 36, 100, 28), Color(0.28, 0.62, 0.38))
		draw_circle(Vector2(mx + 84, my + 24), 14.0, Color(0.96, 0.80, 0.32))
	draw_rect(Rect2(mx, my, 120, 74), Color(0.42, 0.32, 0.22), false, 3.0)
	for t in range(2):
		var tx: float = r.position.x + 22 + t * 152
		var ty: float = r.position.y + 280
		draw_rect(Rect2(tx, ty, 120, 14), Color(0.44, 0.30, 0.20))
		draw_rect(Rect2(tx, ty, 120, 4), Color(0.58, 0.42, 0.28))
		draw_rect(Rect2(tx + 12, ty + 14, 8, 46), Color(0.26, 0.18, 0.14))
		draw_rect(Rect2(tx + 100, ty + 14, 8, 46), Color(0.26, 0.18, 0.14))


func _draw_hydroponics_room() -> void:
	var r: Rect2 = ROOMS["hydroponics"]["rect"]
	_draw_room_shell(r, Color(0.48, 0.58, 0.48), Color(0.76, 0.46, 0.88))
	for i in range(3):
		var bx: float = r.position.x + 16 + i * 96
		draw_rect(Rect2(bx + 8, r.position.y + 68, 70, 8), Color(0.78, 0.40, 0.90, 0.88))
		draw_colored_polygon(
			PackedVector2Array([Vector2(bx + 10, r.position.y + 76), Vector2(bx + 76, r.position.y + 76), Vector2(bx + 84, r.position.y + 276), Vector2(bx + 2, r.position.y + 276)]),
			Color(0.68, 0.36, 0.84, 0.12)
		)
		draw_rect(Rect2(bx + 4, r.position.y + 276, 78, 20), Color(0.24, 0.30, 0.26))
		draw_rect(Rect2(bx + 10, r.position.y + 296, 8, 44), Color(0.16, 0.20, 0.18))
		draw_rect(Rect2(bx + 68, r.position.y + 296, 8, 44), Color(0.16, 0.20, 0.18))
		for p in range(3):
			var px: float = bx + 18 + p * 24
			var sway: float = sin(_time * 2.0 + float(p + i)) * 2.0
			draw_line(Vector2(px, r.position.y + 276), Vector2(px + sway, r.position.y + 244), Color(0.32, 0.78, 0.34), 3.0)
			draw_circle(Vector2(px + sway, r.position.y + 242), 7.5, Color(0.42, 0.90, 0.40))
