shader_type spatial;
// Pavimento e muri del Supermercato. Nebbia, griglia ed evidenziazioni uguali ad arch.gdshader: se cambiano la, cambiarle anche qui.
// Zone (MappaSupermercato._cell_image): 0 asfalto, 1 sala, 2 ufficio, 3 deposito freddo, 4 marciapiede.
uniform bool is_wall = false;
uniform sampler2D cells : filter_nearest, repeat_disable;
uniform sampler2D fog_map : filter_linear, repeat_disable, hint_default_white;
uniform vec2 map_size = vec2(24.0, 18.0);
uniform float fog_on = 1.0;
uniform float grid = 1.0;
varying vec3 wp; varying vec3 wn;
float h21(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float vn(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1,0)), f.x), mix(h21(i + vec2(0,1)), h21(i + vec2(1,1)), f.x), f.y); }
float fbm(vec2 p) { return vn(p) * 0.5 + vn(p * 2.1 + 7.0) * 0.28 + vn(p * 4.7 + 3.0) * 0.14 + vn(p * 11.0) * 0.08; }
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz); }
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
				c = mix(vec3(0.29, 0.31, 0.30), vec3(0.37, 0.38, 0.36), id) * (0.52 + 0.62 * n);
				float fascia = step(0.34, p.y) * step(p.y, 0.50); c = mix(c, vec3(0.06, 0.24, 0.12) * (0.7 + 0.5 * n), fascia);
				c = mix(c, vec3(0.13, 0.13, 0.12), step(0.455, max(f.x, f.y))); c = mix(c, vec3(0.16, 0.13, 0.10), step(0.94, id) * 0.8); r = 0.45 + 0.4 * n;
			}
			c *= 0.42 + 0.58 * smoothstep(0.0, 0.42, p.y); c *= 1.0 - 0.38 * smoothstep(0.55, 0.78, fbm(vec2(p.x * 7.0, p.y * 1.1) + 13.0)); c = mix(c, vec3(0.20, 0.16, 0.11), step(0.93, h21(floor(p * vec2(3.0, 5.0)))) * 0.45);
		}
	} else {
		vec2 p = wp.xz; vec4 cd = texture(cells, p / map_size); int zone = int(cd.r * 255.0 + 0.5); int mark = int(cd.g * 255.0 + 0.5);
		float n = fbm(p * 1.3); float g2 = vn(p * 38.0); vec2 f = fract(p); vec2 e = min(f, 1.0 - f); float ed = min(e.x, e.y);
		float px = fwidth(p.x) + fwidth(p.y);
		if (zone == 0) {
			c = vec3(0.085, 0.088, 0.090) * (0.55 + 0.9 * n) * (0.72 + 0.55 * g2); c = mix(c, vec3(0.055, 0.052, 0.048), smoothstep(0.58, 0.72, fbm(p * 0.45 + 8.0)) * 0.7);
			float ck = abs(fbm(p * 0.9 + 5.0) - 0.5); c *= 0.55 + 0.45 * smoothstep(0.0, 0.012, ck);
			float pud = smoothstep(0.60, 0.68, fbm(p * 0.55 + 21.0)); r = mix(0.9, 0.06, pud); c = mix(c, c * 0.45, pud);
		} else if (zone == 1) {   // sala: piastrelle chiare consumate dai carrelli, qualcuna cambiata, qualcuna rotta
			vec2 t = p * 2.0; vec2 q = floor(t); vec2 f2 = abs(fract(t) - 0.5); float id = h21(q);
			c = mix(vec3(0.225, 0.212, 0.190), vec3(0.265, 0.250, 0.220), id) * (0.48 + 0.85 * n) * (0.88 + 0.24 * g2);
			c = mix(c, vec3(0.175, 0.095, 0.075) * (0.55 + 0.65 * n), step(0.5, abs(p.x - 12.0) < 1.0 ? mod(q.x + q.y, 2.0) : 0.0) * 0.50);   // la navata centrale a scacchi
			c *= 1.0 - 0.62 * smoothstep(0.55, 0.72, fbm(p * 0.8 + 31.0)); c *= 1.0 - 0.34 * smoothstep(0.48, 0.75, fbm(vec2(p.x * 0.6, p.y * 3.0) + 4.0)); c *= 1.0 - 0.28 * smoothstep(0.62, 0.80, fbm(vec2(p.x * 3.2, p.y * 0.45) + 17.0)); float crepa = abs(fbm(p * 1.15 + 44.0) - 0.5); c *= 0.82 + 0.18 * smoothstep(0.0, 0.008, crepa);
			c = mix(c, vec3(0.085, 0.08, 0.075) * (0.7 + 0.6 * g2), step(0.965, id) * 0.85); c *= 0.82 + 0.18 * (1.0 - step(0.478, max(f2.x, f2.y))); r = 0.32 + 0.45 * n;
		} else if (zone == 2) { c = vec3(0.085, 0.105, 0.125) * (0.58 + 0.62 * n) * (0.78 + 0.44 * vn(p * 60.0)); vec2 t = floor(p * 2.0); c *= 0.86 + 0.24 * mod(t.x + t.y, 2.0); c *= 1.0 - 0.42 * smoothstep(0.58, 0.76, fbm(p * 0.9 + 51.0)); r = 0.97;   // ufficio
		} else if (zone == 3) { vec2 t = abs(fract(p * 2.0) - 0.5); c = vec3(0.20, 0.24, 0.27) * (0.52 + 0.66 * n) * (0.42 + 0.58 * step(max(t.x, t.y), 0.475)); c = mix(c, vec3(0.42, 0.50, 0.54), smoothstep(0.64, 0.82, fbm(p * 1.7 + 63.0)) * 0.45); c *= 1.0 - 0.36 * smoothstep(0.60, 0.78, fbm(vec2(p.x * 2.6, p.y * 0.5) + 29.0)); r = 0.28; m = 0.35;   // deposito freddo: brina e segni di carrelli
		} else { c = vec3(0.19, 0.19, 0.185) * (0.55 + 0.8 * n) * (0.88 + 0.24 * g2); r = 0.8; vec2 sl = abs(fract(p - 0.5) - 0.5); c *= 0.72 + 0.28 * smoothstep(0.0, 0.035, 0.5 - max(sl.x, sl.y));   // marciapiede
			c = mix(c, vec3(0.45, 0.32, 0.03) * (0.6 + 0.6 * n), step(p.x < 12.0 ? 1.0 - fract(p.x) : fract(p.x), 1.1) * step(0.90, p.x < 12.0 ? 1.0 - fract(p.x) : fract(p.x)) * step(0.35, n + 0.2 * g2)); }
		float gl = 1.0 - smoothstep(0.012, 0.012 + px, ed);
		c = mix(c, c * 0.35 + vec3(0.03), gl * 0.65 * grid);
		if (mark > 0) {
			vec3 mc = mark == 1 ? vec3(0.05, 0.42, 1.0) : mark == 2 ? vec3(0.1, 1.0, 0.45) : mark == 3 ? vec3(1.0, 0.62, 0.05) : vec3(1.0, 0.12, 0.08);
			float b = smoothstep(0.045, 0.055, ed) * (1.0 - smoothstep(0.075, 0.085, ed));
			float hatch = mark >= 2 ? step(0.72, fract((p.x + p.y) * 3.0)) * 0.5 : 0.0;
			c = mix(c, c * mc * 0.9, 0.75 * grid); em = mc * (b * 0.95 + step(0.05, ed) * (0.10 + 0.16 * hatch)) * grid;
		}
	}
	// fuori dalla vista: scuro, spento e un po' freddo. In vista: piena luce.
	seen = smoothstep(0.15, 0.85, seen);
	vec3 ombra = mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))), c, 0.35) * vec3(0.125, 0.145, 0.185);
	ALBEDO = mix(ombra, min(c * 1.22, vec3(1.0)), seen); ROUGHNESS = r; METALLIC = m; SPECULAR = 0.4 * mix(0.15, 1.0, seen); EMISSION = em * mix(0.5, 1.0, seen);
}
