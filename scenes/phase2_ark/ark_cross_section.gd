class_name ArkCrossSection
extends Node2D

## Corte lateral HD (1280x720) da Arca Reserva #04 em estilo PS1/PS2 Industrial Texturizado:
## - 6 salas em 2 andares com paredes reais de concreto úmido (tex_bunker_concrete),
##   casco blindado de aço rebitado (tex_riveted_rust_steel) e faixas de perigo rachadas
## - 2 poços de elevador funcionais + luzes volumétricas + aparição rara da Assombração.

const ROOMS: Dictionary = {
	"lab": {
		"name": "LABORATÓRIO",
		"rect": Rect2(56, 98, 370, 240),
		"floor_y": 322.0,
		"accent": Color(0.32, 0.90, 0.82)
	},
	"medbay": {
		"name": "ENFERMARIA",
		"rect": Rect2(455, 98, 370, 240),
		"floor_y": 322.0,
		"accent": Color(0.95, 0.40, 0.42)
	},
	"command": {
		"name": "SALA DE COMANDO",
		"rect": Rect2(854, 98, 370, 240),
		"floor_y": 322.0,
		"accent": Color(0.42, 0.98, 0.56)
	},
	"reactor": {
		"name": "REATOR NUCLEAR",
		"rect": Rect2(56, 368, 370, 240),
		"floor_y": 592.0,
		"accent": Color(0.98, 0.74, 0.24)
	},
	"cafeteria": {
		"name": "REFEITÓRIO",
		"rect": Rect2(455, 368, 370, 240),
		"floor_y": 592.0,
		"accent": Color(0.98, 0.64, 0.34)
	},
	"hydroponics": {
		"name": "ESTUFA HIDROPÔNICA",
		"rect": Rect2(854, 368, 370, 240),
		"floor_y": 592.0,
		"accent": Color(0.56, 0.94, 0.38)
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

		var badge := SkeuoUI.make_panel(Vector2(rect.position.x + 8, rect.position.y + 8), Vector2(188, 26), "crt_green", Color(0.92, 0.92, 0.92, 0.92))
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		add_child(badge)

		var lbl := Label.new()
		lbl.text = String(data["name"])
		lbl.position = Vector2(10, 3)
		lbl.size = Vector2(168, 20)
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lbl.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		lbl.add_theme_font_size_override("font_size", 12)
		lbl.add_theme_color_override("font_color", accent)
		lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.02, 0.9))
		lbl.add_theme_constant_override("outline_size", 2)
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


func _draw_room_shell(r: Rect2, wall_tint: Color, lamp_col: Color) -> void:
	# Parede de concreto úmido texturizado
	if _concrete_tex != null:
		draw_texture_rect_region(_concrete_tex, r, Rect2(0, 0, r.size.x, r.size.y), wall_tint)
	else:
		draw_rect(r, wall_tint.darkened(0.65))

	# Sombra superior de teto e rodapé industrial
	draw_rect(Rect2(r.position.x, r.position.y, r.size.x, 18), Color(0.0, 0.0, 0.0, 0.42))
	draw_rect(Rect2(r.position.x, r.position.y + r.size.y - 46, r.size.x, 30), Color(0.0, 0.0, 0.0, 0.25))

	# Piso metálico rebitado texturizado
	var fl_r := Rect2(r.position.x, r.position.y + r.size.y - 16, r.size.x, 16)
	if _steel_tex != null:
		draw_texture_rect_region(_steel_tex, fl_r, Rect2(0, 0, r.size.x, 32), Color(0.88, 0.86, 0.82))
	else:
		draw_rect(fl_r, Color(0.20, 0.22, 0.22))
	draw_line(Vector2(r.position.x, fl_r.position.y), Vector2(r.end.x, fl_r.position.y), Color(0.55, 0.52, 0.46, 0.45), 1.5)

	# Cone suave de iluminação industrial do teto
	var cx: float = r.position.x + r.size.x * 0.5
	draw_colored_polygon(
		PackedVector2Array([
			Vector2(cx - 32, r.position.y + 4),
			Vector2(cx + 32, r.position.y + 4),
			Vector2(cx + 150, r.position.y + r.size.y - 16),
			Vector2(cx - 150, r.position.y + r.size.y - 16)
		]),
		Color(lamp_col.r, lamp_col.g, lamp_col.b, 0.075)
	)
	draw_rect(Rect2(cx - 26, r.position.y + 2, 52, 5), Color(lamp_col.r, lamp_col.g, lamp_col.b, 0.72))


func _draw() -> void:
	# Rocha e concreto subterrâneo ao redor da Arca
	if _concrete_tex != null:
		draw_texture_rect_region(_concrete_tex, Rect2(0, 0, 1280, 720), Rect2(0, 0, 1280, 720), Color(0.24, 0.23, 0.22))
	else:
		draw_rect(Rect2(0, 0, 1280, 720), Color(0.055, 0.055, 0.06))

	# Casco blindado externo de aço rebitado enferrujado da Arca #04!
	var hull_r := Rect2(40, 78, 1200, 552)
	if _steel_tex != null:
		draw_texture_rect_region(_steel_tex, hull_r, Rect2(0, 0, 1200, 552), Color(0.86, 0.84, 0.80))
	else:
		draw_rect(hull_r, Color(0.15, 0.16, 0.17))
	draw_rect(hull_r, Color(0.38, 0.30, 0.22), false, 4.0)

	# Escotilha blindada superior com faixa de perigo rachada real!
	var hatch_r := Rect2(566, 56, 148, 28)
	if _steel_tex != null:
		draw_texture_rect_region(_steel_tex, hatch_r, Rect2(0, 0, 180, 48), Color(0.95, 0.92, 0.86))
	else:
		draw_rect(hatch_r, Color(0.24, 0.26, 0.27))
	if _hazard_tex != null:
		draw_texture_rect_region(_hazard_tex, Rect2(576, 65, 128, 10), Rect2(0, 0, 180, 28), Color.WHITE)
	draw_rect(hatch_r, Color(0.05, 0.05, 0.05), false, 2.0)

	# 2 poços verticais de elevador metálicos conectando os 2 andares!
	for sx: float in ELEVATOR_SHAFTS:
		draw_rect(Rect2(sx - 13.0, 84, 26, 540), Color(0.06, 0.065, 0.07))
		draw_line(Vector2(sx - 6.0, 84), Vector2(sx - 6.0, 624), Color(0.24, 0.22, 0.20), 2.0)
		draw_line(Vector2(sx + 6.0, 84), Vector2(sx + 6.0, 624), Color(0.24, 0.22, 0.20), 2.0)
		for ry in range(100, 616, 22):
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
		draw_rect(Rect2(gx - 18, gy - 118, 36, 118), Color(0.02, 0.01, 0.03, 0.92))
		draw_circle(Vector2(gx, gy - 122), 18.0, Color(0.02, 0.01, 0.03, 0.94))
		draw_circle(Vector2(gx - 6, gy - 126), 2.8, Color(0.96, 0.96, 1.0, 0.95))
		draw_circle(Vector2(gx + 6, gy - 126), 2.8, Color(0.96, 0.96, 1.0, 0.95))
		draw_rect(Rect2(gx - 4, gy - 118, 8, 22), Color(0.0, 0.0, 0.0, 0.98))

	# Molduras chanfradas e alertas de emergência nas salas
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
	# Tubos criogênicos com vidro especular e bolhas
	for i in range(3):
		var tx: float = r.position.x + 28 + i * 48
		var ty: float = r.position.y + 64
		draw_rect(Rect2(tx - 2, ty - 6, 32, 8), Color(0.24, 0.26, 0.26))
		draw_rect(Rect2(tx - 2, ty + 96, 32, 10), Color(0.24, 0.26, 0.26))
		draw_rect(Rect2(tx, ty, 28, 96), Color(0.05, 0.22, 0.25))
		draw_rect(Rect2(tx + 4, ty + 4, 5, 88), Color(0.65, 0.98, 0.94, 0.20))
		var bubble_y: float = ty + 80 - fmod(_time * (26.0 + i * 8.0), 66.0)
		draw_circle(Vector2(tx + 14, bubble_y), 3.6, Color(0.48, 0.98, 0.88, 0.85))
		draw_rect(Rect2(tx, ty, 28, 96), Color(0.38, 0.62, 0.64), false, 2.0)
	# Console mainframe aparafusado com tela CRT
	var cx: float = r.position.x + 194
	var cy: float = r.position.y + 72
	if _console_tex != null:
		draw_texture_rect_region(_console_tex, Rect2(cx, cy, 152, 104), Rect2(0, 0, 152, 104), Color(0.55, 0.60, 0.58))
	else:
		draw_rect(Rect2(cx, cy, 152, 104), Color(0.14, 0.18, 0.20))
	draw_rect(Rect2(cx, cy, 152, 104), Color(0.06, 0.07, 0.07), false, 2.5)
	draw_rect(Rect2(cx + 10, cy + 12, 78, 46), Color(0.03, 0.14, 0.09))
	draw_rect(Rect2(cx + 10, cy + 12, 78, 46), Color(0.18, 0.24, 0.22), false, 2.0)
	for b in range(5):
		var bh: float = 10.0 + 22.0 * (0.5 + 0.5 * sin(_time * 4.0 + b * 1.2))
		draw_rect(Rect2(cx + 16 + b * 13, cy + 52 - bh, 8, bh), Color(0.32, 0.96, 0.62))


func _draw_medbay_room() -> void:
	var r: Rect2 = ROOMS["medbay"]["rect"]
	_draw_room_shell(r, Color(0.62, 0.64, 0.64), Color(0.92, 0.96, 0.94))
	# Cruz vermelha industrial desgastada na parede
	var mx: float = r.position.x + 168
	var my: float = r.position.y + 48
	draw_rect(Rect2(mx + 12, my, 12, 34), Color(0.76, 0.20, 0.20))
	draw_rect(Rect2(mx, my + 11, 36, 12), Color(0.76, 0.20, 0.20))
	# Macas metálicas com sombra
	for i in range(2):
		var bx: float = r.position.x + 28 + i * 194
		var by: float = r.position.y + 160
		draw_rect(Rect2(bx + 4, by + 56, 114, 8), Color(0.0, 0.0, 0.0, 0.35))
		draw_rect(Rect2(bx, by, 122, 26), Color(0.74, 0.78, 0.78))
		draw_rect(Rect2(bx, by + 20, 122, 6), Color(0.42, 0.46, 0.48))
		draw_rect(Rect2(bx + 6, by + 26, 8, 36), Color(0.28, 0.30, 0.32))
		draw_rect(Rect2(bx + 108, by + 26, 8, 36), Color(0.28, 0.30, 0.32))
		draw_rect(Rect2(bx + 10, by - 10, 28, 12), Color(0.86, 0.88, 0.88))
	# Monitor cardíaco CRT com moldura preta
	var ecg_x: float = r.position.x + 234
	var ecg_y: float = r.position.y + 50
	draw_rect(Rect2(ecg_x - 4, ecg_y - 4, 116, 56), Color(0.09, 0.09, 0.10))
	draw_rect(Rect2(ecg_x, ecg_y, 108, 48), Color(0.03, 0.10, 0.07))
	var scan: float = fmod(_time * 60.0, 92.0)
	draw_line(Vector2(ecg_x + 8, ecg_y + 24), Vector2(ecg_x + 100, ecg_y + 24), Color(0.20, 0.55, 0.35), 2.0)
	draw_rect(Rect2(ecg_x + 8 + scan, ecg_y + 11, 4, 22), Color(0.42, 0.98, 0.56))


func _draw_command_room() -> void:
	var r: Rect2 = ROOMS["command"]["rect"]
	_draw_room_shell(r, Color(0.48, 0.56, 0.50), Color(0.44, 0.96, 0.56))
	# Parede de 3 monitores CRT militares de fósforo verde
	for i in range(3):
		var sx: float = r.position.x + 22 + i * 110
		var sy: float = r.position.y + 52
		draw_rect(Rect2(sx - 4, sy - 4, 104, 70), Color(0.09, 0.10, 0.09))
		draw_rect(Rect2(sx, sy, 96, 62), Color(0.025, 0.09, 0.045))
		draw_rect(Rect2(sx, sy, 96, 62), Color(0.24, 0.48, 0.30), false, 1.5)
		var pulse_y: float = sy + 12 + fmod(_time * 22.0 + float(i) * 14.0, 40.0)
		draw_line(Vector2(sx + 6, pulse_y), Vector2(sx + 90, pulse_y), Color(0.34, 0.98, 0.50, 0.62), 2.0)
	# Mesa tática metálica central
	draw_rect(Rect2(r.position.x + 96, r.position.y + 166, 178, 16), Color(0.26, 0.28, 0.25))
	draw_rect(Rect2(r.position.x + 96, r.position.y + 166, 178, 4), Color(0.44, 0.46, 0.42))
	draw_rect(Rect2(r.position.x + 114, r.position.y + 182, 12, 40), Color(0.16, 0.18, 0.16))
	draw_rect(Rect2(r.position.x + 244, r.position.y + 182, 12, 40), Color(0.16, 0.18, 0.16))


func _draw_reactor_room() -> void:
	var r: Rect2 = ROOMS["reactor"]["rect"]
	_draw_room_shell(r, Color(0.58, 0.50, 0.42), Color(0.98, 0.72, 0.28))
	# Faixa de perigo real rachada na base do Reator!
	if _hazard_tex != null:
		draw_texture_rect_region(_hazard_tex, Rect2(r.position.x, r.position.y + r.size.y - 24, r.size.x, 8), Rect2(0, 0, r.size.x, 26), Color.WHITE)
	var core_x: float = r.position.x + 122
	var core_y: float = r.position.y + 42
	# Tubulações blindadas laterais
	draw_rect(Rect2(r.position.x + 10, core_y + 54, 112, 22), Color(0.28, 0.26, 0.22))
	draw_rect(Rect2(r.position.x + 10, core_y + 56, 112, 5), Color(0.48, 0.45, 0.40))
	draw_rect(Rect2(core_x + 124, core_y + 54, 112, 22), Color(0.28, 0.26, 0.22))
	draw_rect(Rect2(core_x + 124, core_y + 56, 112, 5), Color(0.48, 0.45, 0.40))
	# Estrutura blindada do Núcleo com chapa rebitada
	if _steel_tex != null:
		draw_texture_rect_region(_steel_tex, Rect2(core_x, core_y, 124, 172), Rect2(0, 0, 160, 220), Color(0.92, 0.90, 0.86))
	else:
		draw_rect(Rect2(core_x, core_y, 124, 172), Color(0.20, 0.22, 0.24))
	var glow_t: float = 0.5 + 0.5 * sin(_time * (8.0 if emergency_room_id == "reactor" else 3.2))
	var core_col: Color = Color(0.98, 0.28, 0.18) if emergency_room_id == "reactor" else Color(0.26, 0.90, 0.96)
	draw_rect(Rect2(core_x + 20, core_y + 18, 84, 130), Color(0.04, 0.08, 0.10))
	draw_rect(Rect2(core_x + 22, core_y + 20, 80, 126), Color(core_col.r, core_col.g, core_col.b, 0.38 + 0.45 * glow_t))
	draw_rect(Rect2(core_x + 38, core_y + 36, 48, 94), core_col.lightened(0.28))
	draw_rect(Rect2(core_x + 20, core_y + 18, 84, 130), Color(0.14, 0.14, 0.14), false, 3.0)


func _draw_cafeteria_room() -> void:
	var r: Rect2 = ROOMS["cafeteria"]["rect"]
	var warmth: float = clampf(float(GameState.morale) / 100.0, 0.0, 1.0)
	var wall_t: Color = Color(0.46, 0.46, 0.50).lerp(Color(0.76, 0.62, 0.48), warmth)
	_draw_room_shell(r, wall_t, Color(0.98, 0.80, 0.42))
	for i in range(2):
		var lx: float = r.position.x + 100 + i * 170
		draw_rect(Rect2(lx, r.position.y + 4, 4, 24), Color(0.20, 0.20, 0.20))
		draw_rect(Rect2(lx - 14, r.position.y + 28, 32, 10), Color(0.98, 0.82, 0.44, 0.70 + 0.25 * warmth))
	# Mural comunitário pintado pelos artistas
	var mx: float = r.position.x + 124
	var my: float = r.position.y + 58
	draw_rect(Rect2(mx, my, 122, 68), Color(0.14, 0.18, 0.22))
	if GameState.has_profession("artist"):
		draw_rect(Rect2(mx + 10, my + 32, 102, 26), Color(0.28, 0.62, 0.38))
		draw_circle(Vector2(mx + 86, my + 22), 13.0, Color(0.96, 0.80, 0.32))
	draw_rect(Rect2(mx, my, 122, 68), Color(0.42, 0.32, 0.22), false, 3.0)
	for t in range(2):
		var tx: float = r.position.x + 30 + t * 184
		var ty: float = r.position.y + 172
		draw_rect(Rect2(tx, ty, 124, 14), Color(0.44, 0.30, 0.20))
		draw_rect(Rect2(tx, ty, 124, 4), Color(0.58, 0.42, 0.28))
		draw_rect(Rect2(tx + 14, ty + 14, 8, 38), Color(0.26, 0.18, 0.14))
		draw_rect(Rect2(tx + 102, ty + 14, 8, 38), Color(0.26, 0.18, 0.14))


func _draw_hydroponics_room() -> void:
	var r: Rect2 = ROOMS["hydroponics"]["rect"]
	_draw_room_shell(r, Color(0.48, 0.58, 0.48), Color(0.76, 0.46, 0.88))
	for i in range(3):
		var bx: float = r.position.x + 24 + i * 112
		draw_rect(Rect2(bx + 10, r.position.y + 44, 76, 8), Color(0.78, 0.40, 0.90, 0.88))
		draw_colored_polygon(
			PackedVector2Array([Vector2(bx + 12, r.position.y + 52), Vector2(bx + 84, r.position.y + 52), Vector2(bx + 94, r.position.y + 168), Vector2(bx + 2, r.position.y + 168)]),
			Color(0.68, 0.36, 0.84, 0.12)
		)
		draw_rect(Rect2(bx + 6, r.position.y + 168, 84, 20), Color(0.24, 0.30, 0.26))
		draw_rect(Rect2(bx + 12, r.position.y + 188, 8, 34), Color(0.16, 0.20, 0.18))
		draw_rect(Rect2(bx + 76, r.position.y + 188, 8, 34), Color(0.16, 0.20, 0.18))
		for p in range(4):
			var px: float = bx + 16 + p * 18
			var sway: float = sin(_time * 2.0 + float(p + i)) * 2.0
			draw_line(Vector2(px, r.position.y + 168), Vector2(px + sway, r.position.y + 144), Color(0.32, 0.78, 0.34), 3.0)
			draw_circle(Vector2(px + sway, r.position.y + 142), 6.5, Color(0.42, 0.90, 0.40))
