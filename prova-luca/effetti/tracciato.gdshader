shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;
// Lo schermo del monitor dei parametri: battito, respiro e ossigeno che scorrono. INSTANCE_CUSTOM.x seme.
uniform sampler2D fog_map : filter_linear, repeat_disable, hint_default_white;
uniform vec2 map_size = vec2(24.0, 16.0); uniform float tempo = 0.0;   // lo da AmbienteOspedale: il bip cade sul battito
varying flat float seme; varying float visto;
float gob(float x, float c, float l) { return exp(-pow((x - c) / l, 2.0)); }
float battito(float t) { t = fract(t); return 0.16 * gob(t, 0.18, 0.030) - 0.16 * gob(t, 0.275, 0.010) + gob(t, 0.30, 0.012) - 0.30 * gob(t, 0.325, 0.012) + 0.26 * gob(t, 0.52, 0.045); }
float respiro(float t) { return 0.5 + 0.5 * sin(t * 6.283); }
float ossigeno(float t) { t = fract(t); return gob(t, 0.30, 0.10) + 0.45 * gob(t, 0.52, 0.09); }
void vertex() { seme = INSTANCE_CUSTOM.x; visto = textureLod(fog_map, MODEL_MATRIX[3].xz / map_size, 0.0).r; }
float riga(float y, float c, float pendenza) { return 1.0 - smoothstep(0.012, 0.030 + pendenza, abs(y - c)); }
float cifra(vec2 p, float n) { vec2 g = floor(p * vec2(3.0, 5.0)); if (p.x < 0.0 || p.y < 0.0 || p.x > 1.0 || p.y > 1.0) return 0.0; float b = (g.y == 0.0 || g.y == 2.0 || g.y == 4.0) ? 1.0 : 0.0; return max(b, step(0.5, fract(sin(g.x * 3.1 + n * 7.7) * 91.7)) * step(0.5, abs(g.x - 1.0))); }
void fragment() {
	vec2 p = vec2(UV.x, 1.0 - UV.y); float giro = tempo * 0.28 + seme; float penna = fract(giro); float eta = fract(penna - p.x); float t = (floor(giro) - step(penna, p.x)) + p.x; float vivo = smoothstep(0.0, 0.02, eta) * (1.0 - 0.80 * eta) * step(p.x, 0.72);
	float k = 3.6; float e = 0.004; vec3 c = vec3(0.004, 0.018, 0.022) + vec3(0.0, 0.022, 0.024) * (step(0.94, fract(p.x * 12.0)) + step(0.94, fract(p.y * 7.0)));
	float a = battito(t * k); float da = abs(battito((t + e) * k) - a) * 0.9; c += vec3(0.05, 1.0, 0.30) * riga(p.y, 0.68 + 0.22 * a, da * 0.30) * vivo;
	c += vec3(0.10, 0.70, 1.0) * riga(p.y, 0.36 + 0.13 * ossigeno(t * k + 0.1), 0.01) * vivo; c += vec3(1.0, 0.72, 0.10) * riga(p.y, 0.09 + 0.12 * respiro(t * 1.1), 0.0) * vivo;
	float n = floor(tempo * 0.4 + seme * 5.0);
	c += vec3(0.05, 1.0, 0.30) * (cifra((p - vec2(0.77, 0.66)) / vec2(0.08, 0.22), 1.0 + mod(n, 3.0)) + cifra((p - vec2(0.88, 0.66)) / vec2(0.08, 0.22), 4.0)); c += vec3(0.10, 0.70, 1.0) * (cifra((p - vec2(0.77, 0.36)) / vec2(0.08, 0.18), 2.0) + cifra((p - vec2(0.88, 0.36)) / vec2(0.08, 0.18), 6.0 + mod(n, 2.0))); c += vec3(1.0, 0.72, 0.10) * cifra((p - vec2(0.77, 0.10)) / vec2(0.08, 0.16), 3.0);
	ALBEDO = c * 1.25 * mix(0.12, 1.0, visto);
}
