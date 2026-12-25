shader_type spatial;
render_mode depth_draw_never, shadows_disabled, blend_mix;
// Acqua, benzina e corrente sul pavimento. Un quadretto per casella, un disegno solo: la forma la da la maschera, morbida tra casella e casella.
// maschera: r acqua, g benzina, b corrente.
uniform sampler2D maschera : filter_linear, repeat_disable;
uniform sampler2D fog_map : filter_linear, repeat_disable, hint_default_white;
uniform vec2 map_size = vec2(24.0, 18.0);
varying vec3 wp;
float h(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float n(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
float nn(vec2 p) { return n(p) * 0.6 + n(p * 2.3 + 7.0) * 0.4; }
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 m = texture(maschera, wp.xz / map_size).rgb; vec2 p = wp.xz; float bordo = (nn(p * 3.1) - 0.5) * 0.34;
	float a = smoothstep(0.50, 0.56, m.r + bordo - 0.04); float o = smoothstep(0.52, 0.57, m.g + bordo - 0.06) * (1.0 - a);
	if (a + o < 0.01) discard;
	// increspature: due onde che si incrociano, piu mosse vicino al bordo
	vec2 q = p * 5.0; float t = TIME * 0.5; float e = 0.05;
	float c = nn(q + vec2(t, t * 0.6)); vec2 g = vec2(nn(q + vec2(t + e, t * 0.6)) - c, nn(q + vec2(t, t * 0.6 + e)) - c) / e;
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(g.x, 0.0, g.y, 0.0)).xyz * mix(0.10, 0.05, o));
	float visto = mix(0.28, 1.0, texture(fog_map, p / map_size).r);
	float orlo = a * (1.0 - smoothstep(0.0, 0.22, m.r + bordo - 0.54));
	vec3 acqua = mix(vec3(0.035, 0.085, 0.12), vec3(0.34, 0.50, 0.58), orlo * 0.8);
	// la benzina e scura e fa l'arcobaleno
	float film = nn(p * 1.7 + vec2(0.0, TIME * 0.03)) * 9.0 + dot(VIEW, NORMAL) * 5.0; vec3 iride = 0.5 + 0.5 * cos(film + vec3(0.0, 2.1, 4.2));
	float macchia = smoothstep(0.45, 0.75, nn(p * 1.3 + 3.0)); float orlo_o = 1.0 - smoothstep(0.0, 0.16, m.g + bordo - 0.56);
	vec3 benzina = mix(vec3(0.050, 0.030, 0.010), iride * vec3(0.34, 0.24, 0.20), 0.15 + 0.35 * macchia) + vec3(0.42, 0.24, 0.05) * orlo_o * 0.55;
	ALBEDO = mix(benzina, acqua, a / max(a + o, 0.001)) * visto; ALPHA = max(a * mix(0.70, 0.55, orlo), o * 0.93);
	ROUGHNESS = mix(0.16, 0.05, a); SPECULAR = 0.75 * visto; METALLIC = 0.0;
	// scariche: creste di rumore che saltano da un posto all'altro
	float k = smoothstep(0.35, 0.6, m.b) * a;
	if (k > 0.01) {
		float s = floor(TIME * 14.0); vec2 z = p * 2.2 + vec2(h(vec2(s, 1.0)), h(vec2(s, 2.0))) * 9.0;
		float r1 = 1.0 - abs(nn(z) * 2.0 - 1.0); float r2 = 1.0 - abs(nn(z * 1.9 + 4.0) * 2.0 - 1.0);
		float arco = smoothstep(0.955, 1.0, r1) + 0.6 * smoothstep(0.965, 1.0, r2); float lampo = 0.55 + 0.45 * h(vec2(s, 5.0));
		EMISSION = (vec3(0.35, 0.75, 1.0) * arco * 5.0 * lampo + vec3(0.05, 0.22, 0.42) * (0.55 + 0.45 * sin(TIME * 9.0))) * k * visto;
		ALPHA = max(ALPHA, min(1.0, arco * k)); }
}
