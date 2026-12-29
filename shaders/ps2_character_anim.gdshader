shader_type canvas_item;

// Shader de animação + iluminação PS1/PS2 para sprites de corpo inteiro na Fase 1:
// - Passo real alternado das pernas esquerda/direita e balanço do tronco ao caminhar
// - Respiração contínua, tosse, tremor nervoso e leve aceno ao falar
// - Integração com a névoa/silhueta da estação e variação sutil de roupa por cidadão

uniform float walk_amount : hint_range(0.0, 1.0) = 0.0;
uniform float walk_phase = 0.0;
uniform float breath_phase = 0.0;
uniform float tremor_amount : hint_range(0.0, 1.0) = 0.0;
uniform float cough_amount : hint_range(0.0, 1.0) = 0.0;
uniform float silhouette_mix : hint_range(0.0, 1.0) = 0.0;
uniform float light_flicker : hint_range(0.3, 1.3) = 1.0;
uniform float sick_green : hint_range(0.0, 1.0) = 0.0;
uniform vec3 coat_tint : source_color = vec3(1.0, 1.0, 1.0);
uniform float coat_tint_mix : hint_range(0.0, 0.55) = 0.0;
uniform float is_pair_sprite : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 uv = UV;

	// 1) Animação de passo real nas pernas (UV.y > 0.54) e balanço do tronco
	float leg_mask = smoothstep(0.50, 0.62, uv.y);
	float torso_mask = smoothstep(0.18, 0.30, uv.y) * (1.0 - leg_mask);
	float head_mask = 1.0 - smoothstep(0.16, 0.24, uv.y);

	// Lado esquerdo vs direito alternam passo vertical e horizontalmente!
	float center_x = mix(0.50, 0.35, is_pair_sprite);
	float side = sign(uv.x - center_x);
	float stride_lift = max(0.0, sin(walk_phase) * side) * 0.026 * walk_amount * leg_mask;
	float stride_shift = sin(walk_phase) * side * 0.008 * walk_amount * leg_mask;

	// Balanço dos ombros / braços em contra-fase
	float sway_x = -sin(walk_phase) * 0.010 * walk_amount * (torso_mask + head_mask * 0.5);
	float arm_swing = sin(walk_phase) * side * 0.014 * walk_amount * torso_mask * smoothstep(0.14, 0.26, abs(uv.x - center_x));

	// Respiração sutil + tosse + tremor nervoso (Quarantine Zone!)
	float breath = sin(breath_phase) * 0.0038 * (torso_mask + head_mask * 0.45);
	float cough_drop = cough_amount * 0.018 * (head_mask + torso_mask * 0.6);
	float trem_x = sin(TIME * 46.0 + uv.y * 12.0) * 0.0045 * tremor_amount;
	float trem_y = cos(TIME * 39.0) * 0.0025 * tremor_amount;

	vec2 anim_uv = uv;
	anim_uv.x += stride_shift + sway_x + trem_x;
	anim_uv.y += stride_lift + arm_swing + breath + cough_drop + trem_y;

	vec4 col = vec4(0.0);
	if (anim_uv.x >= 0.0 && anim_uv.x <= 1.0 && anim_uv.y >= 0.0 && anim_uv.y <= 1.0) {
		col = texture(TEXTURE, anim_uv);
	}

	// 2) Variação sutil da cor da roupa abaixo do pescoço (mantém pele/rosto natural!)
	float clothing_zone = smoothstep(0.20, 0.28, uv.y) * (1.0 - smoothstep(0.86, 0.93, uv.y));
	float is_skin = step(0.055, col.r - col.b) * step(0.42, col.r) * step(col.g, col.r);
	float tint_w = coat_tint_mix * clothing_zone * (1.0 - is_skin * 0.85);
	col.rgb = mix(col.rgb, col.rgb * coat_tint * 1.18, tint_w);

	// 3) Sintoma Quarantine Zone: palidez esverdeada na pele / rosto
	if (sick_green > 0.01) {
		float face_w = smoothstep(0.28, 0.06, uv.y) * is_skin + 0.25 * (1.0 - clothing_zone);
		vec3 sick_col = vec3(col.r * 0.78, col.g * 1.08 + 0.04, col.b * 0.76);
		col.rgb = mix(col.rgb, sick_col, clamp(face_w * sick_green * 0.72, 0.0, 0.72));
	}

	// 4) Iluminação ambiente fria de estação + leve rim-light de porta + névoa de silhueta
	float top_light = mix(1.08, 0.76, uv.y);
	col.rgb *= top_light * light_flicker;
	// Mistura sombria de névoa quando o sobrevivente está longe no túnel
	vec3 fog_sil = vec3(0.035, 0.042, 0.045);
	col.rgb = mix(col.rgb, fog_sil, clamp(silhouette_mix, 0.0, 1.0));

	COLOR = col;
}
