shader_type spatial;
render_mode blend_mix, depth_draw_never, shadows_disabled;
// Quello che resta per terra dopo l'epidemia: sangue secco, strisciate, sporco. INSTANCE_CUSTOM: x forma (0 sporco, 1 pozza, 2 strisciata), y seme, z quanto e carica.
uniform sampler2D fog_map : filter_linear, repeat_disable, hint_default_white;
uniform vec2 map_size = vec2(24.0, 18.0);
varying vec3 wp; varying flat vec4 dati;
float h(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float n(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
float nn(vec2 p) { return n(p) * 0.55 + n(p * 2.7 + 7.0) * 0.30 + n(p * 7.1 + 3.0) * 0.15; }
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; dati = INSTANCE_CUSTOM; }
void fragment() {
	vec2 p = UV - 0.5; float s = dati.y * 40.0; float a = 0.0; vec3 c = vec3(0.05, 0.045, 0.04); float r = 0.95;
	if (dati.x < 0.5) a = smoothstep(0.5, 0.1, length(p)) * smoothstep(0.38, 0.72, nn(UV * 5.0 + s)) * 0.55;
	else if (dati.x < 1.5) {
		float b = length(p) + (nn(UV * 4.0 + s) - 0.5) * 0.42; a = smoothstep(0.31, 0.27, b); float orlo = smoothstep(0.17, 0.29, b);
		vec2 g = floor(UV * 17.0); vec2 q = fract(UV * 17.0) - 0.5; float gocce = step(0.90, h(g + s)) * smoothstep(0.30, 0.20, length(q)) * smoothstep(0.5, 0.36, length(p));
		a = max(a, gocce); c = mix(vec3(0.085, 0.010, 0.008), vec3(0.030, 0.006, 0.005), orlo); r = mix(0.42, 0.85, orlo); a *= 0.93; }
	else {   // trascinato: setole di sangue lungo la x, piu rade verso la fine
		float lato = (p.y - 0.06 * sin(UV.x * 5.0 + s)) / 0.17; float righe = nn(vec2(UV.x * 2.2 + s, UV.y * 34.0));
		a = smoothstep(1.0, 0.75, abs(lato)) * smoothstep(0.24 + 0.52 * UV.x, 0.40 + 0.52 * UV.x, righe + 0.15) * smoothstep(0.0, 0.05, UV.x) * smoothstep(1.0, 0.85, UV.x) * 0.88; c = vec3(0.075, 0.012, 0.010); r = 0.8; }
	a *= dati.z; if (a < 0.01) discard;
	float visto = smoothstep(0.15, 0.85, texture(fog_map, wp.xz / map_size).r);
	ALBEDO = c * mix(0.22, 1.0, visto); ROUGHNESS = r; SPECULAR = 0.45 * visto; ALPHA = a;
}
