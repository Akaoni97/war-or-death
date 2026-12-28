shader_type spatial;
// Trincee: terreno, taglio del diorama, bunker, rudere e ponte con un materiale solo. Casella = un pixel di `cells`: r zona, g evidenziata, a quota (mezzi piani x 40).
// Zone: 0 terreno, 1 strada, 2 trincea, 3 burrone, 4 bunker, 5 rudere, 6 roccia. COLOR.r: 0 terreno, 0.25 taglio, 0.5 cemento, 0.75 pietra, 1 legno.
uniform sampler2D cells : filter_nearest, repeat_disable;
uniform sampler2D fog_map : filter_linear, repeat_disable, hint_default_white;
uniform vec2 map_size = vec2(24.0, 16.0);
uniform float fog_on = 1.0;
uniform float grid = 1.0;
#include "res://mappe/caselle.gdshaderinc"
varying vec3 wp; varying vec3 wn;
#include "res://mappe/superfici.gdshaderinc"
// pietre di fiume legate con la malta, a corsi storti
vec3 sassi(vec2 p, float n) {
	p += 0.07 * (vec2(vn(p * 5.0), vn(p * 5.0 + 30.0)) - 0.5); vec2 b = vec2(p.x * 3.1, p.y * 5.6 + 0.5 * vn(p * 1.7)); b.x += 0.5 * mod(floor(b.y), 2.0) + 0.3 * h21(vec2(floor(b.y), 4.0)); vec2 f = fract(b); float id = h21(floor(b) + 9.0);
	vec3 c = mix(vec3(0.14, 0.137, 0.133), vec3(0.265, 0.24, 0.205), id) * (0.65 + 0.6 * n); vec2 e = min(f, 1.0 - f); return mix(vec3(0.115, 0.11, 0.10), c, smoothstep(0.03, 0.14, min(e.x * 1.5, e.y)));
}
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz); }
#include "res://mappe/minerali.gdshaderinc"
void fragment() {
	vec3 c; float r = 0.92; vec3 em = vec3(0.0); float parte = COLOR.r; bool sopra = wn.y > 0.72; float ripido = 1.0 - smoothstep(0.62, 0.86, wn.y);
	vec2 davanti = parte > 0.3 && !sopra ? wp.xz + wn.xz * 0.35 : wp.xz + wn.xz * 0.12; float seen = mix(1.0, texture(fog_map, davanti / map_size).r, fog_on);
	vec4 cd = texture(cells, clamp(wp.xz / map_size, vec2(0.001), vec2(0.999))); int zone = int(cd.r * 255.0 + 0.5); float q = cd.a * 255.0 / 40.0;
	vec2 p = wp.xz; vec2 v = abs(wn.x) > abs(wn.z) ? wp.zy : wp.xy; float n = fbm(p * 1.3); float g2 = vn(p * 38.0); float nv = fbm(v * 2.4); vec3 neve = vec3(0.400, 0.445, 0.515) * (0.82 + 0.16 * vn(p * vec2(1.6, 4.2)) + 0.10 * vn(p * 11.0) + 0.08 * g2);
	bool piana = false;
	if (parte < 0.1) {
		vec3 fango = mix(vec3(0.088, 0.062, 0.043), vec3(0.152, 0.112, 0.080), n) * (0.72 + 0.42 * vn(p * 4.0)) * (0.74 + 0.52 * g2); fango = mix(fango, vec3(0.21, 0.195, 0.18), 0.6 * smoothstep(0.85, 0.91, vn(p * 12.0)));
		vec3 roccia = mix(vec3(0.105, 0.108, 0.118), vec3(0.215, 0.208, 0.20), fbm(v * vec2(1.6, 3.4) + 3.0)) * (0.55 + 0.75 * nv); roccia *= 0.78 + 0.22 * smoothstep(0.0, 0.03, abs(fbm(v * vec2(2.6, 0.9) + 21.0) - 0.5));
		float scavo = texture(piede, p / map_size).r; float manto = fbm(p * 0.42 + 11.0) + 0.05 * (vn(p * 7.0) - 0.5) + 0.03 * (vn(p * 21.0) - 0.5) - 0.22 * (1.0 - scavo); float quanta = 0.0; piana = sopra && zone != 6;
		if (zone == 0) quanta = smoothstep(0.405, 0.435, manto + (q > 2.5 ? 0.10 : 0.0));
		else if (zone == 1) {   // la strada: ghiaia, due solchi di ruote, neve ai bordi
			fango = mix(vec3(0.165, 0.155, 0.145), vec3(0.24, 0.225, 0.205), n) * (0.6 + 0.55 * vn(p * 17.0)) * (0.8 + 0.4 * g2); float y = abs(p.y - 8.0); float solco = smoothstep(0.13, 0.05, abs(y - 0.40 - 0.05 * vn(vec2(p.x, 2.0)))); fango = mix(fango, vec3(0.085, 0.066, 0.050) * (0.7 + 0.6 * g2), solco * 0.8);
			quanta = smoothstep(0.50, 0.60, fbm(p * 0.85 + 11.0) + 0.24 * smoothstep(0.62, 1.0, y)); }
		else if (zone == 2) { fango *= 0.82; float poz = smoothstep(0.58, 0.63, fbm(p * 1.4 + 44.0)); r = mix(0.92, 0.16, poz); fango = mix(fango, fango * 0.55, poz); }
		else if (zone == 3) {   // greto, con il ruscello gelato in mezzo
			fango = mix(vec3(0.16, 0.16, 0.165), vec3(0.30, 0.29, 0.275), h21(floor(p * 9.0 + vn(p * 5.0)))) * (0.55 + 0.6 * vn(p * 9.0)); float letto = abs(p.x - 12.0 - 0.30 * sin(p.y * 0.8)) + 0.16 * (vn(p * 3.0) - 0.5); float gelo = smoothstep(0.36, 0.30, letto);
			vec3 ghiaccio = mix(vec3(0.13, 0.24, 0.31), vec3(0.42, 0.52, 0.58), smoothstep(0.42, 0.62, fbm(p * 1.7 + 5.0))); ghiaccio += 0.16 * smoothstep(0.012, 0.0, abs(fbm(p * 1.5 + 70.0) - 0.5)); fango = mix(fango, ghiaccio, gelo); r = mix(0.92, 0.18, gelo); quanta = smoothstep(0.55, 0.62, manto) * (1.0 - gelo); }
		else if (zone == 4) { fango = vec3(0.19, 0.185, 0.178) * (0.55 + 0.7 * n) * (0.86 + 0.28 * g2); vec2 sl = abs(fract(p) - 0.5) * 2.0; float ck = abs(fbm(p * 1.1 + 25.0) - 0.5); fango *= 0.55 + 0.45 * smoothstep(0.0, 0.012, ck); quanta = smoothstep(0.62, 0.68, manto); }
		else if (zone == 5) { float a = floor(p.y * 5.0); fango = vec3(0.24, 0.165, 0.10) * (0.5 + 0.7 * h21(vec2(a, floor(p.x * 0.8 + a * 0.37)))) * (0.7 + 0.5 * vn(vec2(p.x * 6.0, p.y * 70.0))); fango *= 0.4 + 0.6 * smoothstep(0.03, 0.09, min(fract(p.y * 5.0), 1.0 - fract(p.y * 5.0)));
			fango = mix(fango, vec3(0.13, 0.105, 0.085) * (0.7 + 0.6 * g2), smoothstep(0.52, 0.60, fbm(p * 1.3 + 60.0))); quanta = smoothstep(0.58, 0.64, manto); }
		else quanta = smoothstep(0.46, 0.60, manto + 0.12) * smoothstep(0.55, 0.80, wn.y) + 0.0;
		c = mix(fango, roccia, max(ripido, zone == 6 ? 0.9 : 0.0)); if (zone == 2) c = mix(c, vec3(0.13, 0.095, 0.065) * (0.6 + 0.7 * nv), ripido);
		if (zone == 6) c = mix(c, neve, 0.85 * smoothstep(2.0, 2.45, wp.y + 0.7 * (nv - 0.5)) * smoothstep(0.12, 0.42, wn.y));   // neve in cima alle guglie
		// ogni tanto un cratere annerito
		vec2 cr = floor(p / 3.0); vec2 cc = (cr + 0.3 + 0.4 * vec2(h21(cr + 1.0), h21(cr + 7.0))) * 3.0; if (zone < 2 && h21(cr + 3.0) > 0.45) { float dd = length(p - cc) + 0.22 * (vn(p * 5.0) - 0.5); quanta *= smoothstep(0.34, 0.62, dd); c = mix(c * 0.42, c, smoothstep(0.10, 0.55, dd)); }
		c = mix(c, neve, clamp(quanta, 0.0, 1.0) * (1.0 - ripido * 0.85) * 0.94);
	} else if (parte < 0.3) {   // il taglio: terra scura sopra, strati di roccia sotto
		float y = wp.y + 0.06 * (fbm(vec2(v.x * 0.7, 1.0)) - 0.5); float s = floor(y * 6.0 + 1.6 * fbm(vec2(v.x * 0.35, 3.0))); c = mix(vec3(0.13, 0.125, 0.13), vec3(0.25, 0.235, 0.22), h21(vec2(s, 2.0))) * (0.6 + 0.65 * nv); c *= 0.7 + 0.3 * smoothstep(0.0, 0.1, fract(y * 6.0 + 1.6 * fbm(vec2(v.x * 0.35, 3.0))));
	} else if (parte < 0.6) {   // cemento armato: impronte delle tavole, scheggiature, colature
		vec2 u = sopra ? p : v; c = vec3(0.225, 0.22, 0.21) * (0.62 + 0.55 * fbm(u * 2.0)) * (0.88 + 0.24 * vn(u * 40.0)); if (!sopra) { c *= 0.80 + 0.20 * smoothstep(0.0, 0.06, fract(u.y * 5.5)); c *= 1.0 - 0.40 * smoothstep(0.52, 0.72, fbm(vec2(u.x * 5.0, u.y * 0.5) + 13.0)); }
		float sch = smoothstep(0.63, 0.65, fbm(u * 2.4 + 8.0)); c = mix(c, vec3(0.19, 0.165, 0.14) * (0.6 + 0.8 * vn(u * 22.0)), sch); if (sopra) { c = mix(c, neve, smoothstep(0.50, 0.56, fbm(p * 1.3 + 3.0))); }
	} else if (parte < 0.85) { c = sopra ? mix(sassi(p, n), neve, smoothstep(0.42, 0.50, fbm(p * 1.6 + 9.0))) : sassi(v, nv); if (!sopra) c *= 0.6 + 0.4 * smoothstep(1.15, 1.6, wp.y + 0.1 * nv);
	} else { vec2 u = sopra ? p : v; c = vec3(0.20, 0.14, 0.09) * (0.6 + 0.7 * vn(vec2(u.x * 5.0, u.y * 60.0))); if (sopra) c = mix(c, neve, smoothstep(0.5, 0.56, fbm(p * 1.6))); }
	if (parte > 0.3 && sopra && wp.y > 1.19 && wp.y < 1.21) { piana = true; c = mix(c, vec3(0.16, 0.15, 0.14) * (0.6 + 0.7 * g2), 0.5 * smoothstep(0.4, 0.6, vn(p * 2.0))); }   // la soletta del ponte
	finitura_minerale(c, r, NORMAL, wp, wn, mat3(VIEW_MATRIX), parte < 0.1 ? (zone == 1 || zone == 2 || zone == 4 ? 0.82 : 0.0) : (parte < 0.6 ? 0.90 : 0.0), 0.0);
	if (piana) {
		vec2 f = fract(p); vec2 e = min(f, 1.0 - f); float ed = min(e.x, e.y); float px = fwidth(p.x) + fwidth(p.y); int mark = int(cd.g * 255.0 * CASELLE_VISTE + 0.5);
		if (parte < 0.1 && q > 1.5 && wp.y < q * 0.6 - 0.35) mark = 0;   // sotto il ponte e sotto i cigli non si va
		float gl = 1.0 - smoothstep(0.012, 0.012 + px, ed); c = mix(c, c * 0.42 + vec3(0.01), gl * 0.60 * grid);
		if (mark == 1 && casella_stile >= 0) casella(c, em, p, px * 0.5, grid, map_size, cells);
		else if (mark > 0) {
			vec3 mc = mark == 1 ? vec3(0.05, 0.42, 1.0) : mark == 2 ? vec3(0.1, 1.0, 0.45) : mark == 3 ? vec3(1.0, 0.62, 0.05) : vec3(1.0, 0.12, 0.08);
			float b = smoothstep(0.045, 0.055, ed) * (1.0 - smoothstep(0.075, 0.085, ed)); float hatch = mark >= 2 ? step(0.72, fract((p.x + p.y) * 3.0)) * 0.5 : 0.0;
			c = mix(c, (0.03 + dot(c, vec3(0.3, 0.59, 0.11))) * mc * 1.25, 0.82 * grid); em = mc * (b * 0.95 + step(0.05, ed) * (0.12 + 0.16 * hatch)) * grid;
		}
	}
	// fuori dalla vista: scuro, spento e un po' freddo. In vista: piena luce.
	seen = smoothstep(0.15, 0.85, seen); vec3 ombra = mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))), c, 0.35) * vec3(0.125, 0.145, 0.185);
	if (parte < 0.1) NORMAL = normalize(mix(NORMAL, normalize(cross(dFdy(VERTEX), dFdx(VERTEX))) * (FRONT_FACING ? 1.0 : -1.0), 0.85 * max(ripido, zone == 6 ? 0.8 : 0.0)));   // la roccia e a facce
	ALBEDO = mix(ombra, min(c * 1.1, vec3(1.0)), seen); ROUGHNESS = r; SPECULAR = 0.35 * mix(0.15, 1.0, seen); EMISSION = em * mix(0.5, 1.0, seen);
}
