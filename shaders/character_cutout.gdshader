shader_type canvas_item;

// Recorta suavemente retratos centralizados em silhueta humana (cabeça + ombros/tronco)
// e mistura do escuro (silhueta ao fundo da neblina) até iluminado na porta do vagão.
// Também respeita PNGs já recortados com canal alfa nativo!

uniform float silhouette_mix : hint_range(0.0, 1.0) = 0.0;
uniform float use_soft_mask : hint_range(0.0, 1.0) = 1.0;
uniform vec4 fog_tint : source_color = vec4(0.04, 0.05, 0.05, 1.0);
uniform float light_flicker : hint_range(0.5, 1.3) = 1.0;

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	float alpha = tex.a;

	if (use_soft_mask > 0.5) {
		// Máscara anatômica suave (cabeça + tronco/ombros) para eliminar bordas retangulares
		vec2 p_head = (UV - vec2(0.5, 0.34)) / vec2(0.24, 0.25);
		float d_head = length(p_head);
		float m_head = 1.0 - smoothstep(0.72, 1.12, d_head);

		vec2 p_body = (UV - vec2(0.5, 0.84)) / vec2(0.42, 0.44);
		float d_body = length(p_body);
		float m_body = 1.0 - smoothstep(0.74, 1.08, d_body);

		// Permite o fundo do tronco tocar a base inferior do recorte
		float bottom_keep = smoothstep(0.48, 0.72, UV.y) * (1.0 - smoothstep(0.24, 0.46, abs(UV.x - 0.5)));
		float mask = clamp(max(max(m_head, m_body), bottom_keep), 0.0, 1.0);

		// Fade bem suave na parte superior e laterais extremas
		mask *= smoothstep(0.04, 0.16, UV.y);
		mask *= smoothstep(0.04, 0.18, UV.x) * smoothstep(0.04, 0.18, 1.0 - UV.x);
		alpha *= mask;
	}

	vec3 lit_rgb = tex.rgb * light_flicker;
	vec3 final_rgb = mix(lit_rgb, fog_tint.rgb, silhouette_mix);
	COLOR = vec4(final_rgb, alpha);
}
