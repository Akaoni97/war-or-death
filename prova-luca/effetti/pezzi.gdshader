shader_type spatial;
render_mode cull_disabled;
// Pezzi rotti rimasti a terra. COLOR: colore del pezzo. tipo: 0 legno, 1 sasso, 2 metallo, 3 cartone, 4 vetro.
uniform sampler2D fog_map : filter_linear, repeat_disable, hint_default_white;
uniform vec2 map_size = vec2(24.0, 18.0);
uniform int tipo = 0;
varying vec3 wp;
varying vec3 lp;
varying flat float caso;
float h(vec2 p) { p = fract(p * vec2(0.1031, 0.1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
float vn(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; lp = VERTEX; caso = float(INSTANCE_ID) * 7.31; }
void fragment() {
	vec3 n = normalize(cross(dFdx(VERTEX), dFdy(VERTEX))); NORMAL = dot(n, VIEW) < 0.0 ? -n : n;   // facce piatte, giuste anche se il pezzo e schiacciato
	vec3 c = COLOR.rgb; ROUGHNESS = 0.9;
	if (tipo == 0) { float v = vn(vec2(lp.x * 3.0 + caso, (lp.z + lp.y * 0.2) * 9.0 + caso)); c *= 0.62 + 0.75 * v; c = mix(c, vec3(0.50, 0.33, 0.17), smoothstep(0.34, 0.5, abs(lp.x)) * 0.55); }   // teste spezzate: legno vivo
	else if (tipo == 1) c *= 0.8 + 0.4 * vn(lp.xz * 6.0 + caso);
	else if (tipo == 3) { c *= 0.86 + 0.28 * vn(lp.xz * 5.0 + caso); if (abs(lp.x) < 0.08) c = mix(c, vec3(0.42, 0.33, 0.20), 0.6); }   // cartone con il nastro
	else if (tipo == 4) { c *= 0.75 + 0.4 * vn(lp.xz * 3.0 + caso); ROUGHNESS = 0.45; }   // vetro: chiaro ma senza luccichio
	else { float b = vn(lp.xz * 4.0 + caso); c *= mix(0.16, 1.0, smoothstep(0.32, 0.72, b)); ROUGHNESS = mix(0.8, 0.42, b); METALLIC = 0.35; }   // annerito a chiazze
	ALBEDO = c * mix(0.28, 1.0, texture(fog_map, wp.xz / map_size).r);
}
