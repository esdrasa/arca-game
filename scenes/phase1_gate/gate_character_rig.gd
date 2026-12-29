class_name GateCharacterRig
extends Node2D

## Rig 2D articulado em proporção humana (recorte 100% limpo sem fundo/halo)
## para o vagão da Fase 1:
## - Caminhada real com pernas e braços articulados + balanço de passos
## - Estende o passaporte ao chegar na porta; pressiona as mãos no vidro se barrado
## - Sinais visuais inspecionáveis estilo "Quarantine Zone" no rosto, olhos, pescoço e gola!

enum RigMode { WALKING, WAITING, BOARDING, REJECTED_GLASS }

var resident: ResidentData
var mode: RigMode = RigMode.WAITING
var silhouette_mix: float = 0.0 # 1.0 = silhueta escura ao fundo na neblina, 0.0 = iluminado na porta
var light_flicker: float = 1.0
var is_talking: bool = false

var _time: float = 0.0
var _cough_phase: float = 0.0


func set_resident(r: ResidentData) -> void:
	resident = r
	_cough_phase = 0.0
	queue_redraw()


func _process(delta: float) -> void:
	_time += delta
	if resident != null and (resident.visual_signs.has("mouth_bleed") or resident.has_trait("contaminated")):
		_cough_phase = fmod(_time, 4.6)
	else:
		_cough_phase = 0.0
	queue_redraw()


func _shade(col: Color) -> Color:
	var lit := Color(col.r * light_flicker, col.g * light_flicker, col.b * light_flicker, col.a)
	return lit.lerp(Color(0.03, 0.035, 0.04, col.a), clampf(silhouette_mix, 0.0, 1.0))


func _has_sign(sign_name: String) -> bool:
	return resident != null and resident.visual_signs.has(sign_name)


func _draw() -> void:
	if resident == null:
		return

	# Origem (0, 0) = pés do personagem no chão; altura total ~285 px na escala 1.0
	var walking: bool = (mode == RigMode.WALKING or mode == RigMode.BOARDING)
	var rejected: bool = (mode == RigMode.REJECTED_GLASS)
	var coughing: bool = (mode == RigMode.WAITING and _cough_phase > 3.7 and _cough_phase < 4.35)
	var tremor_x: float = sin(_time * 42.0) * 2.2 if _has_sign("tremor") else 0.0
	var tremor_y: float = cos(_time * 36.0) * 1.4 if _has_sign("tremor") else 0.0

	var stride: float = sin(_time * 10.5) if walking else 0.0
	var step_bob: float = absf(sin(_time * 10.5)) * -9.0 if walking else sin(_time * 2.3) * 2.2
	var cough_hunch: float = sin((_cough_phase - 3.7) * 9.5) * 7.0 if coughing else 0.0

	var hip_y: float = -126.0 + step_bob + cough_hunch * 0.4
	var torso_top_y: float = -212.0 + step_bob + cough_hunch
	var head_cy: float = -246.0 + step_bob + cough_hunch * 1.15
	var cx: float = tremor_x

	# Paleta sombria coerente com o ambiente
	var suit: Color = _shade(resident.suit_color.darkened(0.18))
	var suit_dark: Color = _shade(resident.suit_color.darkened(0.42))
	var pants: Color = _shade(resident.suit_color.darkened(0.52))
	var accent: Color = _shade(resident.accent_color.darkened(0.08))
	var hair: Color = _shade(resident.hair_color)
	var skin_raw: Color = resident.skin_color
	if _has_sign("green_tint"):
		skin_raw = skin_raw.lerp(Color(0.56, 0.72, 0.50), 0.48)
	elif _has_sign("tired_eyes") or resident.has_trait("terminal_illness"):
		skin_raw = skin_raw.lerp(Color(0.76, 0.76, 0.74), 0.28)
	var skin: Color = _shade(skin_raw)
	var skin_shadow: Color = _shade(skin_raw.darkened(0.24))

	# Sombra no chão molhado
	draw_circle(Vector2(cx, 2.0), 46.0, Color(0.0, 0.0, 0.0, 0.42))

	# === PERNAS ARTICULADAS (passada real durante caminhada/embarque!) ===
	var l_foot_y: float = 0.0 - maxf(0.0, stride) * 16.0
	var r_foot_y: float = 0.0 - maxf(0.0, -stride) * 16.0
	var l_knee_x: float = cx - 18.0 + stride * 10.0
	var r_knee_x: float = cx + 18.0 - stride * 10.0
	var l_knee_y: float = lerpf(hip_y, l_foot_y, 0.52) - maxf(0.0, stride) * 5.0
	var r_knee_y: float = lerpf(hip_y, r_foot_y, 0.52) - maxf(0.0, -stride) * 5.0

	# Perna traseira primeiro para profundidade
	_draw_limb(Vector2(cx - 17.0, hip_y), Vector2(l_knee_x, l_knee_y), 22.0, pants.darkened(0.1))
	_draw_limb(Vector2(l_knee_x, l_knee_y), Vector2(cx - 19.0 + stride * 14.0, l_foot_y - 6.0), 18.0, pants)
	draw_rect(Rect2(cx - 32.0 + stride * 14.0, l_foot_y - 12.0, 26.0, 12.0), _shade(Color(0.12, 0.11, 0.10)))

	_draw_limb(Vector2(cx + 17.0, hip_y), Vector2(r_knee_x, r_knee_y), 22.0, pants)
	_draw_limb(Vector2(r_knee_x, r_knee_y), Vector2(cx + 19.0 - stride * 14.0, r_foot_y - 6.0), 18.0, pants.lightened(0.05))
	draw_rect(Rect2(cx + 6.0 - stride * 14.0, r_foot_y - 12.0, 26.0, 12.0), _shade(Color(0.14, 0.12, 0.11)))

	# Violão atrás das costas (para artistas)
	if resident.has_guitar:
		_draw_limb(Vector2(cx - 26.0, torso_top_y + 42.0), Vector2(cx + 42.0, torso_top_y - 46.0), 12.0, _shade(Color(0.45, 0.25, 0.12)))
		draw_circle(Vector2(cx - 28.0, torso_top_y + 54.0), 26.0, _shade(Color(0.52, 0.30, 0.14)))

	# === TRONCO / CASACO COM LAPELAS E SOMBREAMENTO ===
	var torso_poly := PackedVector2Array([
		Vector2(cx - 46.0, torso_top_y + 6.0),
		Vector2(cx + 46.0, torso_top_y + 6.0),
		Vector2(cx + 40.0, hip_y + 18.0),
		Vector2(cx - 40.0, hip_y + 18.0)
	])
	draw_colored_polygon(torso_poly, suit)
	# Sombras laterais do casaco (volume PS1/PS2!)
	draw_colored_polygon(PackedVector2Array([
		Vector2(cx - 46.0, torso_top_y + 6.0),
		Vector2(cx - 24.0, torso_top_y + 6.0),
		Vector2(cx - 22.0, hip_y + 18.0),
		Vector2(cx - 40.0, hip_y + 18.0)
	]), suit_dark)
	draw_colored_polygon(PackedVector2Array([
		Vector2(cx + 24.0, torso_top_y + 6.0),
		Vector2(cx + 46.0, torso_top_y + 6.0),
		Vector2(cx + 40.0, hip_y + 18.0),
		Vector2(cx + 22.0, hip_y + 18.0)
	]), suit_dark)

	# Camisa interna em V + gola + detalhes de profissão
	draw_colored_polygon(PackedVector2Array([
		Vector2(cx - 14.0, torso_top_y + 4.0),
		Vector2(cx + 14.0, torso_top_y + 4.0),
		Vector2(cx, torso_top_y + 42.0)
	]), _shade(Color(0.70, 0.69, 0.64)))
	draw_line(Vector2(cx - 14.0, torso_top_y + 4.0), Vector2(cx, torso_top_y + 42.0), suit_dark, 3.0)
	draw_line(Vector2(cx + 14.0, torso_top_y + 4.0), Vector2(cx, torso_top_y + 42.0), suit_dark, 3.0)
	# Gravata / crachá / estetoscópio / detalhe
	draw_rect(Rect2(cx - 4.0, torso_top_y + 18.0, 8.0, 26.0), accent)
	if resident.profession_tag == "medic":
		draw_arc(Vector2(cx, torso_top_y + 22.0), 20.0, 0.15, PI - 0.15, 16, _shade(Color(0.18, 0.18, 0.20)), 3.5)
		draw_circle(Vector2(cx + 16.0, torso_top_y + 36.0), 5.0, _shade(Color(0.72, 0.76, 0.80)))
	elif resident.profession_tag == "nuclear_scientist":
		draw_rect(Rect2(cx + 14.0, torso_top_y + 24.0, 14.0, 18.0), _shade(Color(0.88, 0.72, 0.18)))
		draw_rect(Rect2(cx + 17.0, torso_top_y + 28.0, 8.0, 6.0), _shade(Color(0.12, 0.12, 0.12)))

	# PISTA DE ESPIÃO: Dispositivo metálico oculto espiando do bolso interno do casaco!
	if _has_sign("concealed_device") and silhouette_mix < 0.55:
		draw_rect(Rect2(cx - 32.0, torso_top_y + 34.0, 13.0, 22.0), _shade(Color(0.14, 0.16, 0.18)))
		draw_line(Vector2(cx - 26.0, torso_top_y + 34.0), Vector2(cx - 26.0, torso_top_y + 20.0), _shade(Color(0.42, 0.44, 0.46)), 2.0)
		var led_a: float = 0.35 + 0.65 * (0.5 + 0.5 * sin(_time * 8.0))
		draw_circle(Vector2(cx - 26.0, torso_top_y + 40.0), 2.5, Color(0.98, 0.24, 0.20, led_a))

	# === BRAÇOS ARTICULADOS ===
	var l_shoulder := Vector2(cx - 42.0, torso_top_y + 18.0)
	var r_shoulder := Vector2(cx + 42.0, torso_top_y + 18.0)

	if rejected:
		# Ambas as mãos batendo/pressionando o vidro da porta fechada!
		var l_hand := Vector2(cx - 50.0, head_cy + 14.0 + sin(_time * 18.0) * 3.0)
		var r_hand := Vector2(cx + 50.0, head_cy + 14.0 + cos(_time * 18.0) * 3.0)
		_draw_limb(l_shoulder, Vector2(cx - 58.0, torso_top_y + 46.0), 17.0, suit_dark)
		_draw_limb(Vector2(cx - 58.0, torso_top_y + 46.0), l_hand, 14.0, suit)
		draw_circle(l_hand, 10.0, skin)
		_draw_limb(r_shoulder, Vector2(cx + 58.0, torso_top_y + 46.0), 17.0, suit_dark)
		_draw_limb(Vector2(cx + 58.0, torso_top_y + 46.0), r_hand, 14.0, suit)
		draw_circle(r_hand, 10.0, skin)
	elif walking:
		# Balanço natural dos braços durante caminhada
		var l_elbow := l_shoulder + Vector2(-8.0, 38.0 - stride * 12.0)
		var l_hand := l_elbow + Vector2(-4.0, 34.0 - stride * 16.0)
		var r_elbow := r_shoulder + Vector2(8.0, 38.0 + stride * 12.0)
		var r_hand := r_elbow + Vector2(4.0, 34.0 + stride * 16.0)
		_draw_limb(l_shoulder, l_elbow, 17.0, suit_dark)
		_draw_limb(l_elbow, l_hand, 14.0, suit)
		draw_circle(l_hand, 8.0, skin)
		_draw_limb(r_shoulder, r_elbow, 17.0, suit_dark)
		_draw_limb(r_elbow, r_hand, 14.0, suit)
		draw_circle(r_hand, 8.0, skin)
	else:
		# PARADO NA PORTA: braço esquerdo relaxado (ou cobrindo boca ao tossir),
		# braço direito ESTENDIDO OFERECENDO O PASSAPORTE (igual Last Route!)
		var l_elbow := l_shoulder + Vector2(-10.0, 40.0)
		var l_hand := l_elbow + Vector2(2.0, 36.0)
		if coughing:
			l_elbow = l_shoulder + Vector2(-14.0, 12.0)
			l_hand = Vector2(cx - 4.0, head_cy + 20.0)
		_draw_limb(l_shoulder, l_elbow, 17.0, suit_dark)
		_draw_limb(l_elbow, l_hand, 14.0, suit)
		draw_circle(l_hand, 8.0, skin)

		# Braço direito oferecendo o documento/passe para o jogador!
		var pass_jitter := Vector2(tremor_x * 1.4, tremor_y * 1.4 + sin(_time * 2.6) * 2.0)
		var r_elbow := r_shoulder + Vector2(14.0, 34.0)
		var r_hand := Vector2(cx + 26.0, torso_top_y + 52.0) + pass_jitter
		_draw_limb(r_shoulder, r_elbow, 17.0, suit_dark)
		_draw_limb(r_elbow, r_hand, 14.0, suit)
		# Cartão / Passaporte na mão estendida
		draw_rect(Rect2(r_hand.x - 16.0, r_hand.y - 12.0, 26.0, 18.0), _shade(Color(0.84, 0.80, 0.68)))
		draw_rect(Rect2(r_hand.x - 13.0, r_hand.y - 8.0, 10.0, 4.0), _shade(Color(0.32, 0.56, 0.44)))
		draw_circle(r_hand + Vector2(6.0, 2.0), 8.5, skin)

	# === PESCOÇO (com sinais visuais de radiação ou fio oculto!) ===
	draw_rect(Rect2(cx - 12.0, head_cy + 24.0, 24.0, 22.0), skin_shadow)
	if _has_sign("neck_rash") and silhouette_mix < 0.6:
		# Manchas/queimaduras avermelhadas e esverdeadas de radiação no pescoço!
		draw_circle(Vector2(cx - 4.0, head_cy + 34.0), 5.0, _shade(Color(0.68, 0.22, 0.20, 0.85)))
		draw_circle(Vector2(cx + 5.0, head_cy + 39.0), 4.0, _shade(Color(0.45, 0.62, 0.26, 0.85)))
		draw_circle(Vector2(cx + 2.0, head_cy + 32.0), 3.0, _shade(Color(0.76, 0.26, 0.22, 0.85)))
	if _has_sign("hidden_wire") and silhouette_mix < 0.6:
		# Fio espiralado preto de transmissor saindo atrás da orelha para dentro da gola!
		draw_line(Vector2(cx + 24.0, head_cy + 4.0), Vector2(cx + 18.0, head_cy + 28.0), _shade(Color(0.08, 0.08, 0.09)), 2.5)
		draw_line(Vector2(cx + 18.0, head_cy + 28.0), Vector2(cx + 10.0, torso_top_y + 12.0), _shade(Color(0.08, 0.08, 0.09)), 2.5)
		draw_circle(Vector2(cx + 24.0, head_cy + 4.0), 3.0, _shade(Color(0.22, 0.24, 0.26)))

	# === CABEÇA E ROSTO DETALHADO (inspecionável no Zoom!) ===
	# Orelhas
	draw_circle(Vector2(cx - 26.0, head_cy + 2.0), 6.0, skin_shadow)
	draw_circle(Vector2(cx + 26.0, head_cy + 2.0), 6.0, skin_shadow)
	# Crânio e maxilar
	draw_circle(Vector2(cx, head_cy - 4.0), 27.0, skin)
	draw_colored_polygon(PackedVector2Array([
		Vector2(cx - 25.0, head_cy - 2.0),
		Vector2(cx + 25.0, head_cy - 2.0),
		Vector2(cx + 18.0, head_cy + 24.0),
		Vector2(cx, head_cy + 30.0),
		Vector2(cx - 18.0, head_cy + 24.0)
	]), skin)
	# Sombreamento lateral do rosto
	draw_arc(Vector2(cx, head_cy), 25.0, 0.2, PI - 0.2, 16, skin_shadow, 3.0)

	# Cabelo
	draw_circle(Vector2(cx, head_cy - 14.0), 27.0, hair)
	draw_rect(Rect2(cx - 28.0, head_cy - 24.0, 56.0, 18.0), hair)
	draw_rect(Rect2(cx - 28.0, head_cy - 10.0, 6.0, 22.0), hair)
	draw_rect(Rect2(cx + 22.0, head_cy - 10.0, 6.0, 22.0), hair)
	# Recorta testa limpa abaixo da franja
	draw_rect(Rect2(cx - 22.0, head_cy - 16.0, 44.0, 24.0), skin)

	if resident.has_hat:
		draw_rect(Rect2(cx - 32.0, head_cy - 28.0, 64.0, 9.0), suit_dark)
		draw_rect(Rect2(cx - 26.0, head_cy - 44.0, 52.0, 18.0), suit)
		draw_rect(Rect2(cx - 8.0, head_cy - 38.0, 16.0, 6.0), accent)

	# === SINAIS FACIAIS DE PELE (Quarantine Zone) ===
	if silhouette_mix < 0.6:
		if _has_sign("freckles"):
			# Sardas benignas
			for fp in [Vector2(-12, 6), Vector2(-8, 9), Vector2(-15, 10), Vector2(10, 6), Vector2(14, 9), Vector2(8, 10)]:
				draw_circle(Vector2(cx + fp.x, head_cy + fp.y), 1.4, _shade(Color(0.52, 0.32, 0.22, 0.75)))
		if _has_sign("minor_bruise"):
			# Hematoma benigno na bochecha
			draw_circle(Vector2(cx - 14.0, head_cy + 10.0), 5.5, _shade(Color(0.46, 0.32, 0.48, 0.55)))
		if _has_sign("neck_rash"):
			draw_circle(Vector2(cx + 15.0, head_cy + 12.0), 4.0, _shade(Color(0.68, 0.24, 0.20, 0.75)))
		if _has_sign("cold_sweat"):
			var drop_y: float = head_cy - 8.0 + fmod(_time * 16.0, 24.0)
			draw_circle(Vector2(cx + 19.0, drop_y), 2.2, _shade(Color(0.72, 0.88, 0.96, 0.85)))

	# === OLHOS (esclera vermelha, cansada, olhos desviando de espião ou normais!) ===
	var blinking: bool = fmod(_time, 4.4) > 4.26 and not rejected
	var sclera_col: Color = _shade(Color(0.90, 0.90, 0.88))
	if _has_sign("red_eyes"):
		sclera_col = _shade(Color(0.92, 0.22, 0.20)) # Sintoma grave Quarantine Zone!
	elif _has_sign("tired_eyes"):
		sclera_col = _shade(Color(0.88, 0.84, 0.66)) # Cansaço benigno

	# Olheiras se cansado ou contaminado
	if _has_sign("tired_eyes") or _has_sign("green_tint") or _has_sign("red_eyes"):
		draw_rect(Rect2(cx - 17.0, head_cy + 2.0, 12.0, 3.5), _shade(Color(0.32, 0.24, 0.28, 0.65)))
		draw_rect(Rect2(cx + 5.0, head_cy + 2.0, 12.0, 3.5), _shade(Color(0.32, 0.24, 0.28, 0.65)))

	# Movimento de pupila (espiões desviam os olhos nervosamente para os lados!)
	var gaze_x: float = 0.0
	if _has_sign("shifty_eyes"):
		var phase: float = fmod(_time, 3.2)
		if phase < 0.7:
			gaze_x = -3.0
		elif phase > 1.6 and phase < 2.3:
			gaze_x = 3.0

	if blinking:
		draw_line(Vector2(cx - 16.0, head_cy - 1.0), Vector2(cx - 5.0, head_cy - 1.0), _shade(Color(0.14, 0.10, 0.10)), 2.5)
		draw_line(Vector2(cx + 5.0, head_cy - 1.0), Vector2(cx + 16.0, head_cy - 1.0), _shade(Color(0.14, 0.10, 0.10)), 2.5)
	else:
		# Esclera
		draw_rect(Rect2(cx - 16.0, head_cy - 4.0, 11.0, 6.0), sclera_col)
		draw_rect(Rect2(cx + 5.0, head_cy - 4.0, 11.0, 6.0), sclera_col)
		# Pupilas
		draw_circle(Vector2(cx - 10.5 + gaze_x, head_cy - 1.0), 2.6, _shade(Color(0.08, 0.08, 0.10)))
		draw_circle(Vector2(cx + 10.5 + gaze_x, head_cy - 1.0), 2.6, _shade(Color(0.08, 0.08, 0.10)))

	# Sobrancelhas (franzidas com raiva se barrado atrás do vidro!)
	var brow_tilt: float = 4.0 if rejected else 0.0
	draw_line(Vector2(cx - 17.0, head_cy - 9.0 - brow_tilt * 0.4), Vector2(cx - 4.0, head_cy - 9.0 + brow_tilt), hair, 2.8)
	draw_line(Vector2(cx + 4.0, head_cy - 9.0 + brow_tilt), Vector2(cx + 17.0, head_cy - 9.0 - brow_tilt * 0.4), hair, 2.8)

	# Óculos
	if resident.has_glasses:
		draw_rect(Rect2(cx - 18.0, head_cy - 6.0, 15.0, 10.0), Color(0.75, 0.90, 0.95, 0.18))
		draw_rect(Rect2(cx + 3.0, head_cy - 6.0, 15.0, 10.0), Color(0.75, 0.90, 0.95, 0.18))
		draw_rect(Rect2(cx - 18.0, head_cy - 6.0, 15.0, 10.0), _shade(Color(0.14, 0.16, 0.18)), false, 2.0)
		draw_rect(Rect2(cx + 3.0, head_cy - 6.0, 15.0, 10.0), _shade(Color(0.14, 0.16, 0.18)), false, 2.0)
		draw_line(Vector2(cx - 3.0, head_cy - 2.0), Vector2(cx + 3.0, head_cy - 2.0), _shade(Color(0.14, 0.16, 0.18)), 2.0)

	# Nariz (+ pequeno sangramento nasal benigno!)
	draw_line(Vector2(cx, head_cy - 1.0), Vector2(cx - 2.0, head_cy + 9.0), skin_shadow, 2.0)
	draw_line(Vector2(cx - 2.0, head_cy + 9.0), Vector2(cx + 3.0, head_cy + 9.0), skin_shadow, 2.0)
	if _has_sign("minor_nosebleed") and silhouette_mix < 0.6:
		draw_line(Vector2(cx + 2.0, head_cy + 9.0), Vector2(cx + 2.5, head_cy + 15.0), _shade(Color(0.78, 0.14, 0.14)), 2.0)

	# Boca (gritando atrás do vidro, falando ou com sangramento na boca!)
	if rejected:
		draw_rect(Rect2(cx - 9.0, head_cy + 14.0, 18.0, 11.0), _shade(Color(0.14, 0.04, 0.05)))
		draw_rect(Rect2(cx - 7.0, head_cy + 14.0, 14.0, 3.0), _shade(Color(0.84, 0.82, 0.78)))
	elif is_talking and sin(_time * 16.0) > 0.0:
		draw_rect(Rect2(cx - 6.0, head_cy + 16.0, 12.0, 6.0), _shade(Color(0.20, 0.08, 0.08)))
	else:
		draw_line(Vector2(cx - 8.0, head_cy + 18.0), Vector2(cx + 8.0, head_cy + 18.0), _shade(Color(0.38, 0.20, 0.18)), 2.5)

	if _has_sign("mouth_bleed") and silhouette_mix < 0.6:
		# Sangramento escorrendo do canto da boca (sintoma suspeito grave!)
		draw_line(Vector2(cx + 6.0, head_cy + 18.0), Vector2(cx + 7.5, head_cy + 28.0), _shade(Color(0.76, 0.10, 0.12)), 2.5)
		draw_circle(Vector2(cx + 7.5, head_cy + 28.0), 2.0, _shade(Color(0.76, 0.10, 0.12)))

	# === CRIANÇA DOENTE AO LADO DO PAI (Sofia ou Pedro) ===
	if resident.is_pair:
		_draw_sick_child(cx + 62.0, step_bob * 0.7, stride)


func _draw_sick_child(child_x: float, bob: float, stride: float) -> void:
	var is_boy: bool = resident.display_name.contains("Pedro")
	var coat: Color = _shade(Color(0.28, 0.38, 0.48) if is_boy else Color(0.48, 0.32, 0.38))
	var c_skin: Color = _shade(Color(0.88, 0.84, 0.80))
	var c_hair: Color = _shade(Color(0.20, 0.14, 0.10))

	# Perninhas
	draw_rect(Rect2(child_x - 10.0 + stride * 4.0, -48.0, 8.0, 48.0), _shade(Color(0.18, 0.18, 0.20)))
	draw_rect(Rect2(child_x + 2.0 - stride * 4.0, -48.0, 8.0, 48.0), _shade(Color(0.18, 0.18, 0.20)))
	# Cobertor / casaco envolvendo a criança
	draw_colored_polygon(PackedVector2Array([
		Vector2(child_x - 24.0, -118.0 + bob),
		Vector2(child_x + 24.0, -118.0 + bob),
		Vector2(child_x + 20.0, -42.0 + bob),
		Vector2(child_x - 20.0, -42.0 + bob)
	]), coat)
	# Pulseira hospitalar branca no pulso!
	draw_rect(Rect2(child_x - 22.0, -86.0 + bob, 9.0, 5.0), _shade(Color(0.92, 0.94, 0.96)))
	# Cabeça pálida
	var cy: float = -138.0 + bob
	draw_circle(Vector2(child_x, cy), 19.0, c_skin)
	draw_rect(Rect2(child_x - 19.0, cy - 18.0, 38.0, 12.0), c_hair)
	draw_circle(Vector2(child_x - 6.0, cy - 1.0), 2.3, _shade(Color(0.10, 0.10, 0.12)))
	draw_circle(Vector2(child_x + 6.0, cy - 1.0), 2.3, _shade(Color(0.10, 0.10, 0.12)))
	draw_line(Vector2(child_x - 4.0, cy + 9.0), Vector2(child_x + 4.0, cy + 9.0), _shade(Color(0.42, 0.26, 0.26)), 2.0)


func _draw_limb(a: Vector2, b: Vector2, thickness: float, col: Color) -> void:
	draw_line(a, b, col, thickness)
	draw_circle(a, thickness * 0.48, col)
	draw_circle(b, thickness * 0.48, col)
