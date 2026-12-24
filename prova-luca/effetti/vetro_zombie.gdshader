shader_type spatial;
// Il vetro delle vetrine (FinestreVista). Nebbia uguale a supermercato.gdshader. crepe: 0 sano, 1 incrinato.
render_mode blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
uniform float crepe = 0.0;
uniform sampler2D fog_map : filter_linear, repeat_disable, hint_default_white;
uniform vec2 map_size = vec2(24.0, 18.0);
varying vec3 wp;
float h(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = UV; float seme = h(floor(wp.xz + 0.5));
	// due riflessi in diagonale, il bordo che prende luce, lo sporco in basso
	float d = p.x * 0.9 + p.y * 0.55 + seme * 0.4;
	float lustro = smoothstep(0.03, 0.0, abs(d - 0.62) - 0.055) * 0.55 + smoothstep(0.02, 0.0, abs(d - 0.80) - 0.018) * 0.7;
	float orlo = smoothstep(0.05, 0.0, p.y) + smoothstep(0.02, 0.0, p.x) + smoothstep(0.02, 0.0, 1.0 - p.x);
	float a = 0.20 + 0.24 * lustro + 0.45 * clamp(orlo, 0.0, 1.0) + 0.12 * smoothstep(0.55, 1.0, p.y);
	vec3 c = mix(vec3(0.30, 0.46, 0.50), vec3(0.80, 0.93, 0.95), clamp(lustro + orlo, 0.0, 1.0));
	if (crepe > 0.0) {   // raggi dal punto colpito, e qualche giro di ragnatela
		vec2 q = (p - vec2(0.44 + 0.2 * seme, 0.46)) * vec2(1.55, 1.0); float r = length(q); float g = atan(q.y, q.x) / 6.2832 + 0.5; float n = 13.0; float k = floor(g * n); float s = (g * n - k - 0.5 + 0.35 * (h(vec2(k, seme * 9.0)) - 0.5) + 0.10 * sin(r * 26.0 + k)) / n * 6.2832 * r;
		float raggio = smoothstep(0.011, 0.002, abs(s)) * step(r, 0.30 + 0.55 * h(vec2(k, 3.0)));
		float cerchi = smoothstep(0.012, 0.003, abs(fract(r * 6.5 + 0.35 * h(vec2(k, 7.0))) - 0.5) / 6.5) * step(r, 0.40) * step(0.35, h(vec2(k, floor(r * 6.5))));
		float cr = clamp(raggio + cerchi + smoothstep(0.05, 0.02, r), 0.0, 1.0) * crepe; a = max(a, cr * 0.95); c = mix(c, vec3(0.95, 0.99, 1.0), cr);
	}
	float seen = smoothstep(0.15, 0.85, texture(fog_map, wp.xz / map_size).r);
	ALBEDO = c * mix(0.16, 1.0, seen); ALPHA = a * mix(0.65, 1.0, seen); ROUGHNESS = 0.08; SPECULAR = 0.6; EMISSION = c * c * 0.16 * (0.3 + a) * seen;
}
