shader_type spatial;
// Presidio (mappa zombie): terreno, taglio e costruzioni con un materiale solo, come avamposto.gdshader. Casella = un pixel di `cells`: r zona, g evidenziata, a quota (mezzi piani x 40).
// Zone: 0 erba, 1 strada, 2 metropolitana, 3 piazzale, 4 casa, 5 officina, 6 campo, 7 farmacia, 8 marciapiede, 9 ponte, 11 autobus. COLOR.r * 16: 0-11 come l'Avamposto, 12 vernice, 13 cemento, 14 vetro e insegne, 15 gomma. COLOR.g la tinta del pezzo, COLOR.b * 16 la vernice.
uniform sampler2D cells : filter_nearest, repeat_disable;
uniform sampler2D fog_map : filter_linear, repeat_disable, hint_default_white;
uniform sampler2D grana : filter_linear, repeat_enable;
uniform sampler2D piede : filter_linear, repeat_disable, hint_default_white;
uniform vec2 map_size = vec2(28.0, 20.0);
uniform float fog_on = 1.0;
uniform float grid = 1.0;
// Notte di pioggia: le lampade che si specchiano nel bagnato. xyz dove, w quanto. Le da MappaPresidio.SPECCHI.
uniform vec2 corsia = vec2(5.0, 11.0);   // la strada, dalla riga alla riga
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
// La scia di luce sull'asfalto bagnato: stretta di lato e lunga verso chi guarda, rotta dove l'acqua e poca.
vec3 riflessi(vec3 p, vec3 n, vec3 v, float liscio) {
	vec3 d = reflect(-v, n); vec2 dh = normalize(d.xz + vec2(1e-4)); vec2 lato = vec2(-dh.y, dh.x); vec3 t = vec3(0.0); float stretta = mix(5.0, 16.0, liscio);
	for (int i = 0; i < 10; i++) {
		vec3 l = specchi[i].xyz - p; float av = dot(l.xz, dh); float q = dot(l.xz, lato); float alto = l.y - av * d.y / max(length(d.xz), 0.05);   // quanto passa sopra o sotto la lampada
		t += specchi_tinta[i] * specchi[i].w * step(l.y, 1.85) * smoothstep(-0.2, 0.5, av) * exp(-q * q * stretta - alto * alto * mix(0.55, 1.6, liscio)) / (1.0 + 0.05 * av * av); }
	return t / (1.0 + 0.55 * max(t.r, max(t.g, t.b))); }   // forte ma mai bruciato
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz); }
#include "res://mappe/minerali.gdshaderinc"
void fragment() {
	int tipo = int(COLOR.r * 16.0 + 0.5); float id = COLOR.g; vec3 c = vec3(0.2); float r = 0.92; float me = 0.0; vec3 em = vec3(0.0); bool sopra = wn.y > 0.72; float ripido = 1.0 - smoothstep(0.62, 0.86, wn.y);
	vec2 davanti = tipo > 0 && !sopra ? wp.xz + wn.xz * 0.35 : wp.xz + wn.xz * 0.12; float seen = mix(1.0, texture(fog_map, davanti / map_size).r, fog_on);
	vec4 cd = texture(cells, clamp(wp.xz / map_size, vec2(0.001), vec2(0.999))); int zone = int(cd.r * 255.0 + 0.5); float q = cd.a * 255.0 / 40.0;
	vec2 p = wp.xz; vec2 v = abs(wn.x) > abs(wn.z) ? wp.zy : wp.xy; vec2 u = sopra ? p : v; float n = fbm(p * 1.3); float g2 = vn(p * 38.0);
	bool piana = false; float acqua = 0.0;   // quanto e bagnato: 0.3 umido, 1 pozza
	if (tipo == 0) {
		piana = sopra; vec3 fango = mix(vec3(0.040, 0.034, 0.029), vec3(0.112, 0.092, 0.072), n) * (0.62 + 0.5 * vn(p * 5.0)) * (0.80 + 0.4 * g2); float poz = smoothstep(0.60, 0.64, fbm(p * 0.9 + 44.0));
		float cr = smoothstep(0.0045, 0.0015, abs(vn(p * 1.1 + 3.0) * 0.55 + vn(p * 3.7 + 9.0) * 0.30 + vn(p * 13.0) * 0.15 - 0.5) * 0.30) * smoothstep(0.42, 0.55, vn(p * 0.6 + 17.0));   // crepe sottili, solo qua e la
		if (zone == 0 || zone == 6) {   // erba fredda e spelacchiata; 6 il sentiero del campo
			float e = smoothstep(0.36, 0.52, fbm(p * 0.8 + 11.0) + 0.18 * (vn(p * 9.0) - 0.5) - (zone == 6 ? 0.20 : 0.0)); vec3 erba = mix(vec3(0.030, 0.050, 0.032), vec3(0.098, 0.140, 0.074), vn(p * vec2(31.0, 23.0)) * 0.6 + 0.4 * vn(p * 6.0)) * (0.7 + 0.5 * n); vec3 terra = mix(vec3(0.060, 0.058, 0.054), vec3(0.150, 0.138, 0.118), n) * (0.7 + 0.4 * g2);
			c = mix(terra, erba, e); if (!sopra) {   // il muro di contenimento: pietre a corsi, con l'erba nelle fughe
				vec2 b = vec2(v.x * 2.1, wp.y * 4.6); b.x += 0.43 * h21(vec2(floor(b.y), 3.0)) + 0.12 * vn(v * 3.0); b.y += 0.16 * (vn(v * vec2(2.4, 5.0)) - 0.5); vec2 f2 = fract(b); vec2 e2 = min(f2, 1.0 - f2) * vec2(1.0, 0.55); float id2 = h21(floor(b) + 5.0);
				c = mix(vec3(0.080, 0.088, 0.094), vec3(0.168, 0.170, 0.162), id2) * (0.62 + 0.55 * vn(v * 9.0)) * (0.80 + 0.35 * vn(v * 34.0)); c = mix(vec3(0.024, 0.027, 0.024), c, smoothstep(0.02, 0.11, min(e2.x, e2.y))); c = mix(c, erba, 0.75 * smoothstep(0.52, 0.66, fbm(v * 2.0))); piana = false; } }
		else if (zone == 1 || zone == 9) {   // asfalto: freddo, rattoppato, crepato
			c = mix(vec3(0.058, 0.063, 0.071), vec3(0.118, 0.126, 0.138), 0.55 * n + 0.45 * vn(p * 52.0)); c = mix(c, vec3(0.040, 0.043, 0.050), smoothstep(0.60, 0.63, fbm(floor(p * 0.7) * 3.7 + 0.2 * vn(p * 4.0)))); c *= 1.0 - 0.75 * cr;
			float l = 0.0; if (zone == 1) { l = step(abs(p.y - 0.5 * (corsia.x + corsia.y)), 0.055) * step(fract(p.x / 2.0), 0.55); l = max(l, step(abs(p.y - corsia.x - 0.12), 0.045)); l = max(l, step(abs(p.y - corsia.y + 0.12), 0.045)); } else l = step(abs(p.x - 24.0), 0.05) * step(fract(p.y / 1.6), 0.55);
			c = mix(c, vec3(0.50, 0.49, 0.42), l * smoothstep(0.30, 0.5, vn(p * 7.0) * 0.6 + 0.4 * vn(p * 24.0)) * 0.85); c *= 0.80; }
		else if (zone == 3 || zone == 5) {   // cemento a lastre, con l'olio
			vec2 q2 = abs(fract(p / 2.0 + 0.5) - 0.5) * 2.0; c = mix(vec3(0.135, 0.142, 0.146), vec3(0.235, 0.242, 0.240), n) * (0.78 + 0.34 * g2); c *= 1.0 - 0.55 * smoothstep(0.03, 0.0, min(q2.x, q2.y)); c *= 1.0 - 0.6 * cr; float olio = smoothstep(0.57, 0.66, fbm(p * 1.3 + 21.0)); c = mix(c, vec3(0.022, 0.023, 0.028), olio * 0.85); if (zone == 5) c *= 0.72; r = mix(0.85, 0.25, olio); }
		else if (zone == 2) {   // la metropolitana: piastrelle sporche, striscia gialla al bordo
			vec2 q2 = fract(p * 4.0); vec2 e2 = min(q2, 1.0 - q2); c = mix(vec3(0.115, 0.135, 0.140), vec3(0.215, 0.240, 0.240), h21(floor(p * 4.0))) * (0.6 + 0.6 * n) * smoothstep(0.0, 0.06, min(e2.x, e2.y)); c = mix(c, vec3(0.44, 0.33, 0.045) * (0.6 + 0.5 * g2), step(abs(p.y - 17.12), 0.07)); r = 0.5; }
		else if (zone == 7) {   // la farmacia: piastrelle chiare a scacchi, sporche e insanguinate
			vec2 q2 = fract(p * 2.0); vec2 e2 = min(q2, 1.0 - q2); float sc = mod(floor(p.x * 2.0) + floor(p.y * 2.0), 2.0); c = mix(vec3(0.150, 0.205, 0.195), vec3(0.330, 0.355, 0.340), sc) * (0.62 + 0.5 * n) * (0.45 + 0.55 * smoothstep(0.0, 0.03, min(e2.x, e2.y))); c = mix(c, vec3(0.055, 0.052, 0.046), 0.7 * smoothstep(0.55, 0.68, fbm(p * 1.6 + 31.0))); r = 0.45; }
		else if (zone == 8) {   // marciapiede
			vec2 q2 = fract(p); vec2 e2 = min(q2, 1.0 - q2); c = mix(vec3(0.120, 0.124, 0.128), vec3(0.205, 0.208, 0.205), 0.5 * n + 0.5 * h21(floor(p))) * (0.75 + 0.35 * g2); c *= 1.0 - 0.6 * smoothstep(0.04, 0.0, min(e2.x, e2.y)); c = mix(c, vec3(0.045, 0.060, 0.035), 0.8 * smoothstep(0.60, 0.70, fbm(p * 1.7 + 60.0))); c *= 1.0 - 0.5 * cr; }
		else if (zone == 4) { float a = floor(p.y * 5.0); float k = h21(vec2(a, floor(p.x * 0.7 + a * 0.37))); c = grigio(p.yx, k) * vec3(1.05, 0.92, 0.78) * smoothstep(0.0, 0.05, min(fract(p.y * 5.0), 1.0 - fract(p.y * 5.0))); c = mix(c, fango, 0.6 * smoothstep(0.58, 0.66, fbm(p * 1.2 + 3.0))); r = 0.7; }
		else if (zone == 11) { c = vec3(0.075, 0.080, 0.088) * (0.7 + 0.6 * step(0.5, fract(p.y * 14.0))) * (0.7 + 0.5 * n); r = 0.6; }
		if (sopra && (zone == 1 || zone == 3 || zone == 8 || zone == 9)) {   // la pioggia: tutto scuro e lucido, le pozze dove il terreno cede e lungo i cordoli
			float bordo = zone == 1 ? 0.10 * smoothstep(0.7, 0.0, min(abs(p.y - corsia.x - 0.3), abs(p.y - corsia.y + 0.3))) : 0.0; float w = fbm(p * vec2(0.62, 0.85) + 44.0) + 0.05 * vn(p * 7.0) + bordo;
			poz = smoothstep(0.515, 0.550, w); acqua = mix(0.42 + 0.25 * vn(p * 3.1), 1.0, poz); c *= mix(zone == 1 || zone == 9 ? 0.80 : 0.62, 0.30, poz); c = mix(c, c * 0.72, smoothstep(0.475, 0.515, w) * (1.0 - poz)); c += vec3(0.010, 0.015, 0.023) * poz; r = mix(0.55, 0.10, poz); }
		if (!sopra && zone != 0 && zone != 6) c = vec3(0.175, 0.182, 0.186) * (0.65 + 0.5 * fbm(v * 3.0));
		if (zone != 4 && zone != 6 && zone != 7) c *= 0.80;
		c *= mix(0.26, 1.0, texture(piede, p / map_size).r);
	} else if (tipo == 1) { float s = floor(wp.y * 6.0 + 1.6 * fbm(vec2(v.x * 0.35, 3.0))); c = mix(vec3(0.060, 0.048, 0.038), vec3(0.135, 0.105, 0.080), h21(vec2(s, 2.0))) * (0.6 + 0.65 * fbm(v * 2.4)); }
	else if (tipo == 2) { c = legno(sopra ? p : v, id) * 0.80; if (sopra) c *= 1.35; }
	else if (tipo == 3) { float o = sin(v.x * 62.0); c = mix(vec3(0.15, 0.175, 0.185), vec3(0.21, 0.080, 0.032), smoothstep(0.42, 0.62, fbm(v * 2.2 + id * 20.0))) * (0.62 + 0.30 * o) * (0.75 + 0.5 * vn(v * 9.0)); r = 0.55; me = 0.35; }
	else if (tipo == 4) { vec3 i = mix(vec3(0.215, 0.235, 0.225), vec3(0.345, 0.365, 0.345), fbm(u * 1.5)) * (0.82 + 0.25 * vn(u * 24.0)); i *= 0.55 + 0.45 * smoothstep(0.0, 0.5, fract(wp.y / 1.2 + 0.001) * 1.2 + 0.25 * vn(u * 4.0)); float f = fbm(u * 1.35 + 17.0); c = mix(i, mattoni(u), smoothstep(0.545, 0.56, f)); c *= 1.0 - 0.45 * smoothstep(0.03, 0.0, abs(f - 0.545)); if (sopra) c = mattoni(p) * 0.8; }
	else if (tipo == 5) c = mattoni(u);
	else if (tipo == 6) { vec2 k = sopra && zone == 4 ? p.yx : (sopra ? p.yx : v); float w = id; if (sopra && zone == 4) { float a = floor(p.y * 5.0); w = h21(vec2(a, floor(p.x * 0.7 + a * 0.37))); } c = legno(k, w) * 1.15; if (sopra && zone == 4) c *= smoothstep(0.0, 0.05, min(fract(p.y * 5.0), 1.0 - fract(p.y * 5.0))); if (!sopra) { float a = fract(v.x * 5.0); c *= mix(1.0, smoothstep(0.0, 0.05, min(a, 1.0 - a)), 0.8); } r = 0.82; }
	else if (tipo == 9) {   // tronchi incatramati: scuri, umidi in basso, e in cima il taglio chiaro che disegna le mura da lontano
		c = asse(v, id, vec3(0.026, 0.026, 0.028), vec3(0.115, 0.108, 0.100)); float alto = wp.y - 1.2; c = mix(c * vec3(0.62, 0.72, 0.55), c, smoothstep(0.02, 0.45, alto + 0.2 * vn(v * 6.0)));
		if (sopra) c = mix(vec3(0.225, 0.185, 0.135), vec3(0.345, 0.285, 0.205), id) * (0.62 + 0.55 * vn(p * 34.0)); r = 0.8; }
	else if (tipo == 10) {   // vernice rossa scrostata
		vec3 nudo = grigio(v, id) * vec3(0.62, 0.52, 0.46); vec3 rosso = asse(v, id, vec3(0.085, 0.018, 0.014), vec3(0.235, 0.056, 0.038)); c = mix(rosso, nudo, smoothstep(0.52, 0.60, vn(v * vec2(11.0, 2.4) + id * 13.0) * 0.6 + 0.4 * fbm(v * 1.7 + 9.0)));
		c *= 0.55 + 0.45 * smoothstep(0.0, 0.5, wp.y - 1.2); if (sopra) c = mix(vec3(0.20, 0.17, 0.14), vec3(0.32, 0.27, 0.21), id); }
	else if (tipo == 11) c = grigio(sopra ? p.yx : v, id);
	else if (tipo == 12) {   // vernice su lamiera: COLOR.b dice quale. Ruggine e graffi in basso
		int k = int(COLOR.b * 16.0 + 0.5); vec3 t = k == 1 ? vec3(0.52, 0.34, 0.035) : k == 2 ? vec3(0.125, 0.150, 0.082) : k == 3 ? vec3(0.44, 0.45, 0.43) : k == 4 ? vec3(0.34, 0.045, 0.030) : k == 5 ? vec3(0.055, 0.215, 0.205) : k == 6 ? vec3(0.045, 0.105, 0.215) : k == 7 ? vec3(0.030, 0.032, 0.036) : k == 8 ? mix(vec3(0.46, 0.33, 0.03), vec3(0.025), step(0.5, fract((v.x + v.y) * 3.2))) : vec3(0.185, 0.200, 0.215);
		float gr = fbm(u * 3.1 + id * 9.0) + 0.16 * smoothstep(0.5, 0.0, wp.y - 1.2); c = t * (0.70 + 0.45 * vn(u * 4.0)); c = mix(c, mix(vec3(0.115, 0.045, 0.022), vec3(0.055, 0.050, 0.048), vn(u * 23.0)), smoothstep(0.60, 0.70, gr)); r = 0.48; me = 0.15; }
	else if (tipo == 13) {   // cemento e intonaco dipinto: COLOR.b 0 grigio, 5 verde acqua, 3 bianco sporco
		int k = int(COLOR.b * 16.0 + 0.5); vec3 t = k == 5 ? vec3(0.115, 0.235, 0.225) : k == 3 ? vec3(0.335, 0.345, 0.330) : k == 7 ? vec3(0.070, 0.074, 0.080) : vec3(0.190, 0.198, 0.202); vec3 nudo = vec3(0.150, 0.150, 0.146) * (0.7 + 0.6 * vn(u * 19.0));
		c = mix(t, nudo, smoothstep(0.55, 0.62, fbm(u * 1.4 + 5.0))) * (0.72 + 0.42 * fbm(u * 3.0)) * (0.85 + 0.25 * vn(u * 45.0)); if (!sopra) c *= 0.72 + 0.28 * smoothstep(0.35, 0.65, vn(vec2(v.x * 9.0, v.y * 0.8))); }
	else if (tipo == 14) { int k = int(COLOR.b * 16.0 + 0.5); c = vec3(0.016, 0.022, 0.028) + 0.03 * step(0.75, fract((v.x + v.y) * 0.9)); r = 0.12; if (k == 1) { em = vec3(1.0, 0.58, 0.22) * (0.50 + 0.35 * vn(v * 5.0)); } else if (k == 5) em = vec3(0.10, 1.0, 0.45) * 1.7; else if (k == 4) em = vec3(1.0, 0.10, 0.05) * 1.6; else if (k == 3) em = vec3(1.0, 0.95, 0.82) * 2.4; }   // vetro, e insegne accese
	else if (tipo == 15) { c = vec3(0.022, 0.023, 0.025) * (0.7 + 0.7 * vn(u * 30.0)); r = 0.85; }   // gomma
	else if (tipo >= 16) { bool bus = wp.x > 10.9 && wp.x < 16.1 && wp.z > 10.8 && wp.z < 12.2; c = (bus ? vec3(0.50, 0.33, 0.035) : vec3(0.205, 0.212, 0.214)) * (0.62 + 0.5 * n) * (0.8 + 0.3 * vn(u * 30.0)); r = bus ? 0.5 : 0.9; }   // i davanzali di FinestreVista
	else if (tipo == 7) { c = mix(vec3(0.10, 0.105, 0.11), vec3(0.20, 0.09, 0.045), smoothstep(0.4, 0.65, fbm(u * 5.0))); r = 0.5; me = 0.5; }
	else { c = mix(vec3(0.170, 0.158, 0.118), vec3(0.265, 0.245, 0.180), id) * (0.70 + 0.35 * vn(u * 60.0)) * (0.6 + 0.5 * smoothstep(-0.6, 0.6, wn.y)); }
	if (tipo > 0 && sopra && q > 2.5 && abs(wp.y - q * 0.6) < 0.05) piana = true;
	float rilievo = (tipo == 5 || tipo == 13) ? 0.8 : ((tipo == 0 && zone != 4 && zone != 0) ? 0.65 : 0.0);
	finitura_minerale(c, r, NORMAL, wp - vec3(0.,1.2,0.), wn, mat3(VIEW_MATRIX), rilievo*(1.0-acqua), (tipo == 0 && zone == 7) ? 2.0 : 0.0);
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
