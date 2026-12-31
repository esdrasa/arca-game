class_name GateCharacterRig
extends Node2D

## Rig Articulado 2D Refinado (malha 12x20 com deformação contida e natural — zero distorção borrachuda!):
## - Passo limpo nas pernas e balanço contido dos braços/ombros
## - Gesto de "carteirada" (mão estendendo o documento à frente para políticos/VIPs/passes válidos;
##   quem está com passe rasurado/falso/vencido evita mostrar a mão — pista visual orgânica!)
## - Expressões faciais vivas (calmo, ansioso, arrogante, fala animada, pânico/grito de boca aberta
##   atrás do vidro ao ser barrado!) + sintomas nítidos no Zoom Facial.

enum RigMode { WALKING, WAITING, BOARDING, REJECTED_GLASS }

const CHAR_SHADER_PATH: String = "res://shaders/ps2_character_anim.gdshader"
const CHAR_DIR: String = "res://assets/textures/chars/"

const GRID_COLS: int = 12
const GRID_ROWS: int = 20

const FEMALE_NAMES: Array[String] = [
	"Helena", "Clara", "Beatriz", "Klara", "Nina", "Camila", "Marta", "Lívia",
	"Paula", "Amanda", "Heloísa", "Isabel", "Luana", "Renata", "Patrícia",
	"Vanessa", "Tatiane", "Aline", "Eliane", "Natália", "Bianca", "Sofia", "Ester"
]

const FEMALE_POOL: Array[String] = [
	"char_religious_f.png",
	"char_sick_woman_f.png",
	"char_woman_blue_jump.png",
	"char_scientist_f.png",
	"char_medic_f.png",
	"char_beatriz_f.png",
	"char_marta_elder_f.png",
	"char_nina_cyber_f.png",
	"char_camila_bio_f.png",
	"char_civilian_f.png"
]

const MALE_POOL: Array[String] = [
	"char_professor_m.png",
	"char_professor_dark_m.png",
	"char_elderly_vest_m.png",
	"char_elderly_blue_m.png",
	"char_male_medic_scrubs.png",
	"char_medic_m_blue.png",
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
	"irma_ester": "char_religious_f.png",
	"prof_antonio": "char_professor_m.png",
	"seu_osorio": "char_elderly_vest_m.png",
	"henrique": "char_male_medic_scrubs.png",
	"elena_q": "char_sick_woman_f.png",
	"helena": "char_scientist_f.png",
	"clara": "char_medic_f.png",
	"enf_paula": "char_medic_f.png",
	"beatriz": "char_beatriz_f.png",
	"psi_amanda": "char_woman_blue_jump.png",
	"marta": "char_marta_elder_f.png",
	"nina": "char_nina_cyber_f.png",
	"klara": "char_woman_blue_jump.png",
	"rad_isabel": "char_sick_woman_f.png",
	"camila": "char_camila_bio_f.png",
	"arq_heloisa": "char_civilian_f.png",
	"thiago": "char_tech_m.png",
	"dev_caio": "char_tech_m.png",
	"mateus": "char_artist_m.png",
	"coz_davi": "char_elderly_blue_m.png",
	"breno": "char_civilian_m_beanie.png",
	"bio_tomas": "char_medic_m_blue.png",
	"lucas": "char_engineer_m.png",
	"mec_jorge": "char_elderly_vest_m.png",
	"rafael": "char_engineer_hardhat_m.png",
	"jonas": "char_hazmat_m.png",
	"padre_miguel": "char_professor_dark_m.png",
	"artur": "char_politician_m.png",
	"osvaldo": "char_professor_m.png",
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
var _reject_blend: float = 0.0
var _reject_time: float = 0.0
var _talk_blend: float = 0.0
var _pass_extend: float = 0.0
var _cough_phase: float = 0.0
var _is_pair_sprite: bool = false
var _shows_pass_in_hand: bool = false
var _is_vip_carteirada: bool = false
var _last_sprite_file: String = ""
var _target_h: float = 380.0
var _target_w: float = 248.0
var _head_offset_cur: Vector2 = Vector2.ZERO

var _mesh_poly: Polygon2D
var _shader_mat: ShaderMaterial
var _norm_uvs: PackedVector2Array = PackedVector2Array()
var _verts: PackedVector2Array = PackedVector2Array()
var _tri_polys: Array = []

static var _tex_cache: Dictionary = {}


func _ready() -> void:
	_build_grid_topology()
	_mesh_poly = Polygon2D.new()
	_mesh_poly.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	if ResourceLoader.exists(CHAR_SHADER_PATH):
		var sh := load(CHAR_SHADER_PATH) as Shader
		if sh != null:
			_shader_mat = ShaderMaterial.new()
			_shader_mat.shader = sh
			_mesh_poly.material = _shader_mat
	add_child(_mesh_poly)
	if resident != null:
		_apply_resident_visuals()


func _build_grid_topology() -> void:
	_norm_uvs.clear()
	_verts.clear()
	_tri_polys.clear()
	var vx: int = GRID_COLS + 1
	var vy: int = GRID_ROWS + 1
	_norm_uvs.resize(vx * vy)
	_verts.resize(vx * vy)
	for j in range(vy):
		var v: float = float(j) / float(GRID_ROWS)
		for i in range(vx):
			var u: float = float(i) / float(GRID_COLS)
			_norm_uvs[j * vx + i] = Vector2(u, v)
	for j in range(GRID_ROWS):
		for i in range(GRID_COLS):
			var i00: int = j * vx + i
			var i10: int = i00 + 1
			var i01: int = (j + 1) * vx + i
			var i11: int = i01 + 1
			_tri_polys.append(PackedInt32Array([i00, i10, i11]))
			_tri_polys.append(PackedInt32Array([i00, i11, i01]))


func set_resident(r: ResidentData) -> void:
	resident = r
	_cough_phase = 0.0
	_walk_phase = 0.0
	_reject_blend = 0.0
	_reject_time = 0.0
	_pass_extend = 0.0
	_shows_pass_in_hand = false
	_is_vip_carteirada = false
	if r != null and not r.is_pair:
		# Políticos/VIPs dão "carteirada" estendendo o passe dourado; civis com passe VÁLIDO costumam mostrar;
		# quem tem documento RASURADO/FALSIFICADO/VENCIDO/INCOMPLETO evita estender a mão (pista visual real!).
		if r.doc_status == "VÁLIDO":
			if r.profession_tag == "politician" or r.has_trait("corrupt") or r.id == "daniel":
				_shows_pass_in_hand = true
				_is_vip_carteirada = true
			elif absi(r.id.hash()) % 100 < 52:
				_shows_pass_in_hand = true
	if _mesh_poly != null:
		_apply_resident_visuals()
	queue_redraw()


func is_female_current() -> bool:
	return resident != null and _is_female_resident(resident)


func shows_vip_carteirada() -> bool:
	return _is_vip_carteirada


func get_current_texture() -> Texture2D:
	if _mesh_poly != null:
		return _mesh_poly.texture
	return null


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
	var start_idx: int = absi(r.id.hash() + r.display_name.hash() * 3) % pool.size()
	var pick: String = pool[start_idx]
	if pick == _last_sprite_file:
		pick = pool[(start_idx + 1) % pool.size()]
	return pick


func _apply_resident_visuals() -> void:
	if resident == null:
		_mesh_poly.texture = null
		return
	var file_name: String = _pick_sprite_file(resident)
	_last_sprite_file = file_name
	_is_pair_sprite = (file_name == "char_father_child.png")
	var tex := _load_char_tex(file_name)
	_mesh_poly.texture = tex
	if tex != null:
		var ts: Vector2 = tex.get_size()
		var h_var: float = 0.96 + float(absi(resident.id.hash()) % 9) * 0.01
		_target_h = 382.0 * h_var
		var sc: float = _target_h / maxf(ts.y, 1.0)
		_target_w = ts.x * sc

		var px_uvs := PackedVector2Array()
		px_uvs.resize(_norm_uvs.size())
		for k in range(_norm_uvs.size()):
			var nuv: Vector2 = _norm_uvs[k]
			px_uvs[k] = Vector2(nuv.x * ts.x, nuv.y * ts.y)
		_mesh_poly.uv = px_uvs
		_mesh_poly.polygons = _tri_polys
		_update_deformed_mesh(0.0)

	if _shader_mat != null:
		_shader_mat.set_shader_parameter("is_pair_sprite", 1.0 if _is_pair_sprite else 0.0)
		_shader_mat.set_shader_parameter("sick_green", 1.0 if _has_sign("green_tint") else 0.0)
		var is_proc: bool = resident.id.begins_with("civ_")
		var tint_col: Color = resident.suit_color.lightened(0.35)
		_shader_mat.set_shader_parameter("coat_tint", Vector3(tint_col.r, tint_col.g, tint_col.b))
		_shader_mat.set_shader_parameter("coat_tint_mix", 0.28 if is_proc else 0.04)


func _has_sign(sign_name: String) -> bool:
	return resident != null and resident.visual_signs.has(sign_name)


func _smooth(e0: float, e1: float, x: float) -> float:
	if is_equal_approx(e0, e1):
		return 1.0 if x >= e1 else 0.0
	var t: float = clampf((x - e0) / (e1 - e0), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


func _rot_around(pt: Vector2, pivot: Vector2, angle: float) -> Vector2:
	var d: Vector2 = pt - pivot
	var c: float = cos(angle)
	var s: float = sin(angle)
	return pivot + Vector2(d.x * c - d.y * s, d.x * s + d.y * c)


func _update_deformed_mesh(cough_amt: float) -> void:
	if _mesh_poly == null or _mesh_poly.texture == null:
		return
	var w: float = _target_w
	var h: float = _target_h
	var stride_s: float = sin(_walk_phase)
	var step_bob: float = absf(stride_s) * -5.2 * _walk_blend
	var breath: float = sin(_time * 2.3)
	var idle_shift: float = sin(_time * 1.25) * 2.4 * (1.0 - _walk_blend)
	var head_nod: float = (sin(_time * 8.5) * 0.036 * _talk_blend) + sin(_time * 1.05) * 0.020 * (1.0 - _walk_blend)
	var talk_gest: float = sin(_time * 6.4) * _talk_blend
	var pound_p: float = sin(_time * 20.0) * _reject_blend
	var has_tremor: float = 1.0 if _has_sign("tremor") else 0.0

	var head_dx: float = idle_shift * 0.8 - stride_s * 3.2 * _walk_blend + sin(_time * 44.0) * 1.8 * has_tremor
	var head_dy: float = step_bob + breath * -1.6 + cough_amt * 7.5
	_head_offset_cur = Vector2(head_dx, head_dy)

	var count: int = _norm_uvs.size()
	for k in range(count):
		var uv: Vector2 = _norm_uvs[k]
		var u: float = uv.x
		var v: float = uv.y
		var p := Vector2((u - 0.5) * w, (v - 0.985) * h)

		if not _is_pair_sprite:
			var w_head: float = _smooth(0.24, 0.14, v)
			var w_leg: float = _smooth(0.54, 0.63, v)
			var w_torso: float = _smooth(0.17, 0.26, v) * (1.0 - w_leg)
			var w_arm_l: float = _smooth(0.35, 0.22, u) * _smooth(0.20, 0.28, v) * (1.0 - _smooth(0.54, 0.62, v))
			var w_arm_r: float = _smooth(0.65, 0.78, u) * _smooth(0.20, 0.28, v) * (1.0 - _smooth(0.54, 0.62, v))
			var w_leg_l: float = _smooth(0.52, 0.43, u) * w_leg
			var w_leg_r: float = _smooth(0.48, 0.57, u) * w_leg

			var upper_w: float = 1.0 - w_leg
			p.y += step_bob * (0.40 + 0.60 * upper_w)
			p.x += (idle_shift - stride_s * 3.2 * _walk_blend) * (1.0 - v * 0.75)

			# Respiração torácica sutil e natural
			p.x += (u - 0.5) * breath * 3.0 * w_torso
			p.y += breath * -1.8 * (w_torso + w_head * 0.6)

			# Pernas com passo realista e contido (sem esticar/borrachar a calça!)
			if w_leg_l > 0.005:
				var hip_l := Vector2(-0.10 * w, -0.44 * h)
				var knee_t: float = clampf((v - 0.56) / 0.44, 0.0, 1.0)
				var rp_l: Vector2 = _rot_around(p, hip_l, stride_s * 0.085 * _walk_blend)
				rp_l.y -= maxf(0.0, stride_s) * 14.0 * knee_t * _walk_blend
				p = p.lerp(rp_l, w_leg_l)

			if w_leg_r > 0.005:
				var hip_r := Vector2(0.10 * w, -0.44 * h)
				var knee_t: float = clampf((v - 0.56) / 0.44, 0.0, 1.0)
				var rp_r: Vector2 = _rot_around(p, hip_r, -stride_s * 0.085 * _walk_blend)
				rp_r.y -= maxf(0.0, -stride_s) * 14.0 * knee_t * _walk_blend
				p = p.lerp(rp_r, w_leg_r)

			# Braços articulados suaves (contra-fase no passo + gesto de fala + leve elevação se estendendo passe!)
			if w_arm_l > 0.005:
				var sh_l := Vector2(-0.19 * w, -0.74 * h)
				var hand_t: float = clampf((v - 0.25) / 0.32, 0.0, 1.0)
				var arm_ang_l: float = -stride_s * 0.12 * _walk_blend + sin(_time * 1.9) * 0.025 * (1.0 - _walk_blend) - _reject_blend * (0.24 + pound_p * 0.08)
				var ap_l: Vector2 = _rot_around(p, sh_l, arm_ang_l)
				ap_l.y -= (maxf(0.0, -stride_s) * 6.0 * _walk_blend + _reject_blend * (18.0 + pound_p * 7.0)) * hand_t
				p = p.lerp(ap_l, w_arm_l)

			if w_arm_r > 0.005:
				var sh_r := Vector2(0.19 * w, -0.74 * h)
				var hand_t: float = clampf((v - 0.25) / 0.32, 0.0, 1.0)
				var pass_lift: float = _pass_extend * 0.14
				var arm_ang_r: float = stride_s * 0.12 * _walk_blend - sin(_time * 2.1) * 0.025 * (1.0 - _walk_blend) - talk_gest * 0.14 - pass_lift + _reject_blend * (0.24 - pound_p * 0.08)
				var ap_r: Vector2 = _rot_around(p, sh_r, arm_ang_r)
				ap_r.y -= (maxf(0.0, stride_s) * 6.0 * _walk_blend + absf(talk_gest) * 10.0 + _pass_extend * 12.0 + _reject_blend * (18.0 - pound_p * 7.0)) * hand_t
				p = p.lerp(ap_r, w_arm_r)

			if w_head > 0.005:
				var neck := Vector2(0.0, -0.77 * h)
				var hp: Vector2 = _rot_around(p, neck, head_nod + cough_amt * 0.10)
				hp.y += cough_amt * 8.0
				p = p.lerp(hp, w_head)

			p.y += cough_amt * 5.0 * w_torso
			if has_tremor > 0.5:
				p.x += sin(_time * 46.0 + v * 12.0) * 1.8 * upper_w
				p.y += cos(_time * 38.0 + u * 8.0) * 1.0 * upper_w
		else:
			# Dupla Pai & Criança com passos discretos e naturais
			var is_child_w: float = _smooth(0.52, 0.60, u) * _smooth(0.34, 0.44, v)
			var is_dad_w: float = 1.0 - is_child_w
			if is_dad_w > 0.01:
				var d_leg: float = _smooth(0.54, 0.62, v)
				var d_leg_l: float = _smooth(0.35, 0.28, u) * d_leg * is_dad_w
				var d_leg_r: float = _smooth(0.32, 0.40, u) * d_leg * is_dad_w
				p.y += step_bob * (0.4 + 0.6 * (1.0 - d_leg)) * is_dad_w + breath * -1.8 * (1.0 - d_leg) * is_dad_w
				if d_leg_l > 0.01:
					p.y -= maxf(0.0, stride_s) * 12.0 * clampf((v - 0.56) / 0.44, 0.0, 1.0) * _walk_blend * d_leg_l
				if d_leg_r > 0.01:
					p.y -= maxf(0.0, -stride_s) * 12.0 * clampf((v - 0.56) / 0.44, 0.0, 1.0) * _walk_blend * d_leg_r
			if is_child_w > 0.01:
				var cs: float = sin(_walk_phase * 1.3 + 1.0)
				var c_leg: float = _smooth(0.73, 0.80, v)
				p.y += absf(cs) * -4.2 * _walk_blend * is_child_w + sin(_time * 3.0) * -1.4 * (1.0 - c_leg) * is_child_w
				p.x += sin(_time * 18.0) * 1.1 * is_child_w

		_verts[k] = p

	_mesh_poly.polygon = _verts


func _process(delta: float) -> void:
	_time += delta
	var walking: bool = (mode == RigMode.WALKING or mode == RigMode.BOARDING)
	_walk_blend = lerpf(_walk_blend, 1.0 if walking else 0.0, clampf(delta * 9.0, 0.0, 1.0))
	_reject_blend = lerpf(_reject_blend, 1.0 if mode == RigMode.REJECTED_GLASS else 0.0, clampf(delta * 10.0, 0.0, 1.0))
	if mode == RigMode.REJECTED_GLASS:
		_reject_time += delta
	else:
		_reject_time = 0.0
	_talk_blend = lerpf(_talk_blend, 1.0 if is_talking else 0.0, clampf(delta * 9.0, 0.0, 1.0))

	# Estende a mão com o documento assim que sai da sombra e chega à porta!
	var want_pass: float = 1.0 if (_shows_pass_in_hand and silhouette_mix < 0.25 and mode == RigMode.WAITING) else 0.0
	_pass_extend = lerpf(_pass_extend, want_pass, clampf(delta * 6.5, 0.0, 1.0))

	if _walk_blend > 0.01:
		_walk_phase += delta * 9.6

	var cough_amt: float = 0.0
	if resident != null and (resident.visual_signs.has("mouth_bleed") or resident.has_trait("contaminated")):
		_cough_phase = fmod(_time, 4.0)
		if mode == RigMode.WAITING and _cough_phase > 3.25 and _cough_phase < 3.92:
			cough_amt = sin(((_cough_phase - 3.25) / 0.67) * PI)
	else:
		_cough_phase = 0.0

	_update_deformed_mesh(cough_amt)

	if _shader_mat != null:
		_shader_mat.set_shader_parameter("walk_amount", _walk_blend)
		_shader_mat.set_shader_parameter("walk_phase", _walk_phase)
		_shader_mat.set_shader_parameter("silhouette_mix", silhouette_mix)
		_shader_mat.set_shader_parameter("light_flicker", light_flicker)

	queue_redraw()


func _draw() -> void:
	if resident == null:
		return

	var sh_w: float = 104.0 if _is_pair_sprite else 56.0
	draw_ellipse_shadow(Vector2(0.0, 2.0), sh_w, 13.0, Color(0.0, 0.0, 0.0, 0.54))

	if silhouette_mix > 0.58:
		return

	var vis_alpha: float = clampf(1.0 - silhouette_mix * 1.5, 0.0, 1.0)
	var fx: float = (-52.0 if _is_pair_sprite else 0.0) + _head_offset_cur.x
	var eye_y: float = -_target_h * (0.845 if _is_pair_sprite else 0.865) + _head_offset_cur.y
	var nose_y: float = eye_y + 10.0
	var mouth_y: float = eye_y + 19.0
	var neck_y: float = eye_y + 32.0
	var chest_y: float = eye_y + 76.0

	# === EXPRESSÕES FACIAIS DINÂMICAS (estilo Last Route — visíveis no Zoom e atrás do vidro!) ===
	_draw_facial_expression(fx, eye_y, mouth_y, vis_alpha)

	# === SINTOMAS GRAVES DE CONTAMINAÇÃO (QUARANTINE ZONE) ===
	if _has_sign("red_eyes"):
		draw_circle(Vector2(fx - 9.0, eye_y), 5.0, Color(0.98, 0.10, 0.10, 0.88 * vis_alpha))
		draw_circle(Vector2(fx + 9.0, eye_y), 5.0, Color(0.98, 0.10, 0.10, 0.88 * vis_alpha))
		draw_circle(Vector2(fx - 9.0, eye_y), 1.9, Color(0.08, 0.02, 0.02, 0.96 * vis_alpha))
		draw_circle(Vector2(fx + 9.0, eye_y), 1.9, Color(0.08, 0.02, 0.02, 0.96 * vis_alpha))

	if _has_sign("neck_rash"):
		draw_circle(Vector2(fx - 6.5, neck_y), 6.5, Color(0.76, 0.16, 0.14, 0.84 * vis_alpha))
		draw_circle(Vector2(fx + 5.5, neck_y + 4.0), 5.6, Color(0.42, 0.72, 0.18, 0.84 * vis_alpha))
		draw_circle(Vector2(fx + 10.5, mouth_y + 2.0), 4.4, Color(0.82, 0.22, 0.16, 0.80 * vis_alpha))
		draw_circle(Vector2(fx - 10.5, neck_y + 6.5), 3.8, Color(0.50, 0.76, 0.22, 0.78 * vis_alpha))

	if _has_sign("mouth_bleed"):
		draw_line(Vector2(fx + 5.5, mouth_y), Vector2(fx + 8.0, mouth_y + 16.0), Color(0.78, 0.04, 0.06, 0.96 * vis_alpha), 3.4)
		draw_circle(Vector2(fx + 8.0, mouth_y + 16.0), 2.6, Color(0.78, 0.04, 0.06, 0.96 * vis_alpha))
		draw_line(Vector2(fx - 4.5, mouth_y + 1.0), Vector2(fx - 5.5, mouth_y + 7.5), Color(0.74, 0.06, 0.08, 0.86 * vis_alpha), 2.4)

	# === PISTAS DE ESPIÃO / RECEPTOR OCULTO ===
	if _has_sign("shifty_eyes"):
		var phase: float = fmod(_time, 2.4)
		var gx: float = -4.0 if phase < 0.7 else (4.0 if (phase > 1.2 and phase < 1.9) else 0.0)
		draw_rect(Rect2(fx - 14.0, eye_y - 3.0, 9.5, 5.5), Color(0.95, 0.96, 0.94, 0.82 * vis_alpha))
		draw_rect(Rect2(fx + 4.5, eye_y - 3.0, 9.5, 5.5), Color(0.95, 0.96, 0.94, 0.82 * vis_alpha))
		draw_circle(Vector2(fx - 9.2 + gx, eye_y), 2.1, Color(0.04, 0.04, 0.06, 0.98 * vis_alpha))
		draw_circle(Vector2(fx + 9.2 + gx, eye_y), 2.1, Color(0.04, 0.04, 0.06, 0.98 * vis_alpha))

	if _has_sign("hidden_wire"):
		var w_col := Color(0.04, 0.04, 0.05, 0.96 * vis_alpha)
		var hi_col := Color(0.45, 0.48, 0.52, 0.85 * vis_alpha)
		draw_circle(Vector2(fx + 20.0, eye_y + 3.0), 4.2, Color(0.14, 0.16, 0.18, vis_alpha))
		draw_circle(Vector2(fx + 20.0, eye_y + 3.0), 1.9, Color(0.32, 0.88, 0.96, 0.85 * vis_alpha))
		var pts := PackedVector2Array([
			Vector2(fx + 20.0, eye_y + 5.0),
			Vector2(fx + 23.0, eye_y + 15.0),
			Vector2(fx + 17.0, neck_y - 3.0),
			Vector2(fx + 21.0, neck_y + 6.5),
			Vector2(fx + 13.0, neck_y + 19.0)
		])
		draw_polyline(pts, w_col, 3.2)
		draw_polyline(pts, hi_col, 1.1)

	if _has_sign("cold_sweat"):
		var d1: float = eye_y - 15.0 + fmod(_time * 18.0, 30.0)
		var d2: float = eye_y - 10.0 + fmod(_time * 15.0 + 12.0, 26.0)
		draw_circle(Vector2(fx + 15.0, d1), 3.0, Color(0.72, 0.94, 1.0, 0.92 * vis_alpha))
		draw_circle(Vector2(fx - 14.0, d2), 2.6, Color(0.72, 0.94, 1.0, 0.86 * vis_alpha))

	if _has_sign("concealed_device"):
		draw_rect(Rect2(fx - 28.0, chest_y - 4.0, 17.0, 26.0), Color(0.08, 0.10, 0.12, 0.96 * vis_alpha))
		draw_rect(Rect2(fx - 28.0, chest_y - 4.0, 17.0, 26.0), Color(0.42, 0.46, 0.50, 0.85 * vis_alpha), false, 1.6)
		draw_line(Vector2(fx - 19.5, chest_y - 4.0), Vector2(fx - 19.5, chest_y - 26.0), Color(0.24, 0.28, 0.32, vis_alpha), 2.5)
		var led_a: float = (0.35 + 0.65 * (0.5 + 0.5 * sin(_time * 9.0))) * vis_alpha
		draw_circle(Vector2(fx - 19.5, chest_y + 4.5), 3.6, Color(1.0, 0.16, 0.12, led_a))
		draw_circle(Vector2(fx - 19.5, chest_y + 4.5), 8.5, Color(1.0, 0.16, 0.12, led_a * 0.42))

	# === FALSOS POSITIVOS BENIGNOS ===
	if _has_sign("freckles"):
		var f_col := Color(0.42, 0.22, 0.12, 0.86 * vis_alpha)
		for fp in [
			Vector2(-12, 5), Vector2(-9, 7), Vector2(-14, 8), Vector2(-7, 9), Vector2(-11, 11),
			Vector2(7, 5), Vector2(10, 7), Vector2(14, 8), Vector2(6, 9), Vector2(11, 11)
		]:
			draw_circle(Vector2(fx + fp.x, eye_y + fp.y + 2.0), 1.65, f_col)

	if _has_sign("minor_bruise"):
		draw_circle(Vector2(fx - 12.0, nose_y + 3.0), 6.6, Color(0.42, 0.22, 0.46, 0.58 * vis_alpha))
		draw_circle(Vector2(fx - 10.0, nose_y + 5.0), 4.2, Color(0.32, 0.18, 0.36, 0.50 * vis_alpha))

	if _has_sign("minor_nosebleed"):
		draw_line(Vector2(fx + 2.2, nose_y), Vector2(fx + 2.7, nose_y + 10.0), Color(0.80, 0.10, 0.10, 0.90 * vis_alpha), 2.5)

	# === MÃO ESTENDIDA MOSTRANDO O DOCUMENTO ("CARTEIRADA" estilo Last Route 00:08!) ===
	if _pass_extend > 0.05 and not _is_pair_sprite:
		_draw_extended_hand_pass(fx, chest_y, vis_alpha * _pass_extend)


func _draw_facial_expression(fx: float, eye_y: float, mouth_y: float, vis_alpha: float) -> void:
	var brow_col := Color(0.14, 0.10, 0.08, 0.72 * vis_alpha)
	var blink_t: float = fmod(_time + float(absi(resident.id.hash()) % 5) * 0.7, 4.4)

	if mode == RigMode.REJECTED_GLASS:
		if _is_pair_sprite:
			# Expressão triste e preocupada do pai (sem grito caricato)
			draw_line(Vector2(fx - 14.0, eye_y - 5.5), Vector2(fx - 4.0, eye_y - 9.0), brow_col, 2.4)
			draw_line(Vector2(fx + 14.0, eye_y - 5.5), Vector2(fx + 4.0, eye_y - 9.0), brow_col, 2.4)
			return
		# Sobrancelhas tensas, olhos arregalados e boca aberta gritando atrás do vidro!
		draw_line(Vector2(fx - 15.0, eye_y - 9.0), Vector2(fx - 4.0, eye_y - 5.5), brow_col, 2.8)
		draw_line(Vector2(fx + 15.0, eye_y - 9.0), Vector2(fx + 4.0, eye_y - 5.5), brow_col, 2.8)
		var scream_open: float = 4.5 + (6.5 if _reject_time > 0.22 else 1.5) + absf(sin(_time * 24.0)) * 2.5
		draw_rect(Rect2(fx - 8.0, mouth_y - 2.0, 16.0, scream_open), Color(0.10, 0.02, 0.03, 0.94 * vis_alpha))
		# Dentes superiores visíveis no grito!
		draw_rect(Rect2(fx - 6.0, mouth_y - 1.5, 12.0, 2.5), Color(0.86, 0.84, 0.76, 0.90 * vis_alpha))
		return

	# Piscada natural nos olhos
	if blink_t > 4.24 and not _has_sign("red_eyes"):
		draw_line(Vector2(fx - 13.0, eye_y), Vector2(fx - 4.0, eye_y), Color(0.10, 0.08, 0.07, 0.82 * vis_alpha), 3.0)
		draw_line(Vector2(fx + 4.0, eye_y), Vector2(fx + 13.0, eye_y), Color(0.10, 0.08, 0.07, 0.82 * vis_alpha), 3.0)

	# Sobrancelhas expressivas por perfil (arrogante para políticos/déspota; tenso/suplicante para contaminados/pânico)
	if _is_vip_carteirada:
		# Arrogante / confiante ("carteirada")
		draw_line(Vector2(fx - 14.0, eye_y - 6.5), Vector2(fx - 4.0, eye_y - 8.0), brow_col, 2.2)
		draw_line(Vector2(fx + 4.0, eye_y - 8.0), Vector2(fx + 14.0, eye_y - 6.5), brow_col, 2.2)
	elif resident.has_trait("contaminated") or resident.has_trait("spy") or resident.has_trait("terminal_illness"):
		# Ansioso / assustado (sobrancelhas inclinadas para dentro)
		draw_line(Vector2(fx - 14.0, eye_y - 5.5), Vector2(fx - 4.0, eye_y - 8.8), brow_col, 2.2)
		draw_line(Vector2(fx + 14.0, eye_y - 5.5), Vector2(fx + 4.0, eye_y - 8.8), brow_col, 2.2)

	# Boca animada abrindo e fechando durante fala!
	if is_talking:
		var m_open: float = maxf(0.0, sin(_time * 22.0)) * 5.5
		if m_open > 0.9:
			draw_rect(Rect2(fx - 5.8, mouth_y - 1.5, 11.6, m_open), Color(0.12, 0.04, 0.04, 0.88 * vis_alpha))


func _draw_extended_hand_pass(fx: float, chest_y: float, alpha: float) -> void:
	## Desenha o braço/mão estendidos para a frente oferecendo o passe oficial ("carteirada"!).
	var reach: float = _pass_extend
	var sway_y: float = sin(_time * 2.8) * 2.6
	var shoulder := Vector2(fx + 48.0, chest_y + 12.0)
	var hand := Vector2(fx + lerpf(56.0, 26.0, reach), chest_y + lerpf(58.0, 34.0, reach) + sway_y)
	var sleeve_col: Color = resident.suit_color.darkened(0.18)
	sleeve_col.a = alpha
	var skin_col: Color = resident.skin_color
	skin_col.a = alpha

	# Antebraço estendido em perspectiva para a câmera
	draw_line(shoulder, hand + Vector2(6.0, 6.0), Color(0.0, 0.0, 0.0, 0.42 * alpha), 19.0)
	draw_line(shoulder, hand, sleeve_col, 16.0)
	# Punho / camisa branca se político VIP
	if _is_vip_carteirada:
		draw_circle(hand + Vector2(4.0, 2.0), 8.5, Color(0.88, 0.88, 0.86, alpha))
	# Mão segurando o passe
	draw_circle(hand, 9.5, skin_col)

	# Cartão / Credencial estendida (dourada brilhante para "carteirada" de político/VIP; verde/bege para civil!)
	var card_w: float = 38.0 if _is_vip_carteirada else 32.0
	var card_h: float = 25.0 if _is_vip_carteirada else 21.0
	var card_pos := hand + Vector2(-card_w * 0.72, -card_h * 0.55)
	var card_r := Rect2(card_pos, Vector2(card_w, card_h))
	draw_rect(Rect2(card_pos + Vector2(3, 4), Vector2(card_w, card_h)), Color(0.0, 0.0, 0.0, 0.48 * alpha))
	var card_bg := Color(0.92, 0.76, 0.30, alpha) if _is_vip_carteirada else Color(0.76, 0.78, 0.68, alpha)
	var seal_col := Color(0.82, 0.16, 0.14, alpha) if _is_vip_carteirada else Color(0.20, 0.62, 0.36, alpha)
	draw_rect(card_r, card_bg)
	draw_rect(card_r, Color(0.14, 0.12, 0.10, alpha), false, 1.8)
	# Foto e selo oficial no passe
	draw_rect(Rect2(card_pos + Vector2(4, 4), Vector2(9, 11)), Color(0.22, 0.24, 0.26, alpha))
	draw_rect(Rect2(card_pos + Vector2(16, 5), Vector2(card_w - 20, 4)), seal_col)
	draw_rect(Rect2(card_pos + Vector2(16, 12), Vector2(card_w - 22, 3)), Color(0.20, 0.22, 0.20, 0.75 * alpha))
	# Dedo polegar sobre a borda do passe
	draw_circle(hand + Vector2(-3.0, 2.0), 4.5, skin_col.darkened(0.08))
	# Brilho sutil de "carteirada" VIP!
	if _is_vip_carteirada and sin(_time * 6.0) > 0.2:
		draw_line(card_pos + Vector2(4, 2), card_pos + Vector2(14, card_h - 2), Color(1.0, 0.98, 0.80, 0.65 * alpha), 2.5)


func draw_ellipse_shadow(center: Vector2, rx: float, ry: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in range(20):
		var a: float = float(i) * TAU / 20.0
		pts.append(center + Vector2(cos(a) * rx, sin(a) * ry))
	draw_colored_polygon(pts, col)
