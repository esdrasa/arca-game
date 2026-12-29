shader_type canvas_item;

// Shader de Ordered Dithering (Bayer 4x4) + granulado retrô estilo Last Route / PS1-PS2.
// Aplicado apenas sobre a janela do vagão (mantendo textos da UI 100% suaves).

uniform float dither_strength : hint_range(0.0, 0.25) = 0.085;
uniform float color_levels : hint_range(4.0, 32.0) = 14.0;
uniform float pixel_scale : hint_range(1.0, 4.0) = 2.0;
uniform float grain_strength : hint_range(0.0, 0.15) = 0.045;
uniform float vignette_strength : hint_range(0.0, 1.0) = 0.35;

float bayer4(vec2 p) {
	int x = int(mod(p.x, 4.0));
	int y = int(mod(p.y, 4.0));
	int idx = y * 4 + x;
	if (idx == 0) return 0.0 / 16.0;
	if (idx == 1) return 8.0 / 16.0;
	if (idx == 2) return 2.0 / 16.0;
	if (idx == 3) return 10.0 / 16.0;
	if (idx == 4) return 12.0 / 16.0;
	if (idx == 5) return 4.0 / 16.0;
	if (idx == 6) return 14.0 / 16.0;
	if (idx == 7) return 6.0 / 16.0;
	if (idx == 8) return 3.0 / 16.0;
	if (idx == 9) return 11.0 / 16.0;
	if (idx == 10) return 1.0 / 16.0;
	if (idx == 11) return 9.0 / 16.0;
	if (idx == 12) return 15.0 / 16.0;
	if (idx == 13) return 7.0 / 16.0;
	if (idx == 14) return 13.0 / 16.0;
	return 5.0 / 16.0;
}

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void fragment() {
	vec2 tex_size = 1.0 / TEXTURE_PIXEL_SIZE;
	vec2 grid_pos = floor((UV * tex_size) / pixel_scale);
	vec2 snapped_uv = (grid_pos * pixel_scale + pixel_scale * 0.5) / tex_size;

	vec4 col = texture(TEXTURE, snapped_uv);
	float threshold = bayer4(grid_pos) - 0.5;
	vec3 dithered = col.rgb + threshold * dither_strength;
	dithered = floor(dithered * color_levels + 0.5) / color_levels;

	// Grão analógico sutil animado
	float grain = (hash12(grid_pos + fract(TIME * 7.3) * 100.0) - 0.5) * grain_strength;
	dithered += grain;

	// Vinheta escura industrial
	vec2 centered = UV - vec2(0.5);
	float vig = 1.0 - dot(centered, centered) * vignette_strength * 2.2;
	dithered *= clamp(vig, 0.35, 1.0);

	COLOR = vec4(clamp(dithered, 0.0, 1.0), col.a);
}
