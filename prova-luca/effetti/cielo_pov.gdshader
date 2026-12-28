shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled, ambient_light_disabled, fog_disabled, depth_draw_never;
// Il fondale della vista POV: notte con foschia all'orizzonte. Dall'alto non si vede mai, per questo le mappe hanno dietro il nero.
uniform vec3 alto : source_color = vec3(0.055, 0.075, 0.130);
uniform vec3 orizzonte : source_color = vec3(0.250, 0.300, 0.385);
uniform vec3 terra : source_color = vec3(0.085, 0.100, 0.125);
varying vec3 d;
float h(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float vn(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void vertex() { d = VERTEX; }
void fragment() {
	vec3 v = normalize(d); vec3 c = mix(orizzonte, alto, pow(clamp(v.y * 1.5, 0.0, 1.0), 0.55));
	vec2 q = v.xz / (abs(v.y) + 0.22); float nube = smoothstep(0.42, 0.85, vn(q * 1.6) * 0.65 + vn(q * 4.1) * 0.35);
	c = mix(c, orizzonte * 0.72, nube * 0.55 * smoothstep(0.02, 0.25, v.y));
	vec2 s = v.xz / (v.y + 0.35) * 70.0; vec2 k = floor(s); float st = step(0.990, h(k)) * smoothstep(0.16, 0.05, length(fract(s) - 0.5)) * (0.35 + 0.65 * h(k + 7.0));
	c += vec3(0.40, 0.46, 0.56) * st * (1.0 - nube) * smoothstep(0.12, 0.45, v.y);
	ALBEDO = mix(c, terra, smoothstep(0.0, -0.10, v.y));
}
