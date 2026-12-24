shader_type spatial;
render_mode unshaded, blend_add, cull_back, depth_draw_never, shadows_disabled, fog_disabled;
// La luce che esce da una cassa: un volume vero, riempie il vano e sale sfumando. Si percorre il raggio dentro la scatola e si somma la luce.
// Le pareti della cassa e chi sta davanti lo coprono da soli, perche la scatola comincia all'orlo.
uniform vec3 tinta : source_color = vec3(1.0, 0.76, 0.32);
uniform float forza = 0.0;
uniform vec2 vano = vec2(0.33);      // mezza apertura
uniform float fondo = -0.6;          // sotto l'orlo (che sta a y = 0)
uniform vec3 mezza = vec3(0.6, 1.2, 0.6);   // mezza larghezza e altezza della scatola
varying vec3 qui; varying vec3 occhio;

void vertex() { qui = VERTEX; occhio = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz; }

float luce(vec3 p) {
	if (p.y < 0.0) { vec2 d = vano - abs(p.xz); return min(d.x, d.y) <= 0.0 ? 0.0 : 0.22 * mix(0.3, 1.0, clamp(1.0 + p.y / -fondo, 0.0, 1.0)); }
	float h = p.y / mezza.y; vec2 w = vano * (1.0 + 0.45 * h); float s = 0.05 + 0.34 * h;   // piu sale, piu si allarga e sfuma
	vec2 d = smoothstep(w + s * 0.35, w - s, abs(p.xz));
	float v = 1.0 - h; return 0.62 * d.x * d.y * v * v * exp(-1.2 * h);
}

void fragment() {
	vec3 r = normalize(qui - occhio); vec3 inv = 1.0 / (r + vec3(1e-5));
	vec3 a = (vec3(-mezza.x, fondo, -mezza.z) - qui) * inv; vec3 b = (mezza - qui) * inv; vec3 m = max(a, b);
	float lungo = min(m.x, min(m.y, m.z)); float passo = lungo / 18.0; float somma = 0.0;
	for (int i = 0; i < 18; i++) somma += luce(qui + r * passo * (float(i) + 0.5));
	float q = 1.0 - exp(-somma * passo * 1.9);
	ALBEDO = mix(tinta, vec3(1.0), 0.22 * q) * q * forza;
}
