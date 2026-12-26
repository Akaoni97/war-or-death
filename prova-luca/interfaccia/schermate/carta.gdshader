shader_type canvas_item;
// Foglio del manuale: carta vecchia, macchie, pieghe e bordi consumati.
float h21(vec2 p) { p = fract(p * vec2(123.34, 345.45)); p += dot(p, p + 34.345); return fract(p.x * p.y); }
float vn(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y); }
void fragment() {
	vec2 q = UV * vec2(688.0, 620.0); float fibra = vn(q * vec2(0.5, 0.9)) * 0.5 + vn(q * 0.09) * 0.5; float macchia = smoothstep(0.45, 0.95, vn(q * 0.011 + 3.0) * 0.7 + vn(q * 0.034) * 0.3);
	vec3 c = vec3(0.835, 0.775, 0.615) * (0.93 + 0.10 * fibra) * mix(vec3(1.0), vec3(0.95, 0.90, 0.80), macchia);
	float tazza = abs(length((q - vec2(560.0, 500.0)) * vec2(1.0, 1.04)) - 62.0); c *= 1.0 - 0.13 * smoothstep(5.0, 1.0, tazza) * (0.5 + 0.5 * vn(q * 0.05));   // il fondo di una tazza
	c *= 1.0 - 0.07 * exp(-abs(q.y - 312.0) / 1.6) + 0.05 * exp(-abs(q.y - 315.0) / 2.0);   // piega
	vec2 b = min(q, vec2(688.0, 620.0) - q); float bordo = min(b.x, b.y) + 7.0 * vn(q * 0.06); c *= mix(0.62, 1.0, smoothstep(2.0, 34.0, bordo)); COLOR = vec4(c, 1.0);
}
