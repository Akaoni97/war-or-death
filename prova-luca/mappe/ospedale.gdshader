shader_type spatial;
// Ospedale: muri, pavimenti, macerie, cortile e taglio del diorama con un materiale solo.
// COLOR: r di che cosa e fatta la faccia x 8 (elenco in MuraturaOspedale), g piede del muro (mezzi piani x 10), b zona x 8 (31 = quella della casella davanti, da 16 in su sempre in vista), a luce negli angoli.
// cells: un pixel per casella, r zona (elenco in MappaOspedale), g evidenziata, a quota (mezzi piani x 40). rumore: r macchie, g grana, b crepe, a colature, tutti in parti uguali da 0 a 1.
uniform sampler2D cells : filter_nearest, repeat_disable;
uniform sampler2D fog_map : filter_linear, repeat_disable, hint_default_white;
uniform sampler2D rumore : filter_linear_mipmap, repeat_enable, hint_default_white;
uniform vec2 map_size = vec2(24.0, 16.0);
uniform float fog_on = 1.0;
uniform float grid = 1.0;
#include "res://mappe/caselle.gdshaderinc"
varying vec3 wp; varying vec3 wn; varying flat ivec3 che;
float h21(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
// fughe tra le mattonelle: 1 sulla mattonella, 0 nella fuga. Da lontano svaniscono invece di sfarfallare
float fuga(vec2 q, float largo) { vec2 j = abs(fract(q) - 0.5); vec2 w = fwidth(q); float s = max(w.x, w.y); return mix(1.0 - smoothstep(0.5 - largo - s, 0.5 - largo + s * 0.5, max(j.x, j.y)), 1.0, clamp(s * 2.2 - 0.35, 0.0, 1.0)); }
vec3 mattoni(vec2 p, float g) {
	vec2 b = vec2(p.x * 4.6, p.y * 13.04); b.x += 0.5 * mod(floor(b.y), 2.0); vec2 f = fract(b); float id = h21(floor(b));
	vec3 c = mix(vec3(0.22, 0.090, 0.057), vec3(0.36, 0.185, 0.115), id) * (0.62 + 0.7 * g); return mix(vec3(0.225, 0.215, 0.19) * (0.6 + 0.6 * g), c, step(0.06, f.x) * step(0.13, f.y));
}
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz); che = ivec3(COLOR.rgb * vec3(255.0 / 8.0, 25.5, 255.0 / 8.0) + 0.5); }
#include "res://mappe/minerali.gdshaderinc"
void fragment() {
	int parte = che.x; float piede = float(che.y) * 0.6; bool sopra = wn.y > 0.7; vec3 c; float r = 0.88; float m = 0.0; vec3 em = vec3(0.0); float ao = COLOR.a;
	vec2 p = wp.xz; vec2 v = abs(wn.x) > abs(wn.z) ? wp.zy : wp.xy; vec2 u = sopra ? p : v; float h = wp.y - piede;
	vec2 davanti = (sopra ? p : p + wn.xz * 0.35) / map_size; bool fuori = davanti.x < 0.0 || davanti.y < 0.0 || davanti.x > 1.0 || davanti.y > 1.0;
	vec4 cd = texture(cells, clamp(davanti, vec2(0.001), vec2(0.999))); int zona = che.z == 31 ? (fuori ? 0 : int(cd.r * 255.0 + 0.5)) : che.z % 16;
	float seen = mix(1.0, texture(fog_map, davanti).r, fog_on); if (che.z < 31 && che.z >= 16 || parte == 7) seen = max(seen, 0.72);   // il taglio del diorama non dice niente a nessuno: si vede sempre
	vec4 t = texture(rumore, u * 0.21 + vec2(piede * 0.7, 0.0) + (sopra ? vec2(0.0) : wn.xz * 0.37)); vec4 t2 = texture(rumore, u * 0.83 + 0.31); float g = t2.g; float n = t.r * 0.6 + t2.r * 0.4; bool piana = false;
	if (parte == 0) {   // --- pavimenti
		piana = true; float d = abs(p.x - 12.0);
		if (zona == 1) { vec2 q = p * 2.0; vec2 k = floor(q); c = mod(k.x + k.y, 2.0) > 0.5 ? vec3(0.105, 0.185, 0.135) : vec3(0.330, 0.325, 0.275); c *= (0.85 + 0.25 * h21(k)) * (0.80 + 0.26 * n) * (0.90 + 0.2 * g); c *= 0.45 + 0.55 * fuga(q, 0.018); r = 0.50 + 0.3 * n; }
		else if (zona == 2) { vec2 q = p; c = vec3(0.105, 0.185, 0.245) * (0.80 + 0.26 * n) * (0.88 + 0.24 * g); c = mix(c, vec3(0.30, 0.355, 0.365) * (0.7 + 0.4 * n), step(0.90, h21(floor(p * 2.0) + 3.0)) * 0.7); c *= 0.45 + 0.55 * fuga(q, 0.012); r = 0.45 + 0.3 * n; }
		else if (zona == 3) { vec2 q = p * 6.0; vec2 k = floor(q); c = mix(vec3(0.105, 0.215, 0.200), vec3(0.165, 0.290, 0.265), h21(k)) * (0.80 + 0.26 * n); c = mix(vec3(0.255, 0.265, 0.245) * (0.5 + 0.5 * n), c, fuga(q, 0.045)); r = 0.38 + 0.3 * n; }
		else if (zona == 4) {   // le strisce colorate che portano ai reparti
			vec2 q = p; c = vec3(0.315, 0.325, 0.30) * (0.80 + 0.26 * n) * (0.90 + 0.2 * g); c *= 0.45 + 0.55 * fuga(q, 0.012); float usura = smoothstep(0.86, 0.62, t2.r);
			vec3 st = vec3(step(abs(d - 6.66), 0.028), step(abs(d - 6.575), 0.028), step(abs(d - 6.49), 0.028)); c = mix(c, vec3(0.36, 0.060, 0.045), st.x * usura * 0.85); c = mix(c, vec3(0.42, 0.29, 0.045), st.y * usura * 0.85); c = mix(c, vec3(0.05, 0.17, 0.36), st.z * usura * 0.85); r = 0.45 + 0.3 * n; }
		else if (zona == 5) {   // graniglia, con i listelli di ottone
			float sg = texture(rumore, p * 1.35).g; vec3 sasso = mix(vec3(0.235, 0.190, 0.140), vec3(0.155, 0.105, 0.075), smoothstep(0.62, 0.80, sg)); sasso = mix(sasso, vec3(0.335, 0.315, 0.275), smoothstep(0.30, 0.12, sg)); c = sasso * (0.80 + 0.26 * n); c = mix(vec3(0.29, 0.20, 0.075), c, fuga(p, 0.012)); r = 0.42 + 0.35 * n; }
		else if (zona == 6) { vec2 q = p * 4.0; c = vec3(0.335, 0.335, 0.32) * (0.84 + 0.22 * h21(floor(q))) * (0.80 + 0.26 * n); if (abs(d - 7.55) < 0.12) c = vec3(0.32, 0.055, 0.040) * (0.7 + 0.5 * n); c *= 0.52 + 0.48 * fuga(q, 0.030); r = 0.42 + 0.3 * n; }
		else if (zona == 7) { vec2 q = p * 4.0; vec2 k = floor(q); c = mod(k.x, 4.0) + mod(k.y, 4.0) < 0.5 ? vec3(0.075, 0.215, 0.125) : vec3(0.36, 0.37, 0.335); c *= (0.86 + 0.2 * h21(k)) * (0.80 + 0.26 * n); c *= 0.52 + 0.48 * fuga(q, 0.030); r = 0.42 + 0.3 * n; }
		else if (zona == 8) { vec2 q = p * vec2(4.0, 4.0); q.x += 0.5 * mod(floor(q.y), 2.0); c = mix(vec3(0.225, 0.105, 0.068), vec3(0.32, 0.165, 0.105), h21(floor(q))) * (0.60 + 0.55 * n); c = mix(vec3(0.20, 0.19, 0.17) * (0.6 + 0.6 * n), c, fuga(q, 0.035)); r = 0.75; }
		else if (zona == 10) { c = vec3(0.165, 0.165, 0.155) * (0.52 + 0.70 * n) * (0.85 + 0.3 * g); float letto = abs(abs(p.y - 8.0) - 1.5); c *= 0.55 + 0.45 * smoothstep(0.05, 0.08, letto); r = 0.7; }
		else { vec3 sasso = mix(vec3(0.235, 0.240, 0.228), vec3(0.165, 0.170, 0.170), smoothstep(0.55, 0.80, texture(rumore, p * 1.35).g)); c = sasso * (0.80 + 0.26 * n); c *= 0.66 + 0.34 * fuga(p, 0.012); r = 0.5 + 0.3 * n; }
		float cr = texture(rumore, p * 0.33 + 0.13).b; c *= 1.0 - 0.55 * smoothstep(0.10, 0.0, cr) * smoothstep(0.58, 0.70, t.r);   // crepe, a zone
		float saltato = smoothstep(0.900, 0.915, t.r * 0.8 + 0.2 * t2.r); c = mix(c, vec3(0.17, 0.165, 0.15) * (0.6 + 0.7 * g), saltato); r = mix(r, 0.95, saltato);   // dove il rivestimento e venuto via
		float sporco = 0.45 * smoothstep(0.62, 0.95, texture(rumore, p * 0.13 + 0.57).r * 0.8 + 0.2 * t2.r); sporco = max(sporco, 0.9 * smoothstep(0.85, 0.45, ao)); c = mix(c, vec3(0.112, 0.102, 0.084) * (0.6 + 0.8 * g), sporco * 0.68); r = mix(r, 0.95, sporco * 0.8); c *= ao * 0.80;
	} else if (parte == 1 || parte == 6) {   // --- pareti: smalto lucido sotto, intonaco sopra. Ogni stanza ha i suoi colori
		if (zona == 11) zona = 9; bool facciata = parte == 6 || zona == 0 || zona == 8; float soglia = 0.915; float col = texture(rumore, vec2(v.x * 0.27 + wn.x * 0.3, v.y * 0.07 + 0.37)).a;
		if (facciata) { c = vec3(0.330, 0.305, 0.255) * (0.60 + 0.55 * n) * (0.88 + 0.24 * g); c = mix(c, vec3(0.155, 0.155, 0.150) * (0.6 + 0.6 * n), step(h, 0.20)); if (parte == 6) c = mix(c, vec3(0.37, 0.35, 0.31) * (0.6 + 0.5 * n), step(0.93, h) * 0.8); soglia = 0.80; }
		else if (zona == 3) { vec2 q = v * 7.0; vec2 k = floor(q); c = (h < 0.70 ? vec3(0.185, 0.355, 0.325) : vec3(0.40, 0.44, 0.41)) * (0.82 + 0.25 * h21(k)) * (0.66 + 0.45 * n); c *= 0.62 + 0.38 * fuga(q, 0.035); r = 0.38; soglia = 0.87; }
		else if (zona == 10) { c = vec3(0.21, 0.205, 0.195) * (0.55 + 0.6 * n); }
		else {
			vec3 su = zona == 1 ? vec3(0.420, 0.415, 0.345) : zona == 2 ? vec3(0.330, 0.400, 0.440) : zona == 4 ? vec3(0.405, 0.425, 0.395) : zona == 5 ? vec3(0.440, 0.395, 0.310) : zona == 6 ? vec3(0.430, 0.420, 0.395) : zona == 7 ? vec3(0.385, 0.430, 0.380) : vec3(0.385, 0.390, 0.365);
			vec3 giu = zona == 1 ? vec3(0.145, 0.235, 0.175) : zona == 2 ? vec3(0.075, 0.175, 0.240) : zona == 4 ? vec3(0.125, 0.260, 0.225) : zona == 5 ? vec3(0.250, 0.130, 0.065) : zona == 6 ? vec3(0.290, 0.070, 0.050) : zona == 7 ? vec3(0.055, 0.215, 0.120) : vec3(0.130, 0.165, 0.190);
			bool sotto = h < 0.40; c = (sotto ? giu : su) * (0.66 + 0.48 * n) * (0.92 + 0.16 * g); r = sotto ? 0.52 : 0.9; c = mix(c, vec3(0.44, 0.44, 0.40) * (0.7 + 0.4 * n), step(abs(h - 0.40), 0.012)); }
		c *= 1.0 - 0.50 * smoothstep(0.74, 1.0, col) * smoothstep(0.02, 0.60, h) * smoothstep(0.30, 0.65, t.r); c *= 0.88 + 0.16 * smoothstep(0.0, 0.7, texture(rumore, vec2(v.x * 0.12, 0.5)).r);   // colature, solo a tratti
		float salta = t.r + 0.07 * smoothstep(0.30, 0.0, h) + 0.06 * (t2.r - 0.5);   // intonaco saltato: sotto ci sono i mattoni
		if (salta > soglia) { c = mix(vec3(0.50, 0.48, 0.42) * (0.7 + 0.4 * g), mattoni(v, g) * (0.7 + 0.4 * t2.r), smoothstep(soglia + 0.004, soglia + 0.022, salta)); r = 0.95; }
		c = mix(c, vec3(0.05, 0.05, 0.048), step(h, 0.045) * float(!facciata)); c *= (0.52 + 0.48 * smoothstep(0.0, 0.32, h)) * ao;
	} else if (parte == 2) {   // --- il muro tagliato: intonaco ai bordi, laterizio in mezzo
		vec2 f = abs(fract(p + 0.5) - 0.5); float dd = min(f.x, f.y); c = mix(vec3(0.255, 0.215, 0.185), vec3(0.355, 0.345, 0.315), smoothstep(0.038, 0.043, dd)) * (0.62 + 0.45 * n) * (0.80 + 0.4 * g); r = 0.92;
	} else if (parte == 3) { c = sopra ? vec3(0.255, 0.165, 0.125) * (0.5 + 0.6 * n) * (0.7 + 0.6 * g) : mattoni(v, g) * (0.65 + 0.5 * n); r = 0.95;
	} else if (parte == 4) {   // --- cemento
		c = vec3(0.245, 0.240, 0.225) * (0.55 + 0.60 * n) * (0.85 + 0.3 * g); if (!sopra) c *= 1.0 - 0.35 * smoothstep(0.6, 0.95, texture(rumore, vec2(v.x * 0.6, v.y * 0.1)).a); c *= 1.0 - 0.5 * smoothstep(0.08, 0.0, texture(rumore, u * 0.41).b) * step(0.5, t.r); c *= ao; r = 0.92;
	} else if (parte == 5) {   // --- gradini di graniglia
		piana = sopra; c = mix(vec3(0.265, 0.262, 0.240), vec3(0.185, 0.185, 0.178), smoothstep(0.55, 0.80, texture(rumore, u * 1.35).g)) * (0.60 + 0.52 * n) * (sopra ? 1.0 : 0.55); r = 0.7;
	} else if (parte == 7) {   // --- il terreno tagliato: soletta, ghiaia, terra, roccia. Ogni tanto un plinto
		float y = wp.y + 0.05 * (texture(rumore, vec2(v.x * 0.11, 0.3)).r - 0.5); float ghi = texture(rumore, v * 1.9).b; c = mix(vec3(0.105, 0.078, 0.060), vec3(0.165, 0.128, 0.098), t2.r);
		if (y < 0.40) c = mix(vec3(0.105, 0.105, 0.112), vec3(0.185, 0.178, 0.170), h21(vec2(floor(y * 9.0 + 2.5 * t.r), 3.0))) * (0.75 + 0.4 * t2.r); else if (y > 0.92 && y < 1.09) c = mix(vec3(0.07, 0.066, 0.060), vec3(0.235, 0.225, 0.205), smoothstep(0.08, 0.35, ghi)); else if (y < 0.62) c = mix(c, vec3(0.20, 0.19, 0.175), smoothstep(0.62, 0.9, ghi) * 0.6);
		if (y >= 1.09) c = vec3(0.225, 0.22, 0.205) * (0.6 + 0.5 * n); vec2 pl = vec2(abs(fract(v.x / 4.0 + 0.5) - 0.5) * 4.0, wp.y); if (pl.x < 0.34 && pl.y > 0.46 && (pl.x < 0.17 || pl.y < 0.66)) c = vec3(0.205, 0.20, 0.19) * (0.6 + 0.6 * n); c *= 0.75 + 0.4 * g; r = 0.95;
	} else if (parte == 8) {   // --- ferro smaltato, scrostato
		c = vec3(0.40, 0.43, 0.41) * (0.62 + 0.42 * n); float rug = smoothstep(0.72, 0.80, t2.r); c = mix(c, vec3(0.185, 0.085, 0.045) * (0.6 + 0.7 * g), rug); r = mix(0.5, 0.95, rug); m = 0.2 * (1.0 - rug);
	} else if (parte == 9) { c = vec3(0.225, 0.150, 0.090) * (0.55 + 0.7 * texture(rumore, vec2(u.x * 0.4, u.y * 6.0)).r); r = 0.9;
	} else if (parte == 10) {   // --- cortile: asfalto spaccato e fango. Nel cratere gli strati della strada
		piana = wn.y > 0.62; float giu = 1.2 - wp.y; vec4 a = texture(rumore, p * 0.095 + 0.21); vec4 b = texture(rumore, p * 0.30);
		vec3 fango = mix(vec3(0.098, 0.074, 0.052), vec3(0.190, 0.150, 0.108), t2.r) * (0.72 + 0.5 * g); vec3 asf = mix(vec3(0.088, 0.093, 0.101), vec3(0.118, 0.122, 0.128), t2.r) * (0.70 + 0.55 * g); asf *= 1.0 - 0.60 * smoothstep(0.05, 0.0, b.b) * smoothstep(0.50, 0.64, b.r); asf *= h21(floor(p / vec2(3.0, 2.0)) + 5.0) > 0.7 ? 0.76 : 1.0;
		float strada = smoothstep(0.76, 0.71, a.r * 0.85 + 0.15 * t2.r); c = mix(fango, asf, strada); r = 0.86;
		float poz = smoothstep(0.86, 0.90, texture(rumore, p * 0.17 + 0.63).r) * step(0.98, wn.y); c = mix(c, c * 0.42 + vec3(0.004, 0.006, 0.009), poz); r = mix(r, 0.42, poz);
		if (giu > 0.015) { vec3 ghiaia = mix(vec3(0.075, 0.068, 0.058), vec3(0.24, 0.225, 0.20), smoothstep(0.05, 0.40, texture(rumore, u * 1.6).b)); vec3 argilla = mix(vec3(0.105, 0.066, 0.044), vec3(0.185, 0.118, 0.078), t2.r) * (0.7 + 0.5 * g); float y = giu + 0.07 * (t2.r - 0.5); c = mix(vec3(0.050, 0.051, 0.054), ghiaia, smoothstep(0.05, 0.065, y)); c = mix(c, argilla, smoothstep(0.17, 0.21, y)); c = mix(c, c * 0.62, smoothstep(0.40, 0.58, giu)); }
		else c = mix(c, vec3(0.045, 0.040, 0.036) * (0.7 + 0.6 * g), 0.75 * smoothstep(0.02, 0.16, wp.y - 1.2 + 0.05 * (t2.r - 0.5)));   // terra bruciata sul ciglio
		c *= ao;
	} else if (parte == 11) { float s = step(0.5, fract((abs(u.x) + abs(sopra ? 0.0 : u.y)) * 2.0 + (sopra ? p.y * 2.0 : 0.0))); c = mix(vec3(0.36, 0.25, 0.035), vec3(0.045, 0.045, 0.045), s) * (0.6 + 0.6 * n); c = mix(c, vec3(0.20, 0.195, 0.18) * (0.6 + 0.6 * g), smoothstep(0.62, 0.70, t2.r)); r = 0.8;
	} else if (parte == 12) { c = vec3(0.014, 0.018, 0.022) + 0.03 * smoothstep(0.7, 0.95, t2.r); r = 0.25;
	} else if (parte == 13) { float s = fract(v.y * 26.0); c = vec3(0.20, 0.13, 0.06); em = vec3(1.0, 0.64, 0.28) * (0.40 + 0.5 * step(0.35, s)) * (0.5 + 0.7 * t.r) * 0.8;   // veneziane con la luce dietro
	} else {   // --- macerie: cocci di cemento e di mattone
		piana = wn.y > 0.45; float cr = texture(rumore, u * 0.95).b; float cosa = texture(rumore, u * 0.55 + 0.7).r; c = mix(vec3(0.255, 0.248, 0.230), vec3(0.265, 0.125, 0.082), smoothstep(0.64, 0.68, cosa)) * (0.55 + 0.6 * t2.r) * (0.8 + 0.4 * g); c *= 0.35 + 0.65 * smoothstep(0.02, 0.22, cr); c *= ao; r = 0.95;
	}
	finitura_minerale(c, r, NORMAL, wp, wn, mat3(VIEW_MATRIX), parte == 0 ? (zona == 3 || zona == 8 ? 0.0 : 0.44) : (parte == 10 ? 1.0 : (parte <= 7 ? 0.78 : 0.0)), parte == 0 && zona == 1 ? 2.0 : 0.0);
	if (piana) {
		vec2 f = fract(p); vec2 e = min(f, 1.0 - f); float ed = min(e.x, e.y); float px = fwidth(p.x) + fwidth(p.y); int mark = int(cd.g * 255.0 * CASELLE_VISTE + 0.5);
		float gl = 1.0 - smoothstep(0.012, 0.012 + px, ed); c = mix(c, c * 0.38 + vec3(0.012), gl * 0.50 * grid);
		if (mark == 1 && casella_stile >= 0) casella(c, em, p, px * 0.5, grid, map_size, cells);
		else if (mark > 0) {
			vec3 mc = mark == 1 ? vec3(0.05, 0.42, 1.0) : mark == 2 ? vec3(0.1, 1.0, 0.45) : mark == 3 ? vec3(1.0, 0.62, 0.05) : vec3(1.0, 0.12, 0.08);
			float b = smoothstep(0.045, 0.055, ed) * (1.0 - smoothstep(0.075, 0.085, ed)); float hatch = mark >= 2 ? step(0.72, fract((p.x + p.y) * 3.0)) * 0.5 : 0.0;
			c = mix(c, (0.03 + dot(c, vec3(0.3, 0.59, 0.11))) * mc * 1.25, 0.82 * grid); em = mc * (b * 0.95 + step(0.05, ed) * (0.11 + 0.16 * hatch)) * grid;
		}
	}
	// fuori dalla vista: scuro, spento e un po' freddo. In vista: piena luce.
	seen = smoothstep(0.15, 0.85, seen); vec3 ombra = mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))), c, 0.35) * vec3(0.125, 0.145, 0.185);
	ALBEDO = mix(ombra, min(c * 1.18, vec3(1.0)), seen); ROUGHNESS = r; METALLIC = m; SPECULAR = 0.38 * mix(0.15, 1.0, seen); EMISSION = em * (parte == 13 ? mix(0.25, 1.0, seen) : mix(0.5, 1.0, seen));
}
