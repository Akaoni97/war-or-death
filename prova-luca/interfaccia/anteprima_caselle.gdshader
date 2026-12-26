shader_type canvas_item;
// Un pezzo di pavimento visto dall'alto, con le caselle disegnate dallo stesso codice delle mappe.
uniform sampler2D cells : filter_nearest, repeat_disable;
uniform vec2 map_size = vec2(8.0, 6.0);
uniform vec2 vista = vec2(7.0, 3.5);
#include "res://mappe/caselle.gdshaderinc"
float h(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float vn(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + 1.0), f.x), f.y); }
void fragment() {
	vec2 p = UV * vista + vec2(0.25, 0.75); vec2 f = fract(p); vec2 e = min(f, 1.0 - f); float ed = min(e.x, e.y); float px = fwidth(p.x);
	float n = vn(p * 1.7) * 0.6 + vn(p * 6.0) * 0.4; vec3 c = vec3(0.115, 0.122, 0.125) * (0.75 + 0.5 * n); vec3 em = vec3(0.0);
	c = mix(c, c * 0.35, (1.0 - smoothstep(0.012, 0.012 + px, ed)) * 0.65);
	int mark = int(texelFetch(cells, ivec2(p), 0).g * 255.0 + 0.5);
	if (mark == 1) {
		if (casella_stile >= 0) casella(c, em, p, px, 1.0, map_size, cells);
		else { float b = smoothstep(0.045, 0.055, ed) * (1.0 - smoothstep(0.075, 0.085, ed)); c = mix(c, (0.03 + dot(c, vec3(0.3, 0.59, 0.11))) * casella_tinta * 1.25, 0.82); em = casella_tinta * (b * 0.95 + step(0.05, ed) * 0.10); }
	}
	// chi si muove: l'anello bianco di quando e scelto
	float d = length(p - vec2(3.5, 2.5)); c = mix(c, vec3(0.03, 0.035, 0.04), 1.0 - smoothstep(0.20, 0.30, d)); em += vec3(0.75) * (1.0 - smoothstep(0.02, 0.02 + px * 1.5, abs(d - 0.36)));
	c += em; COLOR = vec4(pow(clamp(c * 1.25, 0.0, 1.0), vec3(1.0 / 2.2)), 1.0);
}
