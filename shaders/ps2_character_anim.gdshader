shader_type canvas_item;

// Shader PS1/PS2 de iluminação, tint de roupas, palidez de contaminação e névoa de túnel
// aplicado sobre a malha articulada (Polygon2D) de GateCharacterRig.

uniform float silhouette_mix : hint_range(0.0, 1.0) = 0.0;
uniform float light_flicker : hint_range(0.3, 1.3) = 1.0;
uniform float sick_green : hint_range(0.0, 1.0) = 0.0;
uniform vec3 coat_tint : source_color = vec3(1.0, 1.0, 1.0);
uniform float coat_tint_mix : hint_range(0.0, 0.55) = 0.0;
uniform float walk_amount : hint_range(0.0, 1.0) = 0.0;
uniform float walk_phase = 0.0;
uniform float is_pair_sprite : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 uv = UV;
	vec4 col = texture(TEXTURE, uv);
	if (col.a < 0.02) {
		discard;
	}

	// 1) Variação sutil da cor da roupa abaixo do pescoço (mantém pele/rosto natural!)
	float clothing_zone = smoothstep(0.20, 0.28, uv.y) * (1.0 - smoothstep(0.86, 0.93, uv.y));
	float is_skin = step(0.055, col.r - col.b) * step(0.42, col.r) * step(col.g, col.r);
	float tint_w = coat_tint_mix * clothing_zone * (1.0 - is_skin * 0.85);
	col.rgb = mix(col.rgb, col.rgb * coat_tint * 1.18, tint_w);

	// 2) Sintoma Quarantine Zone: palidez esverdeada na pele / rosto
	if (sick_green > 0.01) {
		float face_w = smoothstep(0.28, 0.06, uv.y) * is_skin + 0.25 * (1.0 - clothing_zone);
		vec3 sick_col = vec3(col.r * 0.78, col.g * 1.08 + 0.04, col.b * 0.76);
		col.rgb = mix(col.rgb, sick_col, clamp(face_w * sick_green * 0.72, 0.0, 0.72));
	}

	// 3) Sombreamento dinâmico de profundidade nas pernas durante o passo (perna à frente ilumina, atrás escurece!)
	float leg_mask = smoothstep(0.52, 0.64, uv.y);
	float center_x = mix(0.50, 0.34, is_pair_sprite);
	float side = sign(uv.x - center_x);
	float step_shade = 1.0 + sin(walk_phase) * side * 0.14 * walk_amount * leg_mask;

	// 4) Iluminação ambiente fria de estação + névoa de silhueta
	float top_light = mix(1.08, 0.76, uv.y);
	col.rgb *= top_light * step_shade * light_flicker;
	vec3 fog_sil = vec3(0.035, 0.042, 0.045);
	col.rgb = mix(col.rgb, fog_sil, clamp(silhouette_mix, 0.0, 1.0));

	COLOR = col;
}
