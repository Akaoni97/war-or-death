shader_type spatial;
// Banca (Estrazione): terreno, taglio e costruzioni con un materiale solo, come presidio.gdshader. Casella = un pixel di `cells`: r zona, g evidenziata, a quota (mezzi piani x 40).
// Zone: 0 strada, 1 portico e gradini, 2 atrio, 3 direzione, 4 primo piano, 5 caveau, 6 corridoi, 7 pavimento crollato. COLOR.r * 16: 0-8 e 11 come l'Avamposto, 9 marmo, 10 ottone, 12 vernice, 13 pietra, 14 vetro e insegne, 15 gomma. COLOR.g la tinta del pezzo, COLOR.b * 16 la vernice.
uniform sampler2D cells : filter_nearest, repeat_disable;
uniform sampler2D fog_map : filter_linear, repeat_disable, hint_default_white;
uniform sampler2D grana : filter_linear, repeat_enable;
uniform sampler2D piede : filter_linear, repeat_disable, hint_default_white;
uniform vec2 map_size = vec2(24.0, 18.0);
uniform float fog_on = 1.0;
uniform float grid = 1.0;
// Le lampade che si specchiano nel marmo dell'atrio. xyz dove, w quanto. Le da MappaBanca.SPECCHI.
uniform vec4 specchi[10];
uniform vec3 specchi_tinta[10];
#include "res://mappe/caselle.gdshaderinc"
varying vec3 wp; varying vec3 wn;
float h21(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float vn(vec2 p) { vec2 i = floor(p); vec2 f = p - i; f = f * f * (3.0 - 2.0 * f); return textureLod(grana, (i + f + 0.5) / 256.0, 0.0).r; }
float fbm(vec2 p) { return vn(p) * 0.5 + vn(p * 2.1 + 7.0) * 0.28 + vn(p * 4.7 + 3.0) * 0.14 + vn(p * 11.0) * 0.08; }
// asse: venature lunghe, fessure nere, nodi. scuro e chiaro: i due estremi della tinta
vec3 asse(vec2 u, float id, vec3 scuro, vec3 chiaro) {
	float v = vn(vec2(u.x * 26.0 + id * 40.0, u.y * 2.2 + id * 9.0)); float w = vn(vec2(u.x * 74.0 + id * 11.0, u.y * 4.0));
	float fessura = smoothstep(0.74, 0.82, vn(vec2(u.x * 38.0 + id * 70.0, u.y * 1.3 + id * 31.0))); float nodo = smoothstep(0.16, 0.05, length((fract(vec2(u.x * 5.0, u.y * 1.6 + id * 7.0)) - 0.5) * vec2(0.9, 1.0))) * step(0.62, id);
	return mix(scuro, chiaro, 0.25 * id + 0.55 * v + 0.2 * w) * (0.62 + 0.62 * vn(u * 2.1 + id * 5.0)) * (1.0 - 0.62 * fessura) * (1.0 - 0.55 * nodo); }
vec3 legno(vec2 u, float id) { return asse(u, id, vec3(0.052, 0.036, 0.026), vec3(0.190, 0.122, 0.078)); }
vec3 grigio(vec2 u, float id) { return asse(u, id, vec3(0.070, 0.072, 0.072), vec3(0.225, 0.222, 0.208)); }
vec3 mattoni(vec2 u) { vec2 b = vec2(u.x * 5.0, u.y * 11.0); b.x += 0.5 * mod(floor(b.y), 2.0); vec2 f = fract(b); vec2 e = min(f, 1.0 - f); float id = h21(floor(b));
	return mix(vec3(0.20, 0.185, 0.165), mix(vec3(0.23, 0.095, 0.06), vec3(0.36, 0.165, 0.10), id) * (0.7 + 0.5 * vn(u * 30.0)), smoothstep(0.02, 0.10, min(e.x * 1.0, e.y))); }
// La scia di luce sul pavimento lucido: stretta di lato e lunga verso chi guarda, rotta dove c'e polvere.
vec3 riflessi(vec3 p, vec3 n, vec3 v, float liscio) {
	vec3 d = reflect(-v, n); vec2 dh = normalize(d.xz + vec2(1e-4)); vec2 lato = vec2(-dh.y, dh.x); vec3 t = vec3(0.0); float stretta = mix(5.0, 16.0, liscio);
	for (int i = 0; i < 10; i++) {
		vec3 l = specchi[i].xyz - p; float av = dot(l.xz, dh); float q = dot(l.xz, lato); float alto = l.y - av * d.y / max(length(d.xz), 0.05);   // quanto passa sopra o sotto la lampada
		t += specchi_tinta[i] * specchi[i].w * step(l.y, 2.4) * smoothstep(-0.2, 0.5, av) * exp(-q * q * stretta - alto * alto * mix(0.55, 1.6, liscio)) / (1.0 + 0.05 * av * av); }
	return t / (1.0 + 0.55 * max(t.r, max(t.g, t.b))); }   // forte ma mai bruciato
// marmo: vene sottili su un fondo quasi unito
vec3 marmo(vec2 u, vec3 fondo, vec3 vena) { float m = abs(vn(u * 1.7 + 3.0 * vn(u * 0.9 + 5.0)) - 0.5) * 2.0; float s = abs(vn(u * 4.3 + 2.0 * vn(u * 2.1)) - 0.5) * 2.0; return mix(vena, fondo, clamp(0.35 * smoothstep(0.0, 0.10, m) + 0.45 * smoothstep(0.0, 0.16, s) + 0.20, 0.0, 1.0)) * (0.88 + 0.2 * vn(u * 9.0)); }
// calcinacci: polvere grigia con schegge sparse di pietra e di mattone, mai in fila
vec3 macerie(vec2 p) {
	vec3 c = mix(vec3(0.062, 0.058, 0.054), vec3(0.138, 0.130, 0.118), fbm(p * 2.6)) * (0.72 + 0.5 * vn(p * 41.0));
	for (int s = 0; s < 2; s++) { float f = s == 0 ? 3.1 : 7.3; vec2 b = p * f; vec2 k = floor(b); float id = h21(k + 11.0 * float(s)); float a = id * 40.0; vec2 q = fract(b) - 0.5 - 0.22 * vec2(cos(a * 3.0), sin(a * 5.0)); q = vec2(q.x * cos(a) + q.y * sin(a), q.y * cos(a) - q.x * sin(a)); vec2 m = vec2(0.24, 0.13) * (0.6 + 0.7 * fract(id * 17.0));
		float d = max(abs(q.x) - m.x, abs(q.y) - m.y * (0.7 + q.x)); if (id > 0.45) { vec3 t = (id > 0.86 ? vec3(0.205, 0.095, 0.062) : mix(vec3(0.150, 0.146, 0.138), vec3(0.235, 0.226, 0.205), fract(id * 9.0))) * (0.75 + 0.4 * vn(p * 30.0)); c = mix(c * (1.0 - 0.45 * smoothstep(0.10, 0.0, d)), t, smoothstep(0.015, -0.015, d)); } }
	return c; }
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz); }
#include "res://mappe/minerali.gdshaderinc"
void fragment() {
	int tipo = int(COLOR.r * 16.0 + 0.5); float id = COLOR.g; vec3 c = vec3(0.2); float r = 0.92; float me = 0.0; vec3 em = vec3(0.0); bool sopra = wn.y > 0.72; float ripido = 1.0 - smoothstep(0.62, 0.86, wn.y);
	vec2 davanti = tipo > 0 && !sopra ? wp.xz + wn.xz * 0.35 : wp.xz + wn.xz * 0.12; float seen = mix(1.0, texture(fog_map, davanti / map_size).r, fog_on);
	vec4 cd = texture(cells, clamp(wp.xz / map_size, vec2(0.001), vec2(0.999))); int zone = int(cd.r * 255.0 + 0.5); float q = cd.a * 255.0 / 40.0;
	vec2 p = wp.xz; vec2 v = abs(wn.x) > abs(wn.z) ? wp.zy : wp.xy; vec2 u = sopra ? p : v; float n = fbm(p * 1.3); float g2 = vn(p * 38.0);
	bool piana = false; float acqua = 0.0;   // quanto e bagnato: 0.3 umido, 1 pozza
	if (tipo == 0) {
		piana = sopra; float polvere = smoothstep(0.50, 0.68, fbm(p * 0.7 + 21.0)); float cr = smoothstep(0.0045, 0.0015, abs(vn(p * 1.1 + 3.0) * 0.55 + vn(p * 3.7 + 9.0) * 0.30 + vn(p * 13.0) * 0.15 - 0.5) * 0.30) * smoothstep(0.42, 0.55, vn(p * 0.6 + 17.0));
		if (!sopra) {   // le pareti dei dislivelli: fuori pietra a blocchi, dentro boiserie
			bool dentro = p.x > 5.1 && p.x < 21.9 && p.y > 2.1 && p.y < 15.9; vec2 b = vec2(v.x * 1.6, wp.y * 3.4); b.x += 0.5 * mod(floor(b.y), 2.0); vec2 f = fract(b); vec2 e = min(f, 1.0 - f) * vec2(1.0, 0.5);
			c = dentro ? asse(v, 0.4, vec3(0.060, 0.026, 0.016), vec3(0.175, 0.080, 0.045)) : mix(vec3(0.150, 0.146, 0.136), vec3(0.265, 0.255, 0.232), h21(floor(b))) * (0.66 + 0.5 * vn(v * 6.0)) * (0.35 + 0.65 * smoothstep(0.0, 0.045, min(e.x, e.y))); }
		else if (zone == 0) {   // asfalto rattoppato; lungo la banca il marciapiede a lastre
			bool mar = (p.x > 2.0 && p.x < 5.0) || (p.x >= 5.0 && p.y < 2.0 && p.y > 1.45) || (p.x >= 5.0 && p.y > 16.0 && p.y < 16.55) || p.x > 22.0 && p.x < 22.5;
			if (mar) { vec2 f = fract(p * vec2(1.0, 2.0)); vec2 e = min(f, 1.0 - f); c = mix(vec3(0.140, 0.142, 0.142), vec3(0.225, 0.222, 0.212), 0.5 * n + 0.5 * h21(floor(p * vec2(1.0, 2.0)))) * (0.75 + 0.35 * g2); c *= 1.0 - 0.6 * smoothstep(0.04, 0.0, min(e.x, e.y)); }
			else { c = mix(vec3(0.052, 0.056, 0.064), vec3(0.112, 0.118, 0.128), 0.55 * n + 0.45 * vn(p * 52.0)); c = mix(c, vec3(0.036, 0.039, 0.046), smoothstep(0.60, 0.63, fbm(floor(p * 0.7) * 3.7 + 0.2 * vn(p * 4.0))));
				float l = step(abs(p.x - 0.5), 0.05) * step(fract(p.y / 1.8), 0.55); l = max(l, step(abs(p.x - 1.88), 0.04)); if (p.x < 1.9 && p.y > 7.2 && p.y < 9.8) l = max(l, step(fract(p.y * 1.55), 0.5)); c = mix(c, vec3(0.50, 0.49, 0.42), l * smoothstep(0.30, 0.5, vn(p * 7.0) * 0.6 + 0.4 * vn(p * 24.0)) * 0.8); }
			float cord = min(min(abs(p.x - 2.0), p.x >= 5.0 ? abs(p.y - 16.55) : 9.0), p.x >= 5.0 ? abs(p.y - 1.45) : 9.0); if (p.x < 22.0) c = mix(c, vec3(0.25, 0.245, 0.23) * (0.7 + 0.4 * n), step(cord, 0.05)); c *= 1.0 - 0.7 * cr;
			float w = fbm(p * vec2(0.62, 0.85) + 44.0) + (mar ? -0.05 : 0.0); float poz = smoothstep(0.530, 0.560, w); acqua = mix(0.3, 1.0, poz); c *= mix(0.80, 0.34, poz); r = mix(0.7, 0.10, poz);
			c = mix(c, macerie(p), smoothstep(0.62, 0.70, fbm(p * 1.1 + 70.0) + 0.16 * smoothstep(21.6, 23.0, p.x) + 0.12 * smoothstep(1.4, 0.2, abs(p.x - 12.0) + abs(p.y - 16.2)))); }
		else if (zone == 1) { vec2 f = fract(p * vec2(1.0, 1.0)); vec2 e = min(f, 1.0 - f); c = marmo(p, vec3(0.205, 0.198, 0.180), vec3(0.125, 0.118, 0.106)) * (0.45 + 0.55 * smoothstep(0.0, 0.02, min(e.x, e.y))) * (0.75 + 0.35 * n); c *= 1.0 - 0.7 * cr; r = 0.5; }
		else if (zone == 2) {   // marmo a scacchi bianco e verde scuro, con la greca d'ottone attorno
			vec2 a = p * 1.0; vec2 f = fract(a * 1.0 + 0.0); vec2 e = min(f, 1.0 - f); vec2 h = fract(p * 2.0); vec2 eh = min(h, 1.0 - h); float sc = mod(floor(p.x * 2.0) + floor(p.y * 2.0), 2.0);
			c = mix(marmo(p + 9.0, vec3(0.022, 0.048, 0.039), vec3(0.085, 0.118, 0.100)), marmo(p, vec3(0.235, 0.224, 0.198), vec3(0.120, 0.110, 0.094)), sc); c *= 0.40 + 0.60 * smoothstep(0.0, 0.025, min(eh.x, eh.y));
			vec2 d = min(p - vec2(5.0, 9.0), vec2(16.0, 16.0) - p); float bd = min(d.x, d.y); if (bd > 0.18 && bd < 0.26) { c = vec3(0.27, 0.18, 0.065) * (0.7 + 0.5 * n); }
			vec2 q0 = p - vec2(10.5, 12.0); float ro = length(q0); float an = atan(q0.y, q0.x); if (ro < 1.9) { float punte = 0.5 + 0.5 * cos(an * 8.0); vec3 stella = ro < 1.75 * (0.42 + 0.58 * punte) ? marmo(p + 2.0, vec3(0.125, 0.030, 0.025), vec3(0.200, 0.095, 0.075)) : marmo(p, vec3(0.230, 0.216, 0.186), vec3(0.125, 0.112, 0.094)); c = ro > 1.80 || abs(ro - 0.55) < 0.03 ? vec3(0.27, 0.18, 0.065) : stella; }
			c *= 1.0 - 0.75 * cr; c = mix(c, vec3(0.108, 0.101, 0.090) * (0.7 + 0.5 * g2), 0.80 * polvere); r = mix(0.16, 0.85, polvere); acqua = mix(0.95, 0.2, max(polvere, smoothstep(0.35, 0.6, fbm(p * 2.3 + 8.0)) * 0.55)); c = mix(c, macerie(p), smoothstep(0.62, 0.70, fbm(p * 1.4 + 3.0) + 0.24 * smoothstep(1.8, 0.2, length(p - vec2(12.6, 15.6))) + 0.24 * smoothstep(1.6, 0.2, length(p - vec2(13.0, 6.4))))); }
		else if (zone == 3) {   // la moquette del direttore, verde bottiglia col bordo
			vec2 d = min(p - vec2(16.0, 2.0), vec2(22.0, 7.0) - p); float bd = min(d.x, d.y); float ro = abs(fract(p.x * 1.5) - 0.5) + abs(fract(p.y * 1.5) - 0.5); c = mix(vec3(0.030, 0.082, 0.058), vec3(0.055, 0.125, 0.088), step(ro, 0.22) * 0.8 + 0.2 * n) * (0.72 + 0.5 * vn(p * 60.0)); if (bd > 0.22 && bd < 0.40) c = vec3(0.30, 0.20, 0.075) * (0.7 + 0.5 * vn(p * 50.0)); c = mix(c, vec3(0.045, 0.040, 0.034), 0.7 * polvere); r = 0.98; }
		else if (zone == 4) {   // parquet a spina, bruciato e bagnato dove manca il tetto
			vec2 k = vec2(p.x + p.y, p.x - p.y) * 1.5; float gi = mod(floor(k.x) + floor(k.y), 2.0); vec2 s = gi < 0.5 ? k : k.yx; float st = floor(s.x * 4.0); vec2 f = vec2(fract(s.x * 4.0), fract(s.y)); vec2 e = min(f, 1.0 - f) * vec2(0.25, 1.0); c = asse(s.xy * vec2(0.8, 0.5), h21(vec2(st, floor(s.y) + 7.0 * gi)), vec3(0.092, 0.048, 0.028), vec3(0.270, 0.155, 0.085)) * (0.35 + 0.65 * smoothstep(0.0, 0.022, min(e.x, e.y)));
			c = mix(c, vec3(0.020, 0.018, 0.018), 0.8 * smoothstep(0.58, 0.68, fbm(p * 1.1 + 15.0))); c = mix(c, macerie(p), smoothstep(0.62, 0.70, fbm(p * 1.3 + 33.0) + 0.20 * smoothstep(2.0, 0.3, length(p - vec2(12.6, 4.6))))); r = 0.62; }
		else if (zone == 5) {   // il caveau: lamiera a mandorle, consumata al centro
			vec2 k = fract(p * 9.0) - 0.5; float gi = mod(floor(p.x * 9.0) + floor(p.y * 9.0), 2.0); vec2 s = gi < 0.5 ? vec2(k.x + k.y, k.x - k.y) : vec2(k.x - k.y, k.x + k.y); float man = 1.0 - smoothstep(0.10, 0.20, length(s * vec2(0.42, 1.5))); c = mix(vec3(0.115, 0.122, 0.130), vec3(0.265, 0.272, 0.278), man) * (0.72 + 0.45 * n); vec2 f = fract(p / 2.0); vec2 e = min(f, 1.0 - f); c *= 0.4 + 0.6 * smoothstep(0.0, 0.012, min(e.x, e.y)); c = mix(c, vec3(0.120, 0.060, 0.032), 0.6 * smoothstep(0.60, 0.70, fbm(p * 1.7 + 4.0))); r = 0.42; me = 0.35; }
		else if (zone == 6) { vec2 h = fract(p * 1.5); vec2 e = min(h, 1.0 - h); c = mix(vec3(0.150, 0.145, 0.132), vec3(0.260, 0.250, 0.225), h21(floor(p * 1.5))) * (0.62 + 0.5 * n) * (0.45 + 0.55 * smoothstep(0.0, 0.03, min(e.x, e.y))); c *= 1.0 - 0.6 * cr; c = mix(c, macerie(p), smoothstep(0.60, 0.70, fbm(p * 1.3 + 12.0) + 0.30 * smoothstep(2.6, 0.5, length(p - vec2(21.6, 15.4))))); r = 0.55; }
		else { c = macerie(p); }
		c *= mix(0.30, 1.0, texture(piede, p / map_size).r);
	}
else if (tipo == 1) { float s = floor(wp.y * 6.0 + 1.6 * fbm(vec2(v.x * 0.35, 3.0))); c = mix(vec3(0.060, 0.048, 0.038), vec3(0.135, 0.105, 0.080), h21(vec2(s, 2.0))) * (0.6 + 0.65 * fbm(v * 2.4)); }
	else if (tipo == 2) { c = legno(sopra ? p : v, id) * 0.80; if (sopra) c *= 1.35; }
	else if (tipo == 3) { float o = sin(v.x * 62.0); c = mix(vec3(0.15, 0.175, 0.185), vec3(0.21, 0.080, 0.032), smoothstep(0.42, 0.62, fbm(v * 2.2 + id * 20.0))) * (0.62 + 0.30 * o) * (0.75 + 0.5 * vn(v * 9.0)); r = 0.55; me = 0.35; }
	else if (tipo == 4) { vec3 i = mix(vec3(0.215, 0.235, 0.225), vec3(0.345, 0.365, 0.345), fbm(u * 1.5)) * (0.82 + 0.25 * vn(u * 24.0)); i *= 0.55 + 0.45 * smoothstep(0.0, 0.5, fract(wp.y / 1.2 + 0.001) * 1.2 + 0.25 * vn(u * 4.0)); float f = fbm(u * 1.35 + 17.0); c = mix(i, mattoni(u), smoothstep(0.545, 0.56, f)); c *= 1.0 - 0.45 * smoothstep(0.03, 0.0, abs(f - 0.545)); if (sopra) c = mattoni(p) * 0.8; }
	else if (tipo == 5) c = mattoni(u);
	else if (tipo == 6) { vec2 k = sopra && zone == 4 ? p.yx : (sopra ? p.yx : v); float w = id; if (sopra && zone == 4) { float a = floor(p.y * 5.0); w = h21(vec2(a, floor(p.x * 0.7 + a * 0.37))); } c = legno(k, w) * 1.15; if (sopra && zone == 4) c *= smoothstep(0.0, 0.05, min(fract(p.y * 5.0), 1.0 - fract(p.y * 5.0))); if (!sopra) { float a = fract(v.x * 5.0); c *= mix(1.0, smoothstep(0.0, 0.05, min(a, 1.0 - a)), 0.8); } r = 0.82; }
	else if (tipo == 9) { int k = int(COLOR.b * 16.0 + 0.5); vec2 a = u * 1.6 + id * 7.0; c = k == 1 ? marmo(a, vec3(0.034, 0.078, 0.060), vec3(0.170, 0.225, 0.190)) : k == 2 ? marmo(a, vec3(0.050, 0.046, 0.048), vec3(0.200, 0.180, 0.150)) : marmo(a, vec3(0.300, 0.286, 0.252), vec3(0.165, 0.150, 0.126)); c *= 0.66 + 0.4 * n; r = 0.28; }
	else if (tipo == 10) { c = mix(vec3(0.62, 0.42, 0.16), vec3(0.24, 0.17, 0.085), smoothstep(0.45, 0.70, fbm(u * 4.0 + id * 11.0))) * (0.8 + 0.3 * vn(u * 40.0)); r = 0.30; me = 0.55; }
	else if (tipo == 11) c = grigio(sopra ? p.yx : v, id);
	else if (tipo == 12) {   // vernice: COLOR.b dice quale. 11 le cassette di sicurezza, 12 le tegole
		int k = int(COLOR.b * 16.0 + 0.5); vec3 t = k == 1 ? vec3(0.52, 0.34, 0.035) : k == 2 ? vec3(0.030, 0.095, 0.066) : k == 3 ? vec3(0.46, 0.45, 0.41) : k == 4 ? vec3(0.150, 0.020, 0.020) : k == 5 ? vec3(0.200, 0.330, 0.200) : k == 6 ? vec3(0.045, 0.105, 0.215) : k == 7 ? vec3(0.030, 0.032, 0.036) : k == 8 ? mix(vec3(0.46, 0.33, 0.03), vec3(0.025), step(0.5, fract((v.x + v.y) * 3.2))) : k == 9 ? vec3(0.330, 0.345, 0.360) : k == 10 ? vec3(0.300, 0.225, 0.130) : k == 13 ? vec3(0.150, 0.165, 0.150) : vec3(0.185, 0.200, 0.215);
		float gr = fbm(u * 3.1 + id * 9.0); c = t * (0.70 + 0.45 * vn(u * 4.0)); r = 0.48; me = 0.15;
		if (k == 9) { c *= 0.80 + 0.30 * vn(vec2(u.x * 3.0, u.y * 90.0)); r = 0.30; me = 0.6; }
		else if (k == 11) { vec2 b = vec2(v.x * 5.0, wp.y * 7.6); vec2 f = fract(b); vec2 e = min(f, 1.0 - f); float i2 = h21(floor(b)); c = mix(vec3(0.24, 0.255, 0.265), vec3(0.36, 0.30, 0.18), step(0.55, i2)) * (0.72 + 0.4 * i2); c *= 0.25 + 0.75 * smoothstep(0.04, 0.10, min(e.x * 1.4, e.y)); c = mix(c, vec3(0.05), smoothstep(0.09, 0.07, length((f - vec2(0.74, 0.5)) * vec2(1.0, 0.7)))); c = mix(c, vec3(0.46, 0.33, 0.13), smoothstep(0.03, 0.0, abs(f.y - 0.72) - 0.05) * step(abs(f.x - 0.36), 0.18)); r = 0.35; me = 0.4; }
		else if (k == 12) { vec2 b = vec2(u.x * 5.0, u.y * 4.0); b.x += 0.5 * mod(floor(b.y), 2.0); vec2 f = fract(b); c = mix(vec3(0.110, 0.042, 0.028), vec3(0.200, 0.085, 0.054), h21(floor(b))) * (0.45 + 0.55 * smoothstep(0.0, 0.25, f.y)) * (0.75 + 0.35 * n); r = 0.85; me = 0.0; }
		else if (k == 10) { c *= 0.78 + 0.35 * step(0.5, fract(u.x * 46.0)) * step(0.5, fract(u.y * 46.0)); r = 0.95; me = 0.0; }
		else c = mix(c, mix(vec3(0.115, 0.045, 0.022), vec3(0.055, 0.050, 0.048), vn(u * 23.0)), smoothstep(0.62, 0.72, gr)); }
	else if (tipo == 13) {   // pietra della facciata a blocchi. COLOR.b 7 fumo, 5 intonaco verde dell'interno, 3 panna, 9 cemento del caveau
		int k = int(COLOR.b * 16.0 + 0.5); vec2 b = vec2(u.x * 1.5, u.y * 3.2); b.x += 0.5 * mod(floor(b.y), 2.0); vec2 f = fract(b); vec2 e = min(f, 1.0 - f) * vec2(1.0, 0.45); vec3 t = k == 5 ? vec3(0.105, 0.165, 0.130) : k == 3 ? vec3(0.370, 0.340, 0.270) : k == 7 ? vec3(0.080, 0.078, 0.080) : k == 9 ? vec3(0.205, 0.212, 0.220) : mix(vec3(0.245, 0.236, 0.212), vec3(0.345, 0.330, 0.292), h21(floor(b)));
		if (k == 0 && !sopra) t *= 0.40 + 0.60 * smoothstep(0.0, 0.035, min(e.x, e.y)); float f2 = fbm(u * 1.4 + 5.0); vec3 nudo = k == 5 || k == 3 ? mattoni(u) * 0.8 : vec3(0.165, 0.158, 0.146) * (0.7 + 0.6 * vn(u * 19.0)); c = mix(t, nudo, smoothstep(0.565, 0.585, f2)) * (0.72 + 0.42 * fbm(u * 3.0)) * (0.85 + 0.25 * vn(u * 45.0)); if (!sopra) c *= 0.66 + 0.34 * smoothstep(0.35, 0.65, vn(vec2(v.x * 9.0, v.y * 0.8))); }
	else if (tipo == 14) { int k = int(COLOR.b * 16.0 + 0.5); c = vec3(0.016, 0.022, 0.028) + 0.03 * step(0.75, fract((v.x + v.y) * 0.9)); r = 0.12; if (k == 1) { em = vec3(1.0, 0.58, 0.22) * (0.50 + 0.35 * vn(v * 5.0)); } else if (k == 5) em = vec3(0.10, 1.0, 0.45) * 1.7; else if (k == 4) em = vec3(1.0, 0.10, 0.05) * 1.6; else if (k == 3) em = vec3(1.0, 0.95, 0.82) * 2.4; else if (k == 6) { c = vec3(0.50, 0.47, 0.38); em = vec3(0.60, 0.50, 0.32) * 0.35; } else if (k == 7) { c = vec3(0.34, 0.42, 0.42); r = 0.08; } else if (k == 8) { c = vec3(0.62, 0.42, 0.16); r = 0.35; me = 0.6; em = vec3(1.0, 0.62, 0.22) * 0.42; } else if (k == 9) { c = vec3(0.86, 0.58, 0.14) * (0.8 + 0.3 * vn(v * 30.0)); r = 0.28; me = 0.75; em = vec3(0.9, 0.55, 0.12) * 0.08; } }   // vetro, e insegne accese
	else if (tipo == 15) { c = vec3(0.022, 0.023, 0.025) * (0.7 + 0.7 * vn(u * 30.0)); r = 0.85; }   // gomma
	else if (tipo >= 16) { c = mix(vec3(0.245, 0.236, 0.212), vec3(0.335, 0.322, 0.288), n) * (0.72 + 0.4 * vn(u * 30.0)); r = 0.85; }   // i davanzali di FinestreVista
	else if (tipo == 7) { c = mix(vec3(0.10, 0.105, 0.11), vec3(0.20, 0.09, 0.045), smoothstep(0.4, 0.65, fbm(u * 5.0))); r = 0.5; me = 0.5; }
	else { c = mix(vec3(0.170, 0.158, 0.118), vec3(0.265, 0.245, 0.180), id) * (0.70 + 0.35 * vn(u * 60.0)) * (0.6 + 0.5 * smoothstep(-0.6, 0.6, wn.y)); }
	if (tipo > 0 && sopra && q > 2.5 && abs(wp.y - q * 0.6) < 0.05) piana = true;
	finitura_minerale(c, r, NORMAL, wp, wn, mat3(VIEW_MATRIX), (1.0-acqua)*(tipo == 0 ? (zone == 0 ? 1.0 : (zone == 1 || zone == 2 || zone == 6 ? 0.30 : 0.0)) : (tipo == 5 || tipo == 13 ? 0.78 : 0.0)), 0.0);
	if (piana) {
		vec2 f = fract(p); vec2 e = min(f, 1.0 - f); float ed = min(e.x, e.y); float px = fwidth(p.x) + fwidth(p.y); int mark = int(cd.g * 255.0 * CASELLE_VISTE + 0.5); if (tipo == 0 && abs(wp.y - q * 0.6) > 0.16 && fract(q * 0.5) < 0.25) mark = 0;   // sotto ponti e tetti
		float gl = 1.0 - smoothstep(0.012, 0.012 + px, ed); c = mix(c, c * 0.42 + vec3(0.01), gl * 0.55 * grid);
		if (mark == 1 && casella_stile >= 0) casella(c, em, p, px * 0.5, grid, map_size, cells);
		else if (mark > 0) {
			vec3 mc = mark == 1 ? vec3(0.05, 0.42, 1.0) : mark == 2 ? vec3(0.1, 1.0, 0.45) : mark == 3 ? vec3(1.0, 0.62, 0.05) : vec3(1.0, 0.12, 0.08);
			float b = smoothstep(0.045, 0.055, ed) * (1.0 - smoothstep(0.075, 0.085, ed)); float hatch = mark >= 2 ? step(0.72, fract((p.x + p.y) * 3.0)) * 0.5 : 0.0;
			c = mix(c, c * mc * 0.9, 0.80 * grid); em = mc * (b * 0.95 + step(0.05, ed) * (0.12 + 0.16 * hatch)) * grid;
		}
	}
	if (acqua > 0.56) {   // solo dove c'e acqua: e il conto piu caro della mappa
		int mk = int(cd.g * 255.0 * CASELLE_VISTE + 0.5); vec3 n2 = normalize(vec3((vn(p * 9.0 + vec2(TIME * 0.7, 0.0)) - 0.5) * 0.10, 1.0, (vn(p * 9.0 + vec2(5.0, TIME * 0.8)) - 0.5) * 0.10)); vec3 sguardo = normalize(CAMERA_POSITION_WORLD - wp);
		em += riflessi(wp, n2, sguardo, smoothstep(0.6, 1.0, acqua)) * 1.25 * smoothstep(0.56, 0.85, acqua) * (0.55 + 0.45 * vn(p * 17.0)) * (mk == 0 ? 1.0 : 0.25); }   // dove ci sono i segni di gioco si vedono i segni
	// fuori dalla vista: scuro, spento e un po' freddo. In vista: piena luce.
	seen = smoothstep(0.15, 0.85, seen); vec3 ombra = mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))), c, 0.35) * vec3(0.165, 0.185, 0.225);
	ALBEDO = mix(ombra, min(c * 1.15, vec3(1.0)), seen); ROUGHNESS = r; METALLIC = me * seen; SPECULAR = 0.35 * mix(0.15, 1.0, seen); EMISSION = em * mix(0.5, 1.0, seen);
}
