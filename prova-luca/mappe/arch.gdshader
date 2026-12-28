shader_type spatial;
// Pavimento e muri. Il pavimento legge zona ed evidenziazioni da una mappa 24x18: una casella = un pixel.
uniform bool is_wall = false;
uniform sampler2D cells : filter_nearest, repeat_disable;
uniform sampler2D fog_map : filter_linear, repeat_disable, hint_default_white;
uniform vec2 map_size = vec2(24.0, 18.0);
uniform float fog_on = 1.0;
uniform float grid = 1.0;
#include "res://mappe/caselle.gdshaderinc"
varying vec3 wp; varying vec3 wn;
float h21(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float vn(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1,0)), f.x), mix(h21(i + vec2(0,1)), h21(i + vec2(1,1)), f.x), f.y); }
float fbm(vec2 p) { return vn(p) * 0.5 + vn(p * 2.1 + 7.0) * 0.28 + vn(p * 4.7 + 3.0) * 0.14 + vn(p * 11.0) * 0.08; }
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz); }
#include "res://mappe/magazzino.gdshaderinc"
#include "res://mappe/minerali.gdshaderinc"
void fragment() {
	vec3 pendio=vec3(0.0);
	vec3 c; float r = 0.85; float m = 0.0; vec3 em = vec3(0.0);
	float seen = mix(1.0, texture(fog_map, wp.xz / map_size).r, fog_on);
	if (is_wall) {
		vec2 p = abs(wn.x) > 0.5 ? wp.zy : wp.xy;
		if (wn.y > 0.5) { c = vec3(0.36, 0.38, 0.40) * (0.85 + 0.3 * vn(wp.xz * 9.0)); r = 0.6; }
		else {
			bool inside_off = wp.x > 17.02 && wp.x < 22.98 && wp.z > 3.02 && wp.z < 13.98;
			bool outside = wp.x < 6.98 || wp.x > 23.02 || wp.z < 2.98 || wp.z > 14.02;
			float n = fbm(p * 3.0);
			if (inside_off) { c = mix(vec3(0.42, 0.43, 0.40), vec3(0.16, 0.24, 0.25), step(p.y, 0.34)) * (0.8 + 0.35 * n); c = mix(c, vec3(0.05), step(p.y, 0.05)); }
			else {
				vec2 b = vec2(p.x * 3.2, p.y * 7.5); b.x += 0.5 * mod(floor(b.y), 2.0); vec2 f = fract(b);
				float mortar = step(0.05, f.x) * step(0.10, f.y); float id = h21(floor(b));
				vec3 brick = mix(vec3(0.24, 0.115, 0.08), vec3(0.34, 0.18, 0.12), id) * (0.65 + 0.7 * n);
				if (!outside) brick = mix(vec3(0.28, 0.28, 0.27), vec3(0.36, 0.35, 0.33), id) * (0.65 + 0.6 * n);
				c = mix(vec3(0.17, 0.16, 0.15), brick, mortar);
				bordo_laterizio(c, NORMAL, p, vec2(3.2,7.5), 1.0, wn, mat3(VIEW_MATRIX));
				if (!outside) { float s = step(0.10, p.y) * step(p.y, 0.20); c = mix(c, vec3(0.45, 0.32, 0.03) * (0.6 + 0.6 * n), s * step(0.35, n + 0.2)); }
			}
			c *= 0.55 + 0.45 * smoothstep(0.0, 0.35, p.y);
		}
		if (deposito) muratura_mag(c,r,pendio,wp,wn);
		finitura_minerale(c, r, NORMAL, wp, wn, mat3(VIEW_MATRIX), deposito ? 0.58 : 0.92, 0.0);
	} else {
		vec2 p = wp.xz; vec4 cd = texture(cells, p / map_size); int zone = int(cd.r * 255.0 + 0.5); int mark = int(cd.g * 255.0 * CASELLE_VISTE + 0.5);
		float n = fbm(p * 1.3); float g2 = vn(p * 38.0); vec2 f = fract(p); vec2 e = min(f, 1.0 - f); float ed = min(e.x, e.y);
		float px = fwidth(p.x) + fwidth(p.y);
		if (zone == 0) {
			c = vec3(0.075, 0.078, 0.082) * (0.6 + 0.8 * n) * (0.75 + 0.5 * g2);
			float ck = abs(fbm(p * 0.9 + 5.0) - 0.5); c *= 0.55 + 0.45 * smoothstep(0.0, 0.012, ck);
			float pud = smoothstep(0.60, 0.68, fbm(p * 0.55 + 21.0)); r = mix(0.9, 0.06, pud); c = mix(c, c * 0.45, pud);
			if (!deposito && p.x > 0.9 && p.x < 5.9 && p.y > 4.9 && p.y < 11.6) { float l = step(abs(fract((p.y - 5.0) / 3.2) * 3.2 - 0.05), 0.035); c = mix(c, vec3(0.42, 0.41, 0.36), l * step(0.42, n + 0.25 * g2)); }
		} else if (zone == 1 && deposito) { c=vec3(0.0);
		} else if (zone == 1) {
			c = vec3(0.25, 0.245, 0.235) * (0.55 + 0.8 * n) * (0.88 + 0.24 * g2); r = 0.45 + 0.4 * n;
			c *= 1.0 - 0.6 * smoothstep(0.60, 0.72, fbm(p * 0.8 + 50.0));
			vec2 sl = abs(fract(p / 4.0 - 0.75) - 0.5) * 4.0; c *= 0.6 + 0.4 * smoothstep(0.0, 0.03, 2.0 - max(sl.x, sl.y));
			float ln = max(step(abs(p.y - 7.06), 0.04), step(abs(p.y - 8.94), 0.04)) * step(p.x, 16.9);
			c = mix(c, vec3(0.62, 0.42, 0.03), ln * step(0.38, n + 0.3 * g2));
			if (p.x < 7.7 && p.y > 7.0 && p.y < 9.0) c = mix(c, mix(vec3(0.6, 0.41, 0.03), vec3(0.03), step(0.5, fract((p.x + p.y) * 2.2))), 0.8 * step(0.35, n + 0.25 * g2));
		} else if (zone == 2) { vec2 t = floor(p * 2.0); c = mix(vec3(0.20, 0.24, 0.23), vec3(0.32, 0.34, 0.31), mod(t.x + t.y, 2.0)) * (0.7 + 0.5 * n); r = 0.3 + 0.3 * n;
		} else if (zone == 3) { c = vec3(0.10, 0.13, 0.17) * (0.7 + 0.5 * n) * (0.8 + 0.4 * vn(p * 60.0)); vec2 t = floor(p * 2.0); c *= 0.9 + 0.2 * mod(t.x + t.y, 2.0); r = 0.97;
		} else if (zone == 5) { c = vec3(0.055, 0.115, 0.06) * (0.55 + 0.9 * n) * (0.8 + 0.45 * g2); r = 0.95;
			c *= 0.75 + 0.25 * smoothstep(0.4, 0.7, fbm(p * 2.3 + 9.0));
		} else if (zone == 6) { c = vec3(0.20, 0.205, 0.21) * (0.6 + 0.7 * n) * (0.88 + 0.24 * g2); r = 0.8;
			vec2 sl = abs(fract(p - 0.5) - 0.5); c *= 0.72 + 0.28 * smoothstep(0.0, 0.035, 0.5 - max(sl.x, sl.y));
		} else { vec2 t = abs(fract(p * 2.0) - 0.5); c = vec3(0.24, 0.26, 0.28) * (0.8 + 0.3 * n) * (0.4 + 0.6 * step(max(t.x, t.y), 0.475)); r = 0.35; m = 0.4; }
		if (deposito) cemento(c,r,m,pendio,p,zone,n,g2,px);
		finitura_minerale(c, r, NORMAL, wp, wn, mat3(VIEW_MATRIX), zone == 3 || zone == 5 ? 0.0 : (zone == 0 ? 1.0 : (deposito ? 0.52 : 0.78)), zone == 2 ? 2.0 : 0.0);
		float gl = 1.0 - smoothstep(0.012, 0.012 + px, ed);
		c = mix(c, c * 0.35 + vec3(0.03), gl * 0.65 * grid);
		if (mark == 1 && casella_stile >= 0) casella(c, em, p, px * 0.5, grid, map_size, cells);
		else if (mark > 0) {
			vec3 mc = mark == 1 ? vec3(0.05, 0.42, 1.0) : mark == 2 ? vec3(0.1, 1.0, 0.45) : mark == 3 ? vec3(1.0, 0.62, 0.05) : vec3(1.0, 0.12, 0.08);
			float b = smoothstep(0.045, 0.055, ed) * (1.0 - smoothstep(0.075, 0.085, ed));
			float hatch = mark >= 2 ? step(0.72, fract((p.x + p.y) * 3.0)) * 0.5 : 0.0;
			c = mix(c, c * mc * 0.9, 0.75 * grid); em = mc * (b * 0.95 + step(0.05, ed) * (0.10 + 0.16 * hatch)) * grid;
		}
	}
	if (deposito) NORMAL=normalize(NORMAL-mat3(VIEW_MATRIX)*pendio);
	// fuori dalla vista: scuro, spento e un po' freddo. In vista: piena luce.
	seen = smoothstep(0.15, 0.85, seen);
	vec3 ombra = mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))), c, 0.35) * vec3(0.125, 0.145, 0.185);
	ALBEDO = mix(ombra, min(c * 1.22, vec3(1.0)), seen); ROUGHNESS = r; METALLIC = m; SPECULAR = 0.4 * mix(0.15, 1.0, seen); EMISSION = em * mix(0.5, 1.0, seen);
}
