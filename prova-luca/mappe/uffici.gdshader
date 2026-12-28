shader_type spatial;
// Uffici: un pavimento e una tinta di parete per stanza. Le pareti prendono la stanza dalla casella che hanno davanti, quindi ogni lato ha il suo colore.
// Zone: 0 ingresso, 1 corridoio, 2 ufficio, 3 open space, 4 atrio, 5 archivio, 6 server, 7 riunioni, 8 scale.
uniform bool is_wall = false;
uniform sampler2D cells : filter_nearest, repeat_disable;
uniform sampler2D fog_map : filter_linear, repeat_disable, hint_default_white;
uniform vec2 map_size = vec2(24.0, 18.0);
uniform float fog_on = 1.0;
uniform float grid = 1.0;
#include "res://mappe/caselle.gdshaderinc"
varying vec3 wp; varying vec3 wn;
#include "res://mappe/superfici.gdshaderinc"
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz); }
#include "res://mappe/minerali.gdshaderinc"
void fragment() {
	vec3 c; float r = 0.85; float m = 0.0; vec3 em = vec3(0.0);
	float seen = mix(1.0, texture(fog_map, wp.xz / map_size).r, fog_on);
	if (is_wall) {
		vec2 p = abs(wn.x) > 0.5 ? wp.zy : wp.xy; float n = fbm(p * 3.0);
		if (wn.y > 0.5) { float k = vn(wp.xz * 9.0); c = vec3(0.34, 0.335, 0.325) * (0.72 + 0.45 * k) * (0.85 + 0.3 * vn(wp.xz * 42.0)); r = 0.85; }
		else {
			vec2 q = (wp.xz + wn.xz * 0.35) / map_size; bool fuori = q.x < 0.0 || q.y < 0.0 || q.x > 1.0 || q.y > 1.0;
			if (fuori) {   // facciata: pannelli di cemento
				vec2 f = abs(fract(vec2(p.x / 2.0, p.y / 0.92)) - 0.5); c = vec3(0.23, 0.235, 0.24) * (0.6 + 0.7 * n); c *= 0.5 + 0.5 * smoothstep(0.0, 0.012, 0.5 - f.x);
			} else {
				int z = int(texture(cells, q).r * 255.0 + 0.5);
				vec3 su[9] = { vec3(0.36, 0.37, 0.37), vec3(0.40, 0.40, 0.36), vec3(0.42, 0.36, 0.27), vec3(0.34, 0.39, 0.42), vec3(0.43, 0.40, 0.33), vec3(0.35, 0.38, 0.31), vec3(0.26, 0.30, 0.34), vec3(0.40, 0.33, 0.28), vec3(0.37, 0.38, 0.36) };
				vec3 giu[9] = { vec3(0.13, 0.17, 0.21), vec3(0.17, 0.24, 0.24), vec3(0.20, 0.115, 0.06), vec3(0.09, 0.17, 0.25), vec3(0.17, 0.10, 0.055), vec3(0.17, 0.21, 0.13), vec3(0.09, 0.11, 0.13), vec3(0.22, 0.075, 0.06), vec3(0.13, 0.20, 0.15) };
				bool legno = z == 2 || z == 4 || z == 7; float meta = legno ? 0.40 : 0.34;
				c = su[z] * (0.72 + 0.45 * n); r = 0.9;
				if (p.y < meta) { c = giu[z] * (0.75 + 0.5 * n); r = 0.6;
					if (legno) { vec2 d = vec2(abs(fract(p.x * 2.0) - 0.5), p.y); c *= 0.8 + 0.4 * vn(vec2(p.x * 70.0, p.y * 5.0)); float cor = step(0.36, d.x) + step(p.y, 0.11) + step(meta - 0.06, p.y); c *= cor > 0.5 ? 1.18 : 0.82; } }
				c = mix(c, legno ? giu[z] * 1.7 : vec3(0.42, 0.42, 0.40), step(abs(p.y - meta), 0.011));
				// intonaco saltato: sotto ci sono i mattoni
				float buco = fbm(p * vec2(1.5, 1.9) + wn.xz * 31.0 + floor(wp.xz.yx * 0.02)); float lim = 0.655;
				if (buco > lim) {
					vec2 b = vec2(p.x * 4.6, p.y * 11.0); b.x += 0.5 * mod(floor(b.y), 2.0); vec2 f = fract(b); float id = h21(floor(b)); vec3 mat = mix(vec3(0.25, 0.105, 0.065), vec3(0.36, 0.18, 0.11), id) * (0.6 + 0.8 * n);
					mat = mix(vec3(0.20, 0.19, 0.17), mat, step(0.06, f.x) * step(0.11, f.y)); c = mix(vec3(0.50, 0.49, 0.45), mat, smoothstep(lim + 0.004, lim + 0.016, buco)); r = 0.95;
				}
				c *= 1.0 - 0.38 * smoothstep(0.55, 0.75, fbm(vec2(p.x * 4.0, p.y * 0.6) + 13.0));   // colature
				c = mix(c, vec3(0.045), step(p.y, 0.05));
			}
			c *= 0.55 + 0.45 * smoothstep(0.0, 0.35, p.y);
		}
		finitura_minerale(c, r, NORMAL, wp, wn, mat3(VIEW_MATRIX), 0.91, 0.0);
	} else {
		vec2 p = wp.xz; vec4 cd = texture(cells, p / map_size); int zone = int(cd.r * 255.0 + 0.5); int mark = int(cd.g * 255.0 * CASELLE_VISTE + 0.5);
		float n = fbm(p * 0.9); float g2 = vn(p * 38.0); vec2 f = fract(p); vec2 e = min(f, 1.0 - f); float ed = min(e.x, e.y); float px = fwidth(p.x) + fwidth(p.y);
		float muro = texture(piede, p / map_size).r; float macchia = 0.86 + 0.28 * n; float sporco = 1.0 - smoothstep(0.0, 0.55 + 0.5 * vn(p * 3.1), muro);
		if (zone == 0) { vec2 t = p * 1.0; c = vec3(0.115, 0.128, 0.150) * (0.86 + 0.28 * h21(floor(t))) * macchia * (0.82 + 0.36 * vn(p * 60.0)) * smusso(t, 0.02); c *= 0.42 + 0.58 * fuga(t, 0.012); c *= crepe(p, 0.35); r = 0.45 + 0.25 * n;   // ingresso: ardesia
		} else if (zone == 1) { vec2 t = p * 2.0; vec2 q = floor(t); float id = h21(q); c = mix(vec3(0.270, 0.280, 0.255), vec3(0.310, 0.318, 0.290), id); c = mix(c, vec3(0.085, 0.165, 0.160), step(0.90, id)); c *= macchia * (0.93 + 0.14 * vn(p * 52.0)) * smusso(t, 0.022); c *= 0.45 + 0.55 * fuga(t, 0.015); c *= crepe(p, 0.32); r = 0.34 + 0.25 * n;   // corridoio: linoleum chiaro
		} else if (zone == 2) { vec2 q = vec2(p.x * 1.1, p.y * 5.0); q.x += h21(vec2(floor(q.y), 3.0)) * 7.0; float id = h21(floor(q)); c = mix(vec3(0.185, 0.092, 0.040), vec3(0.300, 0.168, 0.080), id) * macchia * (0.70 + 0.55 * vn(vec2(p.x * 7.0 + id * 20.0, p.y * 85.0))); vec2 j = fract(q); c *= 0.35 + 0.65 * smoothstep(0.02, 0.09, min(j.y, 1.0 - j.y)) * step(0.012, j.x); r = 0.42 + 0.25 * n;   // ufficio: parquet
		} else if (zone == 3 || zone == 7) { vec2 t = floor(p * 2.0); bool k = mod(t.x + t.y, 2.0) > 0.5; vec3 a = zone == 3 ? vec3(0.058, 0.108, 0.165) : vec3(0.180, 0.048, 0.040); float s = k ? vn(vec2(p.x * 5.0, p.y * 90.0)) : vn(vec2(p.x * 90.0, p.y * 5.0)); c = a * macchia * (0.72 + 0.5 * s) * (k ? 1.15 : 0.93); if (zone == 3 && h21(t + 9.0) > 0.94) c = vec3(0.27, 0.175, 0.045) * macchia * (0.72 + 0.5 * s); r = 0.97;   // moquette
		} else if (zone == 4) {   // atrio: marmo a scacchi grandi, venature sottili
			vec2 t = floor(p); float ven = abs(fbm(p * 1.3 + 2.0 * vn(p * 0.9) + 9.0 * h21(t)) - 0.5); bool chiaro = mod(t.x + t.y, 2.0) > 0.5; c = chiaro ? vec3(0.325, 0.305, 0.265) : vec3(0.060, 0.066, 0.078); c *= macchia * smusso(p, 0.014); c = mix(chiaro ? vec3(0.235, 0.215, 0.180) : vec3(0.135, 0.135, 0.130), c, smoothstep(0.0, 0.018, ven)); c *= 0.50 + 0.50 * fuga(p, 0.009); r = 0.16 + 0.22 * n;
		} else if (zone == 5) { vec2 t = p * 1.0; c = vec3(0.150, 0.200, 0.118) * (0.90 + 0.2 * h21(floor(t))) * macchia * (0.86 + 0.28 * g2) * smusso(t, 0.02); c *= 0.50 + 0.50 * fuga(t, 0.012); r = 0.5 + 0.2 * n;   // archivio: linoleum verde
		} else if (zone == 6) { vec2 t = p * 2.0; vec2 d = fract(p * 16.0) - 0.5; c = vec3(0.185, 0.215, 0.250) * macchia * smusso(t, 0.03); if (h21(floor(t) + 2.0) > 0.55) c *= 0.45 + 0.55 * step(0.26, length(d)); c *= 0.35 + 0.65 * fuga(t, 0.025); r = 0.36; m = 0.4;   // sala server: pavimento rialzato
		} else { c = vec3(0.205, 0.208, 0.200) * macchia * (0.86 + 0.28 * g2) * smusso(p * 0.5, 0.01); c *= 0.50 + 0.50 * fuga(p * 0.5, 0.008); c *= crepe(p, 0.5); r = 0.85; }
		float calce = smoothstep(0.66, 0.74, fbm(p * 0.7 + 50.0)); c = mix(c, vec3(0.21, 0.20, 0.18) * (0.7 + 0.6 * g2), calce * 0.35); r = mix(r, 0.95, max(calce, sporco));   // calcinacci, in pochi punti
		c = mix(c, vec3(0.062, 0.056, 0.048) * (0.7 + 0.6 * g2), 0.60 * sporco); c *= mix(0.55, 1.0, muro);
		finitura_minerale(c, r, NORMAL, wp, wn, mat3(VIEW_MATRIX), zone == 1 || zone == 3 || zone == 7 ? 0.60 : (zone == 4 ? 0.27 : 0.0), zone == 4 ? 0.0 : 2.0);
		float gl = 1.0 - smoothstep(0.012, 0.012 + px, ed);
		c = mix(c, c * 0.35 + vec3(0.03), gl * 0.65 * grid);
		if (mark == 1 && casella_stile >= 0) casella(c, em, p, px * 0.5, grid, map_size, cells);
		else if (mark > 0) {
			vec3 mc = mark == 1 ? vec3(0.05, 0.42, 1.0) : mark == 2 ? vec3(0.1, 1.0, 0.45) : mark == 3 ? vec3(1.0, 0.62, 0.05) : vec3(1.0, 0.12, 0.08);
			float b = smoothstep(0.045, 0.055, ed) * (1.0 - smoothstep(0.075, 0.085, ed));
			float hatch = mark >= 2 ? step(0.72, fract((p.x + p.y) * 3.0)) * 0.5 : 0.0;
			c = mix(c, (0.03 + dot(c, vec3(0.3, 0.59, 0.11))) * mc * 1.25, 0.82 * grid); em = mc * (b * 0.95 + step(0.05, ed) * (0.10 + 0.16 * hatch)) * grid;
		}
	}
	// fuori dalla vista: scuro, spento e un po' freddo. In vista: piena luce.
	seen = smoothstep(0.15, 0.85, seen);
	vec3 ombra = mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))), c, 0.35) * vec3(0.125, 0.145, 0.185);
	ALBEDO = mix(ombra, min(c * 1.22, vec3(1.0)), seen); ROUGHNESS = r; METALLIC = m; SPECULAR = 0.4 * mix(0.15, 1.0, seen); EMISSION = em * mix(0.5, 1.0, seen);
}
