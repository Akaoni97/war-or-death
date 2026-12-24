shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
// Lastre di vetro sporco: quelle rotte restano attaccate al telaio con le punte. INSTANCE_CUSTOM: x 1 = rotta, y seme, zw dove e passato il colpo (da -0.5 a 0.5 sulla lastra).
uniform sampler2D fog_map : filter_linear, repeat_disable, hint_default_white;
uniform sampler2D rumore : filter_linear_mipmap, repeat_enable, hint_default_white;
uniform vec2 map_size = vec2(24.0, 16.0);
varying vec3 wp; varying flat vec4 che; varying flat vec2 g;
float h(float x) { return fract(sin(x * 12.9898 + 4.1) * 43758.5453); }
void vertex() { che = INSTANCE_CUSTOM; wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; g = vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz)); }
void fragment() {
	vec2 p = (UV - 0.5) * vec2(1.0, -1.0) * g; float seen = smoothstep(0.15, 0.85, texture(fog_map, wp.xz / map_size).r);
	vec4 t = texture(rumore, p * 0.8 + che.y * 7.3); float telaio = min(g.x * 0.5 - abs(p.x), g.y * 0.5 - abs(p.y));
	float sporco = 0.55 * smoothstep(0.09, 0.0, telaio + 0.05 * (t.r - 0.5)) + 0.40 * smoothstep(0.50, 0.95, t.r) + 0.30 * smoothstep(0.80, 1.0, texture(rumore, vec2(p.x * 0.7 + che.y, 0.4)).a);
	float f = fract((p.x - p.y * 0.7) * 1.5 + che.y); float riflesso = smoothstep(0.30, 0.34, f) * (1.0 - smoothstep(0.50, 0.54, f)) + 0.6 * smoothstep(0.60, 0.63, f) * (1.0 - smoothstep(0.68, 0.71, f));
	vec3 c = mix(vec3(0.075, 0.120, 0.130), vec3(0.26, 0.265, 0.235), min(sporco, 1.0)) + vec3(0.10, 0.145, 0.16) * riflesso; float a = 0.17 + 0.42 * min(sporco, 1.0) + 0.10 * riflesso;
	if (che.x > 0.5) {   // il buco: raggi tutti diversi attorno al colpo, orlo chiaro, crepe che partono dalle punte
		vec2 d = p - che.zw * g; float n = 13.0; float k = fract(atan(d.y, d.x) / 6.28318 + che.y) * n; float s = floor(k); float q = k - s; float lungo = length(d); float piccolo = min(g.x, g.y);
		float r0 = 0.18 + 0.62 * h(s + che.y * 91.0); float r1 = 0.18 + 0.62 * h(mod(s + 1.0, n) + che.y * 91.0); float raggio = mix(r0, r1, q) * piccolo;
		if (lungo < raggio) discard;
		float orlo = 1.0 - smoothstep(0.0, 0.016, lungo - raggio); float crepa = (1.0 - smoothstep(0.0, 0.007, min(q, 1.0 - q) * 6.28318 / n * lungo)) * (1.0 - smoothstep(0.02, 0.22, lungo - raggio));
		c = mix(c, vec3(0.44, 0.54, 0.55), max(orlo, crepa * 0.7)); a = max(a + 0.08, max(orlo * 0.85, crepa * 0.55));
	}
	float radente = pow(1.0 - abs(dot(NORMAL, VIEW)), 3.0);
	ALBEDO = c * mix(0.25, 1.0, seen); ALPHA = clamp(a + 0.30 * radente, 0.0, 0.92) * mix(0.75, 1.0, seen); ROUGHNESS = 0.14 + 0.5 * min(sporco, 1.0); SPECULAR = 0.55 * seen;
}
