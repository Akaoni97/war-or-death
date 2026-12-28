shader_type spatial;
// Favela: strade, case, tetti, scale e passerelle con un materiale solo. Casella = un pixel di `cells`: r zona a terra, g evidenziata, b tinta dell'edificio, a quota (mezzi piani x 40).
// Zone: 0 terra battuta, 1 asfalto vecchio, 2 cemento del vicolo con la canaletta, 3 piastrelle in casa, 4 campetto.
// Tinte: 1 ocra, 2 turchese, 3 rosa, 4 verde, 5 azzurro, 6 arancio, 7 mattoni nudi (torretta), 8 casa sfondata, 9 legno.
// COLOR.r nelle case: 0 muri e tetti, 0.5 gradini, 1 legno. Il pavimento non ha colori: vale is_floor.
uniform bool is_wall = false;
uniform bool is_floor = false;
uniform sampler2D cells : filter_nearest, repeat_disable;
uniform sampler2D fog_map : filter_linear, repeat_disable, hint_default_white;
uniform vec2 map_size = vec2(24.0, 16.0);
uniform float fog_on = 1.0;
uniform float grid = 1.0;
#include "res://mappe/caselle.gdshaderinc"
varying vec3 wp; varying vec3 wn;
#include "res://mappe/superfici.gdshaderinc"
// forati rossi, posati male: la malta sborda
vec3 forati(vec2 p, float n) {
	vec2 b = vec2(p.x * 3.7, p.y * 6.6); b.x += 0.5 * mod(floor(b.y), 2.0); vec2 f = fract(b); float id = h21(floor(b) + 3.0);
	vec3 c = mix(vec3(0.40, 0.155, 0.075), vec3(0.56, 0.255, 0.125), id) * (0.68 + 0.55 * n); c *= 0.84 + 0.16 * step(0.5, fract(f.y * 4.0));
	float m = smoothstep(0.035, 0.06, f.x) * smoothstep(0.07, 0.12, f.y); return mix(vec3(0.34, 0.32, 0.29) * (0.7 + 0.5 * n), c, m);
}
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz); }
#include "res://mappe/minerali.gdshaderinc"
void fragment() {
	vec3 c; float r = 0.88; float m = 0.0; vec3 em = vec3(0.0); float parte = (is_floor || is_wall) ? 0.0 : COLOR.r; bool sopra = wn.y > 0.5;
	vec2 davanti = sopra ? wp.xz : wp.xz + wn.xz * 0.35; float seen = mix(1.0, texture(fog_map, davanti / map_size).r, fog_on);
	vec2 dentro = (sopra ? wp.xz : wp.xz - wn.xz * 0.12) / map_size; vec4 cd = texture(cells, clamp(dentro, vec2(0.001), vec2(0.999)));
	int tinta = int(cd.b * 255.0 + 0.5); int mark = 0; float q = cd.a * 255.0 / 40.0; float n; float g2 = 0.5;
	vec3 tinte[10] = { vec3(0.45,0.42,0.38), vec3(0.72,0.45,0.13), vec3(0.10,0.42,0.42), vec3(0.68,0.27,0.27), vec3(0.24,0.44,0.20), vec3(0.17,0.34,0.60), vec3(0.74,0.29,0.09), vec3(0.45,0.40,0.34), vec3(0.62,0.52,0.36), vec3(0.32,0.20,0.10) };
	if (!sopra) {
		vec2 p = abs(wn.x) > 0.5 ? wp.zy : wp.xy; n = fbm(p * 2.6);
		if (parte > 0.75) { float d = floor(p.y * 9.0); c = vec3(0.30, 0.185, 0.095) * (0.6 + 0.5 * h21(vec2(d, floor(p.x * 1.3)))) * (0.7 + 0.5 * vn(vec2(p.x * 6.0, p.y * 60.0))); }
		else if (parte > 0.25) { c = vec3(0.32, 0.30, 0.27) * (0.55 + 0.7 * n); }
		else {
			if (is_wall) tinta = 8;
			float piano = is_wall ? wp.y : mod(wp.y - 0.001, 1.2); vec3 base = tinte[tinta]; bool alto = !is_wall && wp.y > 1.2;
			if (tinta == 7 && alto) {   // torretta: lamiere e assi inchiodate
				float a = floor(p.x * 2.3); float id = h21(vec2(a, 5.0)); float onda = 0.5 + 0.5 * sin(p.x * 62.0);
				c = mix(vec3(0.33, 0.34, 0.34), vec3(0.20, 0.33, 0.38), step(0.62, id)) * (0.55 + 0.55 * onda) * (0.75 + 0.4 * n); c = mix(c, vec3(0.30, 0.115, 0.045), smoothstep(0.46, 0.66, fbm(p * vec2(3.0, 1.4) + id * 9.0))); r = 0.6; m = 0.25;
				if (id < 0.3) { c = vec3(0.32, 0.20, 0.105) * (0.6 + 0.6 * h21(vec2(floor(p.x * 8.0), 1.0))) * (0.7 + 0.5 * vn(vec2(p.x * 70.0, p.y * 6.0))); r = 0.9; m = 0.0; }
			} else {
				vec3 mat = forati(p, n); c = base * (0.74 + 0.42 * n) * (0.92 + 0.16 * vn(p * 40.0));
				if (piano < 0.30 && tinta != 7) c = mix(c, base * vec3(0.42, 0.40, 0.44), step(piano, 0.27 + 0.012 * n));   // zoccolo piu scuro
				float lim = tinta == 7 ? 0.40 : (tinta == 8 ? 0.50 : 0.60); float buco = fbm(p * vec2(1.25, 1.6) + wn.xz * 31.0 + float(tinta) * 3.7);
				c = mix(c, vec3(0.52, 0.49, 0.44) * (0.7 + 0.4 * n), smoothstep(lim - 0.012, lim, buco)); c = mix(c, mat, smoothstep(lim + 0.004, lim + 0.016, buco));
				bordo_laterizio(c, NORMAL, p, vec2(3.7,6.6), smoothstep(lim+0.004,lim+0.016,buco)*(1.0-step(1.08,piano)), wn, mat3(VIEW_MATRIX));
				if (!is_wall) c = mix(c, vec3(0.44, 0.42, 0.39) * (0.65 + 0.5 * n), step(1.08, piano));   // soletta di cemento
				c *= 1.0 - 0.45 * smoothstep(0.52, 0.74, fbm(vec2(p.x * 5.0, p.y * 0.55) + 13.0)); c *= 0.72 + 0.28 * smoothstep(0.0, 0.5, piano);   // colature e umido in basso
			}
		}
		c *= 0.6 + 0.4 * smoothstep(0.0, 0.3, wp.y);
		finitura_minerale(c, r, NORMAL, wp, wn, mat3(VIEW_MATRIX), parte > 0.75 ? 0.0 : 0.94, 0.0);
	} else {
		vec2 p = wp.xz; vec2 f = fract(p); vec2 e = min(f, 1.0 - f); float ed = min(e.x, e.y); float px = fwidth(p.x) + fwidth(p.y); n = 0.5 + 0.55 * (fbm(p * 0.9) - 0.5); g2 = vn(p * 38.0); float muro = is_floor ? texture(piede, p / map_size).r : 1.0;
		int zone = int(cd.r * 255.0 + 0.5); bool piana = true;
		if (is_wall) { c = forati(p.yx * 2.0, n) * 0.9; piana = false; }
		else if (parte > 0.75) {   // tavolato
			float a = floor(p.x * 5.0); c = vec3(0.36, 0.235, 0.13) * (0.55 + 0.65 * h21(vec2(a, floor(p.y * 0.7)))) * (0.7 + 0.55 * vn(vec2(p.x * 80.0, p.y * 7.0))); c *= 0.35 + 0.65 * smoothstep(0.03, 0.08, min(fract(p.x * 5.0), 1.0 - fract(p.x * 5.0)));
		} else if (parte > 0.25) { c = vec3(0.35, 0.33, 0.30) * (0.55 + 0.70 * n) * (0.82 + 0.36 * g2); piana = parte < 0.45;
		} else if (is_floor) {
			if (zone == 0) { c = mix(vec3(0.165, 0.096, 0.060), vec3(0.232, 0.146, 0.094), n) * (0.80 + 0.28 * vn(p * 4.0)) * (0.78 + 0.44 * g2); c = mix(c, vec3(0.33, 0.24, 0.17), smoothstep(0.83, 0.90, vn(p * 13.0)) * 0.6); c = mix(c, vec3(0.062, 0.088, 0.030) * (0.6 + 0.8 * g2), smoothstep(0.64, 0.70, fbm(p * 0.9 + 31.0) + 0.10 * (vn(p * 9.0) - 0.5))); r = 0.98; }
			else if (zone == 1) { c = vec3(0.082, 0.086, 0.096) * (0.7 + 0.6 * n) * (0.72 + 0.56 * g2); c *= h21(floor(p / vec2(2.0, 3.0)) + 5.0) > 0.7 ? 0.74 : 1.0; c *= crepe(p, 0.6);
				c = mix(c, vec3(0.33, 0.23, 0.145) * (0.7 + 0.5 * g2), 0.75 * smoothstep(0.55, 0.05, muro + 0.5 * (vn(p * 2.6) - 0.5))); float poz = smoothstep(0.66, 0.70, fbm(p * 0.62 + 44.0)); r = mix(0.92, 0.08, poz); c = mix(c, c * 0.4, poz); }
			else if (zone == 2) { c = vec3(0.208, 0.212, 0.196) * (0.7 + 0.6 * n) * (0.82 + 0.36 * g2) * (0.86 + 0.28 * h21(floor(p))) * smusso(p, 0.02); c *= 0.45 + 0.55 * fuga(p, 0.014); c *= crepe(p, 0.5); c = mix(c, vec3(0.070, 0.078, 0.036), 0.65 * smoothstep(0.50, 0.0, muro + 0.5 * (vn(p * 3.0) - 0.5))); }
			else if (zone == 3) { vec2 t = floor(p * 2.0); vec2 j = abs(fract(p * 2.0) - 0.5); vec2 z = abs(fract(p * 2.0 + 0.5) - 0.5); vec3 a = mix(vec3(0.36, 0.305, 0.22), vec3(0.36, 0.12, 0.08), step(z.x + z.y, 0.24)); a = mix(a, vec3(0.10, 0.24, 0.30), step(abs(length(j) - 0.33), 0.035)); c = a * (0.62 + 0.5 * n) * (0.85 + 0.25 * h21(t)); c *= 0.6 + 0.4 * step(max(j.x, j.y), 0.482); r = 0.5 + 0.35 * n; c = mix(c, vec3(0.30, 0.25, 0.19), smoothstep(0.62, 0.72, fbm(p * 0.8 + 60.0)) * 0.6); }
			else { c = mix(vec3(0.215, 0.112, 0.064), vec3(0.275, 0.156, 0.094), n) * (0.88 + 0.16 * vn(p * 5.0)) * (0.80 + 0.40 * g2); c *= 1.0 - 0.16 * smoothstep(0.62, 0.80, vn(vec2(p.x * 1.2, p.y * 7.0))); r = 0.98; }
			c *= mix(0.50, 1.0, muro);
		} else {   // tetti
			bool lamiera = tinta == 3 || tinta == 4 || (tinta == 7 && q > 3.5);
			if (lamiera) {
				vec2 t = vec2(floor(p.x * 1.0 + 0.5 * mod(floor(p.y * 0.66), 2.0)), floor(p.y * 0.66)); float id = h21(t + 2.0); float onda = 0.5 + 0.5 * sin(p.x * 50.0);
				c = mix(vec3(0.40, 0.41, 0.41), vec3(0.27, 0.36, 0.39), step(0.7, id)) * (0.72 + 0.35 * id) * (0.60 + 0.5 * onda) * (0.7 + 0.5 * n); c = mix(c, vec3(0.36, 0.145, 0.055) * (0.6 + 0.6 * onda), smoothstep(0.43, 0.62, fbm(p * vec2(2.2, 1.0) + id * 7.0)));
				c *= 0.55 + 0.45 * smoothstep(0.0, 0.035, min(fract(p.y * 0.66), 1.0 - fract(p.y * 0.66))); r = 0.55; m = 0.3;
			} else {
				c = vec3(0.180, 0.178, 0.176) * (0.7 + 0.6 * n) * (0.80 + 0.40 * g2); vec3 vern = tinta == 2 ? vec3(0.255, 0.082, 0.052) : (tinta == 5 ? vec3(0.110, 0.150, 0.165) : c); c = mix(c, vern * (0.7 + 0.6 * n) * (0.88 + 0.24 * g2), 0.92 * smoothstep(0.64, 0.58, fbm(p * 0.8 + 9.0)));
				c *= crepe(p, 0.55);
			}
			// il cordolo chiaro dove il piano finisce
			vec2 lato = mix(vec2(-1.0), vec2(1.0), step(0.5, f)); float qx = texture(cells, clamp((p + vec2(lato.x, 0.0)) / map_size, vec2(0.001), vec2(0.999))).a * 6.375; float qy = texture(cells, clamp((p + vec2(0.0, lato.y)) / map_size, vec2(0.001), vec2(0.999))).a * 6.375;
			float ciglio = max(step(qx, q - 1.5) * step(e.x, 0.085), step(qy, q - 1.5) * step(e.y, 0.085)); c = mix(c, vec3(0.42, 0.395, 0.345) * (0.75 + 0.5 * vn(p * 14.0)), ciglio * (lamiera ? 0.35 : 0.9));
		}
		finitura_minerale(c, r, NORMAL, wp, wn, mat3(VIEW_MATRIX), parte > 0.75 ? 0.0 : (zone == 3 ? 0.55 : 0.91), zone == 3 && is_floor ? 2.0 : 0.0);
		if (piana) {
			mark = int(cd.g * 255.0 * CASELLE_VISTE + 0.5); if (is_floor && q > 0.5) mark = 0;   // sotto le passerelle non si va
			float gl = 1.0 - smoothstep(0.012, 0.012 + px, ed); c = mix(c, c * 0.35 + vec3(0.02), gl * 0.62 * grid);
			if (mark == 1 && casella_stile >= 0) casella(c, em, p, px * 0.5, grid, map_size, cells);
			else if (mark > 0) {
				vec3 mc = mark == 1 ? vec3(0.05, 0.42, 1.0) : mark == 2 ? vec3(0.1, 1.0, 0.45) : mark == 3 ? vec3(1.0, 0.62, 0.05) : vec3(1.0, 0.12, 0.08);
				float b = smoothstep(0.045, 0.055, ed) * (1.0 - smoothstep(0.075, 0.085, ed)); float hatch = mark >= 2 ? step(0.72, fract((p.x + p.y) * 3.0)) * 0.5 : 0.0;
				c = mix(c, (0.03 + dot(c, vec3(0.3, 0.59, 0.11))) * mc * 1.25, 0.82 * grid); em = mc * (b * 0.95 + step(0.05, ed) * (0.12 + 0.16 * hatch)) * grid;
			}
		}
	}
	// fuori dalla vista: scuro, spento e un po' freddo. In vista: piena luce.
	seen = smoothstep(0.15, 0.85, seen); vec3 ombra = mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))), c, 0.35) * vec3(0.125, 0.145, 0.185);
	ALBEDO = mix(ombra, min(c * 1.1, vec3(1.0)), seen); ROUGHNESS = r; METALLIC = m; SPECULAR = 0.35 * mix(0.15, 1.0, seen); EMISSION = em * mix(0.5, 1.0, seen);
}
