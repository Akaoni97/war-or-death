shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, shadows_disabled, fog_disabled;
// Il pavimento sotto le fiamme: nero di fumo, crepe di brace che respirano e il chiarore attorno. Il disegno va con il posto sul tavolo: due caselle vicine si uniscono.
varying vec2 posto;
float h(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float n(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void vertex() { posto = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz; }
void fragment() {
	float r = length(UV * 2.0 - 1.0); float g = n(posto * 3.1); float g2 = n(posto * 7.3 + 5.0);
	float nero = smoothstep(0.98, 0.42, r + (g - 0.5) * 0.55 + (g2 - 0.5) * 0.25);
	float vena = pow(1.0 - abs(n(posto * 6.4 + g2 * 0.8) * 2.0 - 1.0), 14.0) * smoothstep(0.38, 0.72, n(posto * 2.3 + 8.0)) + pow(g2, 5.0) * 0.55;
	float brace = vena * nero * smoothstep(0.85, 0.25, r) * (0.55 + 0.45 * sin(TIME * 1.7 + g * 9.0));
	float chiaro = exp(-r * r * 3.0) * (0.9 + 0.1 * sin(TIME * 7.0 + posto.x * 3.0)) * nero;
	ALBEDO = vec3(1.0, 0.24, 0.03) * (brace * 0.75 + chiaro * 0.24); ALPHA = nero * 0.86;
}
