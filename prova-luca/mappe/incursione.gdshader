shader_type spatial;
// Le due stanze dell'Incursione: cemento gettato per terra, blocchi grezzi ai muri. Attorno alla porta la vernice gialla consumata segna le tre caselle dove arriva la botta.
// Evidenziazioni e nebbia come in arch.gdshader.
uniform bool is_wall = false;
uniform sampler2D cells : filter_nearest, repeat_disable;
uniform sampler2D fog_map : filter_linear, repeat_disable, hint_default_white;
uniform vec2 map_size = vec2(18.0, 9.0);
uniform float fog_on = 1.0;
uniform float grid = 1.0;
#include "res://mappe/caselle.gdshaderinc"
uniform float fuori = 0.0;   // 1 per i locali attorno: niente griglia ne evidenziazioni, un po' piu bui
const float META = 9.0;      // il muro in mezzo
varying vec3 wp; varying vec3 wn;
#include "res://mappe/superfici.gdshaderinc"
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz); }
#include "res://mappe/minerali.gdshaderinc"
void fragment() {
	vec3 c; float r = 0.88; vec3 em = vec3(0.0);
	float seen = mix(1.0, texture(fog_map, wp.xz / map_size).r, fog_on);
	vec3 tinta = mix(vec3(0.90, 0.98, 1.06), vec3(1.10, 0.99, 0.86), step(META, wp.x));   // fredda a sinistra, calda a destra
	if (is_wall) {
		vec2 p = abs(wn.x) > 0.5 ? wp.zy : wp.xy;
		if (wn.y > 0.5) { c = vec3(0.40, 0.40, 0.39) * (0.80 + 0.35 * vn(wp.xz * 9.0)); r = 0.7; }
		else {
			float n = fbm(p * 2.6); vec2 b = vec2(p.x * 2.0, p.y * 4.35); b.x += 0.5 * mod(floor(b.y), 2.0); vec2 f = fract(b);
			float malta = smoothstep(0.02, 0.045, f.x) * smoothstep(0.03, 0.09, f.y); float id = h21(floor(b));
			c = mix(vec3(0.17, 0.168, 0.16), mix(vec3(0.27, 0.268, 0.26), vec3(0.36, 0.355, 0.34), id) * (0.62 + 0.75 * n) * (0.85 + 0.3 * vn(p * 46.0)), malta) * tinta;
			c *= 1.0 - 0.45 * smoothstep(0.55, 0.75, fbm(vec2(p.x * 1.9, p.y * 0.35) + 13.0));      // colature
			c *= 0.5 + 0.5 * smoothstep(0.0, 0.30, p.y);
		}
		finitura_minerale(c, r, NORMAL, wp, wn, mat3(VIEW_MATRIX), 0.91, 0.0);
	} else {
		vec2 p = wp.xz; int mark = int(texture(cells, p / map_size).g * 255.0 * CASELLE_VISTE * (1.0 - fuori) + 0.5);
		float muro = fuori > 0.5 ? 1.0 : texture(piede, p / map_size).r; float n = fbm(p * 0.9); float g2 = vn(p * 40.0); vec2 f = fract(p); vec2 e = min(f, 1.0 - f); float ed = min(e.x, e.y); float px = fwidth(p.x) + fwidth(p.y);
		vec2 lastra = p / 3.0 - 0.5; c = vec3(0.205, 0.202, 0.194) * (0.84 + 0.32 * n) * (0.80 + 0.36 * h21(floor(lastra) + 2.0)) * (0.84 + 0.32 * g2) * tinta * smusso(lastra, 0.007); r = 0.58 + 0.3 * n;
		c *= crepe(p, 0.62); c *= 0.45 + 0.55 * fuga(lastra, 0.006);                                    // lastre di getto, giunti netti
		float sporco = 1.0 - smoothstep(0.0, 0.55 + 0.5 * vn(p * 3.1), muro); c = mix(c, vec3(0.062, 0.056, 0.048) * (0.7 + 0.6 * g2), 0.60 * sporco); c *= mix(0.55, 1.0, muro);
		if (fuori > 0.5 && p.y < -0.06 && p.x > 0.0 && p.x < 4.5) {          // dormitorio: assi di legno
			vec2 b = vec2(p.y * 6.2, p.x * 0.55); b.y += h21(vec2(floor(b.x), 3.0)) * 5.0; vec2 q = fract(b); float giunto = smoothstep(0.02, 0.07, q.x) * smoothstep(0.0, 0.012, q.y);
			c = mix(vec3(0.05), vec3(0.25, 0.165, 0.095) * (0.65 + 0.5 * h21(floor(b))) * (0.7 + 0.6 * vn(vec2(p.x * 5.0, p.y * 60.0))), giunto) * (0.7 + 0.6 * n);
		} else if (fuori > 0.5 && p.y < -0.06 && p.x > 9.0 && p.x < 13.6) {   // cucina: piastrelle a scacchi, qualcuna manca
			vec2 b = p * 3.0; vec2 i = floor(b); vec2 q = abs(fract(b) - 0.5); float manca = step(0.9, h21(i + 4.0));
			c = mix(mix(vec3(0.27, 0.26, 0.23), vec3(0.085, 0.075, 0.07), mod(i.x + i.y, 2.0)) * (0.6 + 0.8 * n), c, manca) * (1.0 - 0.55 * smoothstep(0.455, 0.49, max(q.x, q.y)));
		}
		// la zona della porta: cornice a strisce, larga una casella e lunga tre, da tutte e due le parti
		vec2 q = vec2(abs(p.x - META), abs(p.y - map_size.y * 0.5));
		float dentro = step(q.x, 1.0) * step(q.y, 1.5); float bordo = dentro * (1.0 - step(q.x, 0.90) * step(q.y, 1.40));
		c = mix(c, mix(vec3(0.62, 0.42, 0.04), vec3(0.035), step(0.5, fract((p.x + p.y) * 2.4))) * (0.6 + 0.6 * n), bordo * step(0.34, n + 0.28 * g2) * 0.85);
		finitura_minerale(c, r, NORMAL, wp, wn, mat3(VIEW_MATRIX), 0.82*(1.0-fuori), 0.0);
		c = mix(c, c * 0.35 + vec3(0.03), (1.0 - smoothstep(0.012, 0.012 + px, ed)) * 0.65 * grid * (1.0 - fuori));
		if (mark == 1 && casella_stile >= 0) casella(c, em, p, px * 0.5, grid, map_size, cells);
		else if (mark > 0) {
			vec3 mc = mark == 1 ? vec3(0.05, 0.42, 1.0) : mark == 2 ? vec3(0.1, 1.0, 0.45) : mark == 3 ? vec3(1.0, 0.62, 0.05) : vec3(1.0, 0.12, 0.08);
			float b = smoothstep(0.045, 0.055, ed) * (1.0 - smoothstep(0.075, 0.085, ed));
			float hatch = mark >= 2 ? step(0.72, fract((p.x + p.y) * 3.0)) * 0.5 : 0.0;
			c = mix(c, (0.03 + dot(c, vec3(0.3, 0.59, 0.11))) * mc * 1.25, 0.82 * grid); em = mc * (b * 0.95 + step(0.05, ed) * (0.10 + 0.16 * hatch)) * grid;
		}
	}
	seen = smoothstep(0.15, 0.85, seen);
	vec3 ombra = mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))), c, 0.35) * vec3(0.125, 0.145, 0.185);
	ALBEDO = mix(ombra, min(c * 1.22, vec3(1.0)), seen) * (1.0 - 0.22 * fuori); ROUGHNESS = r; SPECULAR = 0.35 * mix(0.15, 1.0, seen); EMISSION = em * mix(0.5, 1.0, seen);
}
