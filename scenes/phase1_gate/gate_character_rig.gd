class_name GateCharacterRig
extends Node2D

## Rig Articulado 2D por Malha Deformável (12x20 vértices com cinemática por osso/zona):
## - Pernas esquerda e direita com passo real alternado, elevação de joelho/pé e profundidade
## - Braços articulados girando pelos ombros em contra-fase ao andar, gesticulando ao falar
##   e batendo no vidro da porta quando barrados!
## - Cabeça independente inclinando/acenando, piscada natural, boca animada na fala,
##   respiração torácica, tosse e sintomas nítidos estilo "Quarantine Zone".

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
var _talk_blend: float = 0.0
var _cough_phase: float = 0.0
var _is_pair_sprite: bool = false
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
	if _mesh_poly != null:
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

		# Configura UVs em pixels da textura (como Polygon2D espera no Godot 4!)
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
	var stride_c: float = cos(_walk_phase)
	var step_bob: float = absf(stride_s) * -9.5 * _walk_blend
	var breath: float = sin(_time * 2.4)
	var idle_shift: float = sin(_time * 1.35) * 4.5 * (1.0 - _walk_blend)
	var head_nod: float = (sin(_time * 9.0) * 0.055 * _talk_blend) + sin(_time * 1.1) * 0.032 * (1.0 - _walk_blend)
	var talk_gest: float = sin(_time * 6.8) * _talk_blend
	var pound_p: float = sin(_time * 21.0) * _reject_blend
	var has_tremor: float = 1.0 if _has_sign("tremor") else 0.0

	# Calcula posição da cabeça para sincronizar perfeitamente os sintomas desenhados em _draw()
	var head_dx: float = idle_shift * 0.9 - stride_s * 7.0 * _walk_blend + sin(_time * 44.0) * 2.4 * has_tremor
	var head_dy: float = step_bob + breath * -2.2 + cough_amt * 10.5
	_head_offset_cur = Vector2(head_dx, head_dy)

	var count: int = _norm_uvs.size()
	for k in range(count):
		var uv: Vector2 = _norm_uvs[k]
		var u: float = uv.x
		var v: float = uv.y
		var p := Vector2((u - 0.5) * w, (v - 0.985) * h)

		if not _is_pair_sprite:
			# === ZONAS ANATÔMICAS DO PERSONAGEM INDIVIDUAL ===
			var w_head: float = _smooth(0.24, 0.14, v)
			var w_leg: float = _smooth(0.51, 0.59, v)
			var w_torso: float = _smooth(0.16, 0.25, v) * (1.0 - w_leg)
			var w_arm_l: float = _smooth(0.37, 0.23, u) * _smooth(0.19, 0.27, v) * (1.0 - _smooth(0.55, 0.63, v))
			var w_arm_r: float = _smooth(0.63, 0.77, u) * _smooth(0.19, 0.27, v) * (1.0 - _smooth(0.55, 0.63, v))
			var w_leg_l: float = _smooth(0.52, 0.44, u) * w_leg
			var w_leg_r: float = _smooth(0.48, 0.56, u) * w_leg

			# 1) Balanço global de passo + transferência de peso em repouso
			var upper_w: float = 1.0 - w_leg
			p.y += step_bob * (0.45 + 0.55 * upper_w)
			p.x += (idle_shift - stride_s * 6.5 * _walk_blend) * (1.0 - v * 0.72)

			# 2) Respiração torácica (peito sobe e expande suavemente!)
			p.x += (u - 0.5) * breath * 5.2 * w_torso
			p.y += breath * -2.8 * (w_torso + w_head * 0.65)

			# 3) PERNA ESQUERDA & DIREITA — passo real articulado pelo quadril + joelho!
			if w_leg_l > 0.005:
				var hip_l := Vector2(-0.10 * w, -0.45 * h)
				var knee_t: float = clampf((v - 0.54) / 0.46, 0.0, 1.0)
				var ang_l: float = stride_s * 0.20 * _walk_blend
				var rp_l: Vector2 = _rot_around(p, hip_l, ang_l)
				# Elevação do pé + perspectiva (perna avançando fica maior e mais alta!)
				var lift_l: float = maxf(0.0, stride_s) * 32.0 * knee_t * _walk_blend
				var depth_l: float = stride_s * 6.0 * knee_t * _walk_blend
				rp_l.y -= lift_l
				rp_l.x -= depth_l * 0.6
				rp_l.y += maxf(0.0, -stride_c) * 4.0 * knee_t * _walk_blend
				p = p.lerp(rp_l, w_leg_l)

			if w_leg_r > 0.005:
				var hip_r := Vector2(0.10 * w, -0.45 * h)
				var knee_t: float = clampf((v - 0.54) / 0.46, 0.0, 1.0)
				var ang_r: float = -stride_s * 0.20 * _walk_blend
				var rp_r: Vector2 = _rot_around(p, hip_r, ang_r)
				var lift_r: float = maxf(0.0, -stride_s) * 32.0 * knee_t * _walk_blend
				var depth_r: float = -stride_s * 6.0 * knee_t * _walk_blend
				rp_r.y -= lift_r
				rp_r.x += depth_r * 0.6
				rp_r.y += maxf(0.0, stride_c) * 4.0 * knee_t * _walk_blend
				p = p.lerp(rp_r, w_leg_r)

			# 4) BRAÇO ESQUERDO & DIREITO — balanço em contra-fase + gesto de fala + batida no vidro!
			if w_arm_l > 0.005:
				var sh_l := Vector2(-0.18 * w, -0.74 * h)
				var hand_t: float = clampf((v - 0.24) / 0.34, 0.0, 1.0)
				var arm_ang_l: float = -stride_s * 0.28 * _walk_blend + sin(_time * 1.9) * 0.045 * (1.0 - _walk_blend) - _reject_blend * (0.42 + pound_p * 0.14)
				var ap_l: Vector2 = _rot_around(p, sh_l, arm_ang_l)
				ap_l.y -= (maxf(0.0, -stride_s) * 14.0 * _walk_blend + _reject_blend * (30.0 + pound_p * 12.0)) * hand_t
				ap_l.x += _reject_blend * 16.0 * hand_t
				p = p.lerp(ap_l, w_arm_l)

			if w_arm_r > 0.005:
				var sh_r := Vector2(0.18 * w, -0.74 * h)
				var hand_t: float = clampf((v - 0.24) / 0.34, 0.0, 1.0)
				var arm_ang_r: float = stride_s * 0.28 * _walk_blend - sin(_time * 2.1) * 0.045 * (1.0 - _walk_blend) - talk_gest * 0.22 + _reject_blend * (0.42 - pound_p * 0.14)
				var ap_r: Vector2 = _rot_around(p, sh_r, arm_ang_r)
				ap_r.y -= (maxf(0.0, stride_s) * 14.0 * _walk_blend + absf(talk_gest) * 16.0 + _reject_blend * (30.0 - pound_p * 12.0)) * hand_t
				ap_r.x -= _reject_blend * 16.0 * hand_t
				p = p.lerp(ap_r, w_arm_r)

			# 5) CABEÇA independente (inclina, acena ao falar, curva na tosse!)
			if w_head > 0.005:
				var neck := Vector2(0.0, -0.77 * h)
				var hp: Vector2 = _rot_around(p, neck, head_nod + cough_amt * 0.14)
				hp.y += cough_amt * 12.0
				p = p.lerp(hp, w_head)

			# 6) Tosse (tronco encurva) + tremor nervoso
			p.y += cough_amt * 8.0 * w_torso
			if has_tremor > 0.5:
				p.x += sin(_time * 46.0 + v * 12.0) * 2.6 * upper_w
				p.y += cos(_time * 38.0 + u * 8.0) * 1.4 * upper_w
		else:
			# === DUPLA PAI & CRIANÇA DOENTE (ambos com passo articulado separado!) ===
			var is_child_w: float = _smooth(0.52, 0.60, u) * _smooth(0.34, 0.44, v)
			var is_dad_w: float = 1.0 - is_child_w

			# Pai (esquerda, centro u=0.33)
			if is_dad_w > 0.01:
				var d_leg: float = _smooth(0.52, 0.60, v)
				var d_leg_l: float = _smooth(0.35, 0.28, u) * d_leg * is_dad_w
				var d_leg_r: float = _smooth(0.32, 0.40, u) * d_leg * is_dad_w
				var d_head: float = _smooth(0.24, 0.14, v) * is_dad_w
				p.y += step_bob * (0.4 + 0.6 * (1.0 - d_leg)) * is_dad_w
				p.y += breath * -2.5 * (1.0 - d_leg) * is_dad_w
				if d_leg_l > 0.01:
					var kt: float = clampf((v - 0.54) / 0.46, 0.0, 1.0)
					p.y -= maxf(0.0, stride_s) * 28.0 * kt * _walk_blend * d_leg_l
					p.x += stride_s * 8.0 * kt * _walk_blend * d_leg_l
				if d_leg_r > 0.01:
					var kt: float = clampf((v - 0.54) / 0.46, 0.0, 1.0)
					p.y -= maxf(0.0, -stride_s) * 28.0 * kt * _walk_blend * d_leg_r
					p.x -= stride_s * 8.0 * kt * _walk_blend * d_leg_r
				if d_head > 0.01:
					var d_neck := Vector2(-0.16 * w, -0.77 * h)
					p = p.lerp(_rot_around(p, d_neck, head_nod * 0.8), d_head)

			# Criança (direita, centro u=0.72) — passo pequeno mais rápido + leve tremor de frio!
			if is_child_w > 0.01:
				var c_phase: float = _walk_phase * 1.35 + 1.1
				var cs: float = sin(c_phase)
				var c_leg: float = _smooth(0.72, 0.78, v)
				var c_leg_l: float = _smooth(0.74, 0.68, u) * c_leg * is_child_w
				var c_leg_r: float = _smooth(0.70, 0.77, u) * c_leg * is_child_w
				p.y += absf(cs) * -6.5 * _walk_blend * is_child_w
				p.x += sin(_time * 18.0) * 1.4 * is_child_w # leve tremor da criança doente
				p.y += sin(_time * 3.2) * -1.8 * (1.0 - c_leg) * is_child_w
				if c_leg_l > 0.01:
					var kt: float = clampf((v - 0.74) / 0.26, 0.0, 1.0)
					p.y -= maxf(0.0, cs) * 18.0 * kt * _walk_blend * c_leg_l
				if c_leg_r > 0.01:
					var kt: float = clampf((v - 0.74) / 0.26, 0.0, 1.0)
					p.y -= maxf(0.0, -cs) * 18.0 * kt * _walk_blend * c_leg_r

		_verts[k] = p

	_mesh_poly.polygon = _verts


func _process(delta: float) -> void:
	_time += delta
	var walking: bool = (mode == RigMode.WALKING or mode == RigMode.BOARDING)
	_walk_blend = lerpf(_walk_blend, 1.0 if walking else 0.0, clampf(delta * 9.0, 0.0, 1.0))
	_reject_blend = lerpf(_reject_blend, 1.0 if mode == RigMode.REJECTED_GLASS else 0.0, clampf(delta * 10.0, 0.0, 1.0))
	_talk_blend = lerpf(_talk_blend, 1.0 if is_talking else 0.0, clampf(delta * 9.0, 0.0, 1.0))
	if _walk_blend > 0.01:
		_walk_phase += delta * 10.6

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

	if silhouette_mix > 0.55:
		return

	var vis_alpha: float = clampf(1.0 - silhouette_mix * 1.5, 0.0, 1.0)
	var fx: float = (-52.0 if _is_pair_sprite else 0.0) + _head_offset_cur.x
	var eye_y: float = -_target_h * (0.845 if _is_pair_sprite else 0.865) + _head_offset_cur.y
	var nose_y: float = eye_y + 10.0
	var mouth_y: float = eye_y + 19.0
	var neck_y: float = eye_y + 32.0
	var chest_y: float = eye_y + 76.0

	# Piscada natural nos olhos (traz vida imediata mesmo parado!)
	var blink_t: float = fmod(_time + float(absi(resident.id.hash()) % 5) * 0.7, 4.4)
	if blink_t > 4.24 and not _has_sign("red_eyes"):
		draw_line(Vector2(fx - 13.0, eye_y), Vector2(fx - 4.0, eye_y), Color(0.10, 0.08, 0.07, 0.82 * vis_alpha), 3.0)
		draw_line(Vector2(fx + 4.0, eye_y), Vector2(fx + 13.0, eye_y), Color(0.10, 0.08, 0.07, 0.82 * vis_alpha), 3.0)

	# Boca animada abrindo e fechando durante fala / interrogatório!
	if is_talking:
		var m_open: float = maxf(0.0, sin(_time * 22.0)) * 5.2
		if m_open > 0.8:
			draw_rect(Rect2(fx - 5.5, mouth_y - 1.5, 11.0, m_open), Color(0.12, 0.04, 0.04, 0.88 * vis_alpha))

	# === SINTOMAS GRAVES DE CONTAMINAÇÃO (QUARANTINE ZONE — BEM VISÍVEIS NO ZOOM!) ===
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

	# Passaporte físico estendido
	if mode == RigMode.WAITING and not _is_pair_sprite:
		var pass_pos := Vector2(fx + 42.0, chest_y + 38.0 + sin(_time * 2.6) * 2.5)
		draw_rect(Rect2(pass_pos.x - 13.0, pass_pos.y - 10.0, 26.0, 18.0), Color(0.76, 0.72, 0.60, vis_alpha))
		draw_rect(Rect2(pass_pos.x - 13.0, pass_pos.y - 10.0, 26.0, 18.0), Color(0.18, 0.16, 0.14, vis_alpha), false, 1.5)
		draw_rect(Rect2(pass_pos.x - 10.0, pass_pos.y - 6.0, 10.0, 4.5), Color(0.24, 0.56, 0.36, vis_alpha))


func draw_ellipse_shadow(center: Vector2, rx: float, ry: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in range(20):
		var a: float = float(i) * TAU / 20.0
		pts.append(center + Vector2(cos(a) * rx, sin(a) * ry))
	draw_colored_polygon(pts, col)
