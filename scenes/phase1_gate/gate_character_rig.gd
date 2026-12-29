class_name GateCharacterRig
extends Node2D

## Personagem PS1/PS2 foto-texturizado de corpo inteiro com recorte limpo em PNG,
## animação de caminhada/respiração/tosse/tremor por shader e sintomas visuais
## inspecionáveis estilo "Quarantine Zone" no rosto, olhos, pescoço e peito!

enum RigMode { WALKING, WAITING, BOARDING, REJECTED_GLASS }

const CHAR_SHADER_PATH: String = "res://shaders/ps2_character_anim.gdshader"
const CHAR_DIR: String = "res://assets/textures/chars/"

const FEMALE_NAMES: Array[String] = [
	"Helena", "Clara", "Beatriz", "Klara", "Nina", "Camila", "Marta", "Lívia",
	"Paula", "Amanda", "Heloísa", "Isabel", "Luana", "Renata", "Patrícia",
	"Vanessa", "Tatiane", "Aline", "Eliane", "Natália", "Bianca", "Sofia"
]

const FEMALE_POOL: Array[String] = [
	"char_scientist_f.png",
	"char_medic_f.png",
	"char_beatriz_f.png",
	"char_marta_elder_f.png",
	"char_nina_cyber_f.png",
	"char_camila_bio_f.png",
	"char_civilian_f.png"
]

const MALE_POOL: Array[String] = [
	"char_tech_m.png",
	"char_artist_m.png",
	"char_civilian_m_beanie.png",
	"char_engineer_m.png",
	"char_engineer_hardhat_m.png",
	"char_hazmat_m.png",
	"char_doctor_m.png",
	"char_politician_m.png",
	"char_daniel_leader_m.png",
	"char_diplomat_m.png",
	"char_security_m.png",
	"char_soldier_m.png"
]

const ICONIC_SPRITE_MAP: Dictionary = {
	"helena": "char_scientist_f.png",
	"elena_q": "char_scientist_f.png",
	"clara": "char_medic_f.png",
	"enf_paula": "char_medic_f.png",
	"beatriz": "char_beatriz_f.png",
	"psi_amanda": "char_beatriz_f.png",
	"marta": "char_marta_elder_f.png",
	"nina": "char_nina_cyber_f.png",
	"klara": "char_nina_cyber_f.png",
	"rad_isabel": "char_nina_cyber_f.png",
	"camila": "char_camila_bio_f.png",
	"arq_heloisa": "char_camila_bio_f.png",
	"thiago": "char_tech_m.png",
	"dev_caio": "char_tech_m.png",
	"mateus": "char_artist_m.png",
	"coz_davi": "char_artist_m.png",
	"breno": "char_civilian_m_beanie.png",
	"bio_tomas": "char_civilian_m_beanie.png",
	"lucas": "char_engineer_m.png",
	"mec_jorge": "char_engineer_m.png",
	"rafael": "char_engineer_hardhat_m.png",
	"jonas": "char_hazmat_m.png",
	"henrique": "char_doctor_m.png",
	"padre_miguel": "char_doctor_m.png",
	"artur": "char_politician_m.png",
	"osvaldo": "char_politician_m.png",
	"daniel": "char_daniel_leader_m.png",
	"dip_eduardo": "char_diplomat_m.png",
	"viktor": "char_security_m.png",
	"sgt_renato": "char_security_m.png",
	"des_bruno": "char_soldier_m.png"
}

var resident: ResidentData
var mode: RigMode = RigMode.WAITING
var silhouette_mix: float = 0.0
var light_flicker: float = 1.0
var is_talking: bool = false

var _time: float = 0.0
var _walk_phase: float = 0.0
var _walk_blend: float = 0.0
var _cough_phase: float = 0.0
var _is_pair_sprite: bool = false
var _last_sprite_file: String = ""

var _sprite: Sprite2D
var _shader_mat: ShaderMaterial
static var _tex_cache: Dictionary = {}


func _ready() -> void:
	_sprite = Sprite2D.new()
	_sprite.centered = true
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	if ResourceLoader.exists(CHAR_SHADER_PATH):
		var sh := load(CHAR_SHADER_PATH) as Shader
		if sh != null:
			_shader_mat = ShaderMaterial.new()
			_shader_mat.shader = sh
			_sprite.material = _shader_mat
	add_child(_sprite)
	if resident != null:
		_apply_resident_visuals()


func set_resident(r: ResidentData) -> void:
	resident = r
	_cough_phase = 0.0
	_walk_phase = 0.0
	if _sprite != null:
		_apply_resident_visuals()
	queue_redraw()


func _load_char_tex(file_name: String) -> Texture2D:
	if _tex_cache.has(file_name):
		return _tex_cache[file_name] as Texture2D
	var full: String = CHAR_DIR + file_name
	if ResourceLoader.exists(full):
		var t := load(full) as Texture2D
		_tex_cache[file_name] = t
		return t
	return null


func _is_female_resident(r: ResidentData) -> bool:
	for fn: String in FEMALE_NAMES:
		if r.display_name.contains(fn):
			return true
	return false


func _pick_sprite_file(r: ResidentData) -> String:
	if r.is_pair:
		return "char_father_child.png"
	if ICONIC_SPRITE_MAP.has(r.id):
		var chosen: String = String(ICONIC_SPRITE_MAP[r.id])
		if chosen != _last_sprite_file:
			return chosen

	var fem: bool = _is_female_resident(r)
	var pool: Array[String] = FEMALE_POOL if fem else MALE_POOL
	var start_idx: int = absi(r.id.hash() + r.display_name.hash()) % pool.size()
	var pick: String = pool[start_idx]
	if pick == _last_sprite_file:
		pick = pool[(start_idx + 1) % pool.size()]
	return pick


func _apply_resident_visuals() -> void:
	if resident == null:
		_sprite.texture = null
		return
	var file_name: String = _pick_sprite_file(resident)
	_last_sprite_file = file_name
	_is_pair_sprite = (file_name == "char_father_child.png")
	var tex := _load_char_tex(file_name)
	_sprite.texture = tex
	if tex != null:
		var ts: Vector2 = tex.get_size()
		# Leve variação natural de estatura por personagem (342..362 px)
		var h_var: float = 0.97 + float(absi(resident.id.hash()) % 7) * 0.01
		var target_h: float = 352.0 * h_var
		var sc: float = target_h / maxf(ts.y, 1.0)
		_sprite.scale = Vector2(sc, sc)
		_sprite.position = Vector2(0.0, -target_h * 0.49)

	if _shader_mat != null:
		_shader_mat.set_shader_parameter("is_pair_sprite", 1.0 if _is_pair_sprite else 0.0)
		_shader_mat.set_shader_parameter("sick_green", 1.0 if _has_sign("green_tint") else 0.0)
		var is_proc: bool = resident.id.begins_with("civ_")
		var tint_col: Color = resident.suit_color.lightened(0.35)
		_shader_mat.set_shader_parameter("coat_tint", Vector3(tint_col.r, tint_col.g, tint_col.b))
		_shader_mat.set_shader_parameter("coat_tint_mix", 0.30 if is_proc else 0.06)


func _has_sign(sign_name: String) -> bool:
	return resident != null and resident.visual_signs.has(sign_name)


func _process(delta: float) -> void:
	_time += delta
	var walking: bool = (mode == RigMode.WALKING or mode == RigMode.BOARDING)
	_walk_blend = lerpf(_walk_blend, 1.0 if walking else 0.0, clampf(delta * 9.0, 0.0, 1.0))
	if _walk_blend > 0.01:
		_walk_phase += delta * 10.2

	var cough_amt: float = 0.0
	if resident != null and (resident.visual_signs.has("mouth_bleed") or resident.has_trait("contaminated")):
		_cough_phase = fmod(_time, 4.4)
		if mode == RigMode.WAITING and _cough_phase > 3.6 and _cough_phase < 4.25:
			cough_amt = sin(((_cough_phase - 3.6) / 0.65) * PI)
	else:
		_cough_phase = 0.0

	if _sprite != null and _sprite.texture != null:
		var target_h: float = 352.0
		var step_bob: float = absf(sin(_walk_phase)) * -6.5 * _walk_blend
		var talk_bob: float = sin(_time * 13.0) * 1.4 if is_talking else 0.0
		var slam_x: float = sin(_time * 26.0) * 3.5 if mode == RigMode.REJECTED_GLASS else 0.0
		var slam_y: float = cos(_time * 22.0) * 2.0 if mode == RigMode.REJECTED_GLASS else 0.0
		_sprite.position = Vector2(slam_x, -target_h * 0.49 + step_bob + talk_bob + slam_y)
		_sprite.rotation = sin(_walk_phase) * 0.022 * _walk_blend

	if _shader_mat != null:
		_shader_mat.set_shader_parameter("walk_amount", _walk_blend)
		_shader_mat.set_shader_parameter("walk_phase", _walk_phase)
		_shader_mat.set_shader_parameter("breath_phase", _time * 2.3)
		_shader_mat.set_shader_parameter("tremor_amount", 1.0 if _has_sign("tremor") else 0.0)
		_shader_mat.set_shader_parameter("cough_amount", cough_amt)
		_shader_mat.set_shader_parameter("silhouette_mix", silhouette_mix)
		_shader_mat.set_shader_parameter("light_flicker", light_flicker)

	queue_redraw()


func _draw() -> void:
	if resident == null:
		return

	# Sombra de contato realista no piso molhado da estação
	var sh_w: float = 95.0 if _is_pair_sprite else 52.0
	draw_ellipse_shadow(Vector2(0.0, 2.0), sh_w, 12.0, Color(0.0, 0.0, 0.0, 0.52))

	# Sobreposição de sintomas inspecionáveis ("Quarantine Zone") apenas quando próximo da luz!
	if silhouette_mix > 0.55:
		return

	var vis_alpha: float = clampf(1.0 - silhouette_mix * 1.6, 0.0, 1.0)
	var step_bob: float = absf(sin(_walk_phase)) * -6.5 * _walk_blend
	var trem_x: float = sin(_time * 44.0) * 1.5 if _has_sign("tremor") else 0.0

	# Coordenadas faciais/pescoço/peito calibradas para a altura de 352 px do sprite!
	var fx: float = (-46.0 if _is_pair_sprite else 0.0) + trem_x
	var eye_y: float = (-296.0 if _is_pair_sprite else -300.0) + step_bob
	var nose_y: float = eye_y + 10.0
	var mouth_y: float = eye_y + 20.0
	var neck_y: float = eye_y + 34.0
	var chest_y: float = eye_y + 82.0

	# 1) Olhos injetados de sangue (sintoma grave Quarantine Zone!)
	if _has_sign("red_eyes"):
		draw_circle(Vector2(fx - 9.0, eye_y), 4.2, Color(0.95, 0.14, 0.12, 0.72 * vis_alpha))
		draw_circle(Vector2(fx + 9.0, eye_y), 4.2, Color(0.95, 0.14, 0.12, 0.72 * vis_alpha))
		draw_circle(Vector2(fx - 9.0, eye_y), 1.6, Color(0.10, 0.04, 0.04, 0.90 * vis_alpha))
		draw_circle(Vector2(fx + 9.0, eye_y), 1.6, Color(0.10, 0.04, 0.04, 0.90 * vis_alpha))

	# 2) Olhar esquivo de espião (reflexo nervoso nas pupilas olhando para os lados)
	if _has_sign("shifty_eyes"):
		var phase: float = fmod(_time, 2.8)
		var gx: float = -3.2 if phase < 0.7 else (3.2 if (phase > 1.4 and phase < 2.1) else 0.0)
		draw_circle(Vector2(fx - 9.0 + gx, eye_y), 2.1, Color(0.92, 0.94, 0.96, 0.65 * vis_alpha))
		draw_circle(Vector2(fx + 9.0 + gx, eye_y), 2.1, Color(0.92, 0.94, 0.96, 0.65 * vis_alpha))
		draw_circle(Vector2(fx - 9.0 + gx * 1.15, eye_y), 1.3, Color(0.05, 0.05, 0.07, 0.95 * vis_alpha))
		draw_circle(Vector2(fx + 9.0 + gx * 1.15, eye_y), 1.3, Color(0.05, 0.05, 0.07, 0.95 * vis_alpha))

	# 3) Queimadura / erupção radioativa no pescoço e maxilar
	if _has_sign("neck_rash"):
		draw_circle(Vector2(fx - 5.0, neck_y), 5.2, Color(0.68, 0.18, 0.16, 0.72 * vis_alpha))
		draw_circle(Vector2(fx + 6.0, neck_y + 5.0), 4.4, Color(0.46, 0.62, 0.22, 0.70 * vis_alpha))
		draw_circle(Vector2(fx + 10.0, mouth_y - 2.0), 3.6, Color(0.74, 0.22, 0.18, 0.65 * vis_alpha))

	# 4) Sangramento no canto da boca (sintoma grave!)
	if _has_sign("mouth_bleed"):
		draw_line(Vector2(fx + 6.0, mouth_y), Vector2(fx + 8.0, mouth_y + 13.0), Color(0.74, 0.06, 0.08, 0.92 * vis_alpha), 2.6)
		draw_circle(Vector2(fx + 8.0, mouth_y + 13.0), 2.0, Color(0.74, 0.06, 0.08, 0.92 * vis_alpha))

	# 5) Fio espiralado de ponto eletrônico oculto atrás da orelha (Espião!)
	if _has_sign("hidden_wire"):
		var w_col := Color(0.05, 0.05, 0.06, 0.92 * vis_alpha)
		draw_circle(Vector2(fx + 21.0, eye_y + 4.0), 3.0, Color(0.18, 0.20, 0.22, vis_alpha))
		draw_line(Vector2(fx + 21.0, eye_y + 4.0), Vector2(fx + 16.0, neck_y), w_col, 2.4)
		draw_line(Vector2(fx + 16.0, neck_y), Vector2(fx + 11.0, neck_y + 18.0), w_col, 2.4)

	# 6) Suor frio escorrendo na têmpora (Espião / nervoso!)
	if _has_sign("cold_sweat"):
		var drop_y: float = eye_y - 12.0 + fmod(_time * 18.0, 26.0)
		draw_circle(Vector2(fx + 15.0, drop_y), 2.2, Color(0.76, 0.92, 0.98, 0.85 * vis_alpha))
		draw_circle(Vector2(fx - 14.0, eye_y - 8.0 + fmod(_time * 14.0 + 10.0, 22.0)), 1.8, Color(0.76, 0.92, 0.98, 0.72 * vis_alpha))

	# 7) Transmissor metálico oculto com LED vermelho piscando no bolso interno (Espião!)
	if _has_sign("concealed_device"):
		draw_rect(Rect2(fx - 26.0, chest_y, 13.0, 20.0), Color(0.10, 0.12, 0.14, 0.92 * vis_alpha))
		draw_line(Vector2(fx - 20.0, chest_y), Vector2(fx - 20.0, chest_y - 14.0), Color(0.38, 0.40, 0.44, vis_alpha), 1.8)
		var led_a: float = (0.30 + 0.70 * (0.5 + 0.5 * sin(_time * 9.0))) * vis_alpha
		draw_circle(Vector2(fx - 20.0, chest_y + 6.0), 2.6, Color(1.0, 0.18, 0.14, led_a))
		draw_circle(Vector2(fx - 20.0, chest_y + 6.0), 6.0, Color(1.0, 0.18, 0.14, led_a * 0.35))

	# 8) Falsos positivos benignos (sardas, leve hematoma, sangramento nasal leve)
	if _has_sign("minor_nosebleed"):
		draw_line(Vector2(fx + 2.0, nose_y), Vector2(fx + 2.5, nose_y + 7.5), Color(0.76, 0.12, 0.12, 0.82 * vis_alpha), 1.8)
	if _has_sign("minor_bruise"):
		draw_circle(Vector2(fx - 12.0, nose_y + 3.0), 5.0, Color(0.42, 0.28, 0.46, 0.42 * vis_alpha))
	if _has_sign("freckles"):
		for fp in [Vector2(-10, 4), Vector2(-7, 6), Vector2(-12, 7), Vector2(8, 4), Vector2(11, 6), Vector2(7, 7)]:
			draw_circle(Vector2(fx + fp.x, eye_y + fp.y + 4.0), 1.1, Color(0.48, 0.28, 0.18, 0.65 * vis_alpha))

	# Passaporte/Documento físico estendido quando o sobrevivente está parado aguardando!
	if mode == RigMode.WAITING and not _is_pair_sprite:
		var pass_pos := Vector2(fx + 38.0, chest_y + 36.0 + sin(_time * 2.6) * 2.0)
		draw_rect(Rect2(pass_pos.x - 12.0, pass_pos.y - 9.0, 24.0, 17.0), Color(0.76, 0.72, 0.60, vis_alpha))
		draw_rect(Rect2(pass_pos.x - 12.0, pass_pos.y - 9.0, 24.0, 17.0), Color(0.18, 0.16, 0.14, vis_alpha), false, 1.5)
		draw_rect(Rect2(pass_pos.x - 9.0, pass_pos.y - 5.0, 9.0, 4.0), Color(0.24, 0.56, 0.36, vis_alpha))


func draw_ellipse_shadow(center: Vector2, rx: float, ry: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in range(20):
		var a: float = float(i) * TAU / 20.0
		pts.append(center + Vector2(cos(a) * rx, sin(a) * ry))
	draw_colored_polygon(pts, col)
