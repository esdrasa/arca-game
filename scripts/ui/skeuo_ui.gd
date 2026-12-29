class_name SkeuoUI
extends RefCounted

## Biblioteca central de UI Skeuomórfica PS1/PS2 Industrial para A ARCA:
## - Painéis de aço rebitado enferrujado, placas militares escovadas, molduras CRT aparafusadas
## - Botões físicos chanfrados em 9-slice (Normal / Hover / Pressed / Disabled)
## - Teclas industriais desgastadas (keycaps estilo terminal nuclear)
## - Progresso analógico, LEDs tipo joia, botões giratórios e faixas de alerta rachadas.

const UI_DIR: String = "res://assets/textures/ui/"

static var _tex_cache: Dictionary = {}


static func tex(file_name: String) -> Texture2D:
	if _tex_cache.has(file_name):
		return _tex_cache[file_name] as Texture2D
	var full: String = UI_DIR + file_name
	if ResourceLoader.exists(full):
		var t := load(full) as Texture2D
		_tex_cache[file_name] = t
		return t
	return null


static func make_9slice(file_name: String, margin: float = 16.0, content_pad: float = 8.0, modulate: Color = Color.WHITE) -> StyleBox:
	var t := tex(file_name)
	if t == null:
		var fb := StyleBoxFlat.new()
		fb.bg_color = Color(0.10, 0.11, 0.10)
		fb.border_color = Color(0.38, 0.28, 0.20)
		fb.set_border_width_all(2)
		return fb
	var sb := StyleBoxTexture.new()
	sb.texture = t
	sb.texture_margin_left = margin
	sb.texture_margin_right = margin
	sb.texture_margin_top = margin
	sb.texture_margin_bottom = margin
	sb.content_margin_left = content_pad
	sb.content_margin_right = content_pad
	sb.content_margin_top = content_pad
	sb.content_margin_bottom = content_pad
	sb.modulate_color = modulate
	sb.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
	sb.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
	return sb


static func make_panel(pos: Vector2, sz: Vector2, kind: String = "riveted", modulate: Color = Color.WHITE) -> Panel:
	## kind: "riveted" | "console" | "crt_green" | "crt_amber"
	var p := Panel.new()
	p.position = pos
	p.size = sz
	var file_map: Dictionary = {
		"riveted": ["panel_riveted.png", 20.0, 10.0],
		"console": ["panel_console.png", 18.0, 10.0],
		"crt_green": ["panel_crt_green.png", 18.0, 10.0],
		"crt_amber": ["panel_crt_amber.png", 18.0, 10.0]
	}
	var spec: Array = file_map.get(kind, ["panel_riveted.png", 20.0, 10.0])
	p.add_theme_stylebox_override("panel", make_9slice(String(spec[0]), float(spec[1]), float(spec[2]), modulate))
	return p


static func style_button(btn: Button, variant: String = "steel", txt_col: Color = Color(0.95, 0.97, 0.94), font_sz: int = 15) -> void:
	## variant: "steel" | "green" | "red" | "amber" | "keycap" | "keycap_amber"
	btn.add_theme_font_size_override("font_size", font_sz)

	if variant == "keycap" or variant == "keycap_amber":
		btn.add_theme_color_override("font_color", Color(0.05, 0.05, 0.05))
		btn.add_theme_color_override("font_hover_color", Color(0.02, 0.02, 0.02))
		btn.add_theme_color_override("font_pressed_color", Color(0.02, 0.02, 0.02))
		btn.add_theme_color_override("font_disabled_color", Color(0.25, 0.25, 0.24, 0.85))
		btn.add_theme_color_override("font_outline_color", Color(1.0, 1.0, 0.96, 0.40))
		btn.add_theme_constant_override("outline_size", 1)
		var base_f: String = "keycap_amber.png" if variant == "keycap_amber" else "keycap_normal.png"
		var n_sb := make_9slice(base_f, 12.0, 4.0, Color.WHITE)
		var h_sb := make_9slice(base_f, 12.0, 4.0, Color(1.10, 1.10, 1.08))
		var p_sb := make_9slice(base_f, 12.0, 4.0, Color(0.80, 0.80, 0.78))
		var d_sb := make_9slice(base_f, 12.0, 4.0, Color(0.68, 0.68, 0.66))
		btn.add_theme_stylebox_override("normal", n_sb)
		btn.add_theme_stylebox_override("hover", h_sb)
		btn.add_theme_stylebox_override("pressed", p_sb)
		btn.add_theme_stylebox_override("disabled", d_sb)
		btn.add_theme_stylebox_override("focus", h_sb)
		return

	# Alto contraste: texto claro e limpo sobre face metálica escura anodizada!
	var bright_txt: Color = txt_col.lerp(Color(0.98, 0.99, 0.97), 0.42)
	btn.add_theme_color_override("font_color", bright_txt)
	btn.add_theme_color_override("font_hover_color", Color(1.0, 1.0, 0.98))
	btn.add_theme_color_override("font_pressed_color", bright_txt.darkened(0.10))
	btn.add_theme_color_override("font_disabled_color", Color(0.58, 0.60, 0.58, 0.86))
	btn.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.02, 0.95))
	btn.add_theme_constant_override("outline_size", 2)

	var prefix: String = "btn_" + variant
	var n_file: String = prefix + "_normal.png"
	var h_file: String = prefix + "_hover.png"
	var p_file: String = prefix + "_pressed.png"
	var d_file: String = "btn_steel_disabled.png"

	var normal := make_9slice(n_file, 9.0, 5.0)
	var hover := make_9slice(h_file, 9.0, 5.0)
	var pressed := make_9slice(p_file, 9.0, 5.0)
	var disabled := make_9slice(d_file, 9.0, 5.0)
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("disabled", disabled)
	btn.add_theme_stylebox_override("focus", hover)


static func make_button(txt: String, pos: Vector2, sz: Vector2, variant: String = "steel", txt_col: Color = Color(0.92, 0.94, 0.88), font_sz: int = 15) -> Button:
	var btn := Button.new()
	btn.text = txt
	btn.position = pos
	btn.custom_minimum_size = sz
	btn.size = sz
	style_button(btn, variant, txt_col, font_sz)
	return btn


static func style_progress_bar(bar: ProgressBar, fill_col: Color, track_col: Color = Color(0.05, 0.06, 0.055)) -> void:
	var bg := StyleBoxFlat.new()
	bg.bg_color = track_col
	bg.border_color = Color(0.28, 0.24, 0.19)
	bg.set_border_width_all(2)
	bg.shadow_color = Color(0.0, 0.0, 0.0, 0.55)
	bg.shadow_size = 2
	var fill := StyleBoxFlat.new()
	fill.bg_color = fill_col
	fill.border_color = fill_col.lightened(0.35)
	fill.border_width_top = 2
	fill.border_width_bottom = 2
	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fill)


static func make_hazard_strip(pos: Vector2, sz: Vector2, alpha: float = 0.92) -> TextureRect:
	var tr := TextureRect.new()
	tr.position = pos
	tr.size = sz
	tr.texture = tex("tex_hazard_grunge.png")
	tr.stretch_mode = TextureRect.STRETCH_TILE
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.modulate = Color(0.88, 0.86, 0.80, alpha)
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return tr
