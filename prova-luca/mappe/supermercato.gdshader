shader_type spatial;
// Pavimento e muri del Supermercato. Nebbia, griglia ed evidenziazioni uguali ad arch.gdshader: se cambiano la, cambiarle anche qui.
// Zone (MappaSupermercato._cell_image): 0 asfalto, 1 sala, 2 ufficio, 3 deposito freddo, 4 marciapiede.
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
		vec2 p = abs(wn.x) > 0.5 ? wp.zy : wp.xy;
		if (wn.y > 0.5) { c = vec3(0.36, 0.38, 0.40) * (0.85 + 0.3 * vn(wp.xz * 9.0)); r = 0.6; }
		else {
			// dentro: piastrelle bianche con la fascia verde. Fuori: intonaco crema scrostato con la fascia rossa.
			bool fuori = wp.x < 3.98 || wp.x > 20.02 || wp.z < -0.02 || wp.z > 18.02; float n = fbm(p * 3.0);
			if (fuori) {
				c = mix(vec3(0.34, 0.31, 0.25), vec3(0.42, 0.39, 0.32), vn(p * 1.7)) * (0.55 + 0.75 * n);
				c = mix(c, vec3(0.40, 0.055, 0.035) * (0.6 + 0.6 * n), step(p.y, 0.22) * step(0.30, n + 0.12));
				c *= 1.0 - 0.35 * smoothstep(0.52, 0.70, fbm(vec2(p.x * 5.0, p.y * 0.7) + 9.0));
			} else {
				vec2 b = p * 6.0; vec2 f = abs(fract(b) - 0.5); float id = h21(floor(b));
				c = mix(vec3(0.36, 0.38, 0.37), vec3(0.43, 0.44, 0.42), id) * (0.78 + 0.28 * n);
				float fascia = step(0.34, p.y) * step(p.y, 0.50); c = mix(c, vec3(0.03, 0.25, 0.11) * (0.8 + 0.3 * n), fascia);
				c *= 0.45 + 0.55 * fuga(b, 0.045); c = mix(c, vec3(0.20, 0.17, 0.135), step(0.965, id) * 0.9); r = 0.35 + 0.3 * n; c *= 1.0 - 0.30 * smoothstep(0.58, 0.80, fbm(vec2(p.x * 6.0, p.y * 0.8) + 13.0)) * smoothstep(0.0, 0.7, p.y);
			}
			c *= 0.50 + 0.50 * smoothstep(0.0, 0.30, p.y); c = mix(c, vec3(0.035), step(p.y, 0.05));   // battiscopa
		}
		finitura_minerale(c, r, NORMAL, wp, wn, mat3(VIEW_MATRIX), 0.91, abs(wn.y) < 0.5 && wp.x >= 3.98 && wp.x <= 20.02 && wp.z >= -0.02 && wp.z <= 18.02 ? 6.0 : 0.0);
	} else {
		vec2 p = wp.xz; vec4 cd = texture(cells, p / map_size); int zone = int(cd.r * 255.0 + 0.5); int mark = int(cd.g * 255.0 * CASELLE_VISTE + 0.5);
		float n = fbm(p * 0.9); float g2 = vn(p * 38.0); vec2 f = fract(p); vec2 e = min(f, 1.0 - f); float ed = min(e.x, e.y); float muro = texture(piede, p / map_size).r;
		float px = fwidth(p.x) + fwidth(p.y); float macchia = 0.88 + 0.24 * n; float sporco = 1.0 - smoothstep(0.0, 0.55 + 0.5 * vn(p * 3.1), muro);
		if (zone == 0) {   // piazzale: asfalto scuro con qualche rattoppo
			c = vec3(0.066, 0.070, 0.078) * macchia * (0.72 + 0.56 * g2); vec2 z = floor(p / 3.0); c *= h21(z + 5.0) > 0.72 ? 0.72 : 1.0; c *= crepe(p, 0.55);
			float pud = smoothstep(0.66, 0.69, fbm(p * 0.5 + 21.0)); r = mix(0.9, 0.08, pud); c = mix(c, c * 0.5, pud);
		} else if (zone == 1) {   // sala: mattonelle grandi color panna, la navata a scacchi rossi e il fregio verde lungo i muri
			vec2 t = p * 2.0; vec2 q = floor(t); float id = h21(q); float k = abs(p.x - 12.0);
			c = mix(vec3(0.205, 0.194, 0.168), vec3(0.262, 0.250, 0.218), id);
			if (k < 2.0) c = mod(q.x + q.y, 2.0) > 0.5 ? vec3(0.128, 0.043, 0.034) * (0.80 + 0.4 * id) : c * 1.06;
			else if (k > 7.0 && k < 7.5) c = vec3(0.040, 0.115, 0.070) * (0.88 + 0.24 * id);
			c *= macchia * (0.93 + 0.14 * vn(p * 52.0)) * smusso(t, 0.022); r = 0.30 + 0.22 * n; float passi = smoothstep(0.50, 0.78, fbm(vec2(p.x * 0.55, p.y * 2.2) + 4.0)); c *= 1.0 - 0.20 * passi; r += 0.18 * passi;   // strisciate dei carrelli, leggere
			if (id > 0.975) { c = vec3(0.115, 0.108, 0.096) * (0.75 + 0.5 * g2); r = 0.95; }   // mattonella saltata: si vede la colla
			c *= crepe(p, 0.34); c *= 0.42 + 0.58 * fuga(t, 0.016);
		} else if (zone == 2) {   // ufficio: moquette blu a quadri, col pelo girato una volta si e una no
			vec2 t = floor(p * 2.0); bool s = mod(t.x + t.y, 2.0) > 0.5; float pelo = s ? vn(vec2(p.x * 6.0, p.y * 90.0)) : vn(vec2(p.x * 90.0, p.y * 6.0)); c = vec3(0.060, 0.098, 0.155) * macchia * (0.72 + 0.50 * pelo) * (s ? 1.16 : 0.92); r = 0.97;
		} else if (zone == 3) {   // cella: lamiera mandorlata, brina negli angoli
			vec2 t = p * 1.0; vec2 d = fract(p * 9.0) - 0.5; float verso = mod(floor(p.x * 9.0) + floor(p.y * 9.0), 2.0) > 0.5 ? d.x + d.y : d.x - d.y; float bozza = smoothstep(0.16, 0.05, abs(verso)) * smoothstep(0.42, 0.30, length(d));
			c = vec3(0.150, 0.195, 0.230) * macchia * (0.90 + 0.34 * bozza) * smusso(t, 0.02); c *= 0.40 + 0.60 * fuga(t, 0.014); c = mix(c, vec3(0.44, 0.53, 0.58), 0.55 * smoothstep(0.75, 0.10, muro + 0.5 * (n - 0.5))); r = 0.34; m = 0.35; sporco = 0.0;
		} else {   // marciapiede: lastre chiare e cordolo giallo
			c = vec3(0.200, 0.202, 0.198) * macchia * (0.88 + 0.24 * g2) * (0.90 + 0.2 * h21(floor(p))) * smusso(p, 0.02); r = 0.8; c *= crepe(p, 0.40); c *= 0.50 + 0.50 * fuga(p, 0.014); float bordo = p.x < 12.0 ? 1.0 - fract(p.x) : fract(p.x);
			c = mix(c, vec3(0.45, 0.31, 0.03) * macchia, step(0.89, bordo) * step(0.28, n + 0.2 * g2)); }
		c = mix(c, vec3(0.060, 0.052, 0.042) * (0.7 + 0.6 * g2), 0.62 * sporco); r = mix(r, 0.95, sporco); c *= mix(0.55, 1.0, muro);
		finitura_minerale(c, r, NORMAL, wp, wn, mat3(VIEW_MATRIX), zone == 0 ? 1.0 : (zone == 1 ? 0.63 : 0.0), zone == 1 ? 2.0 : 0.0);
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
