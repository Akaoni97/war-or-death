shader_type spatial;
// Avamposto: terreno, taglio e costruzioni con un materiale solo. Casella = un pixel di `cells`: r zona, g evidenziata, a quota (mezzi piani x 40).
// Zone: 0 erba, 1 strada, 2 trincea, 3 cortile, 4 casa, 5 fienile, 6 assi. COLOR.r * 16: 0 terreno, 1 taglio, 2 pali, 3 lamiera, 4 intonaco, 5 mattoni, 6 assi, 7 ferro, 8 sacco, 9 palizzata, 10 legno rosso del fienile, 11 legno grigio. COLOR.g: la tinta del pezzo.
uniform sampler2D cells : filter_nearest, repeat_disable;
uniform sampler2D fog_map : filter_linear, repeat_disable, hint_default_white;
uniform sampler2D grana : filter_linear, repeat_enable;
uniform sampler2D piede : filter_linear, repeat_disable, hint_default_white;
uniform vec2 map_size = vec2(28.0, 20.0);
uniform float fog_on = 1.0;
uniform float grid = 1.0;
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
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz); }
#include "res://mappe/minerali.gdshaderinc"
void fragment() {
	int tipo = int(COLOR.r * 16.0 + 0.5); float id = COLOR.g; vec3 c = vec3(0.2); float r = 0.92; float me = 0.0; vec3 em = vec3(0.0); bool sopra = wn.y > 0.72; float ripido = 1.0 - smoothstep(0.62, 0.86, wn.y);
	vec2 davanti = tipo > 0 && !sopra ? wp.xz + wn.xz * 0.35 : wp.xz + wn.xz * 0.12; float seen = mix(1.0, texture(fog_map, davanti / map_size).r, fog_on);
	vec4 cd = texture(cells, clamp(wp.xz / map_size, vec2(0.001), vec2(0.999))); int zone = int(cd.r * 255.0 + 0.5); float q = cd.a * 255.0 / 40.0;
	vec2 p = wp.xz; vec2 v = abs(wn.x) > abs(wn.z) ? wp.zy : wp.xy; vec2 u = sopra ? p : v; float n = fbm(p * 1.3); float g2 = vn(p * 38.0);
	bool piana = false;
	if (tipo == 0) {
		piana = sopra; vec3 fango = mix(vec3(0.040, 0.034, 0.029), vec3(0.112, 0.092, 0.072), n) * (0.62 + 0.5 * vn(p * 5.0)) * (0.80 + 0.4 * g2); float poz = smoothstep(0.60, 0.64, fbm(p * 0.9 + 44.0));
		if (zone == 0) {   // erba bassa e spelacchiata
			float e = smoothstep(0.40, 0.54, fbm(p * 0.8 + 11.0) + 0.18 * (vn(p * 9.0) - 0.5)); vec3 erba = mix(vec3(0.020, 0.026, 0.014), vec3(0.076, 0.082, 0.038), vn(p * vec2(31.0, 23.0)) * 0.6 + 0.4 * vn(p * 6.0)) * (0.7 + 0.5 * n); c = mix(fango, erba, e); r = mix(0.94, 0.22, poz * (1.0 - e)); c *= 1.0 - 0.4 * poz * (1.0 - e); }
		else if (zone == 1) { float s = abs(abs(p.x - 13.0) - 0.42 - 0.05 * vn(vec2(p.y * 2.0, 1.0))); float solco = smoothstep(0.16, 0.05, s); c = fango * (1.15 - 0.45 * solco) * (0.85 + 0.3 * step(0.5, fract(p.y * 7.0)) * solco); r = mix(0.92, 0.30, solco * poz); }
		else if (zone == 2) { c = fango * 0.75; float a = fract(p.y * 5.0); c = mix(c, legno(p.yx, h21(vec2(floor(p.y * 5.0), 3.0))) * smoothstep(0.0, 0.08, min(a, 1.0 - a)), 0.85 * step(abs(fract(p.x) - 0.5), 0.36) * step(h21(vec2(floor(p.y * 5.0), 8.0)), 0.82)); c = mix(c, fango * 0.6, ripido); }
		else if (zone == 3) { vec3 ghiaia = mix(vec3(0.046, 0.043, 0.038), vec3(0.128, 0.119, 0.104), 0.35 * h21(floor(p * 34.0 + 2.0 * vn(p * 9.0))) + 0.65 * vn(p * 21.0)) * (0.7 + 0.45 * vn(p * 3.0)); c = mix(fango, ghiaia, smoothstep(0.36, 0.56, fbm(p * 1.1 + 5.0))); r = mix(0.92, 0.25, 0.8 * poz); c *= 1.0 - 0.35 * poz; }
		else if (zone == 5) { vec3 paglia = mix(vec3(0.095, 0.068, 0.030), vec3(0.27, 0.205, 0.092), vn(vec2(p.x * 9.0 + p.y * 4.0, p.y * 60.0)) * 0.5 + 0.5 * vn(vec2(p.x * 60.0, p.y * 8.0 - p.x * 5.0))); c = mix(fango * 1.1, paglia, smoothstep(0.34, 0.52, fbm(p * 1.5 + 3.0))); }
		if (zone == 6) c = fango * 0.7;
		if (zone == 4) { float a = floor(p.y * 5.0); float k = h21(vec2(a, floor(p.x * 0.7 + a * 0.37))); c = legno(p.yx, k) * 1.05 * smoothstep(0.0, 0.05, min(fract(p.y * 5.0), 1.0 - fract(p.y * 5.0))) ; c = mix(c, fango, 0.7 * smoothstep(0.56, 0.66, fbm(p * 1.2 + 60.0))); r = 0.75; }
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
	else if (tipo == 7) { c = mix(vec3(0.10, 0.105, 0.11), vec3(0.20, 0.09, 0.045), smoothstep(0.4, 0.65, fbm(u * 5.0))); r = 0.5; me = 0.5; }
	else { c = mix(vec3(0.170, 0.158, 0.118), vec3(0.265, 0.245, 0.180), id) * (0.70 + 0.35 * vn(u * 60.0)) * (0.6 + 0.5 * smoothstep(-0.6, 0.6, wn.y)); }
	if (tipo > 0 && sopra && q > 2.5 && abs(wp.y - q * 0.6) < 0.05) piana = true;
	finitura_minerale(c, r, NORMAL, wp, wn, mat3(VIEW_MATRIX), tipo == 0 ? (zone == 4 || zone == 0 ? 0.0 : 0.82) : (tipo == 5 || tipo == 11 ? 0.85 : 0.0), 0.0);
	if (piana) {
		vec2 f = fract(p); vec2 e = min(f, 1.0 - f); float ed = min(e.x, e.y); float px = fwidth(p.x) + fwidth(p.y); int mark = int(cd.g * 255.0 * CASELLE_VISTE + 0.5); if (tipo == 0 && q > 2.5) mark = 0;
		float gl = 1.0 - smoothstep(0.012, 0.012 + px, ed); c = mix(c, c * 0.42 + vec3(0.01), gl * 0.55 * grid);
		if (mark == 1 && casella_stile >= 0) casella(c, em, p, px * 0.5, grid, map_size, cells);
		else if (mark > 0) {
			vec3 mc = mark == 1 ? vec3(0.05, 0.42, 1.0) : mark == 2 ? vec3(0.1, 1.0, 0.45) : mark == 3 ? vec3(1.0, 0.62, 0.05) : vec3(1.0, 0.12, 0.08);
			float b = smoothstep(0.045, 0.055, ed) * (1.0 - smoothstep(0.075, 0.085, ed)); float hatch = mark >= 2 ? step(0.72, fract((p.x + p.y) * 3.0)) * 0.5 : 0.0;
			c = mix(c, c * mc * 0.9, 0.80 * grid); em = mc * (b * 0.95 + step(0.05, ed) * (0.12 + 0.16 * hatch)) * grid;
		}
	}
	// fuori dalla vista: scuro, spento e un po' freddo. In vista: piena luce.
	seen = smoothstep(0.15, 0.85, seen); vec3 ombra = mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))), c, 0.35) * vec3(0.165, 0.185, 0.225);
	ALBEDO = mix(ombra, min(c * 1.15, vec3(1.0)), seen); ROUGHNESS = r; METALLIC = me * seen; SPECULAR = 0.35 * mix(0.15, 1.0, seen); EMISSION = em * mix(0.5, 1.0, seen);
}
