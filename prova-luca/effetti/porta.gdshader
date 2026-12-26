shader_type spatial;
// Le ante delle porte (PorteVista). COLOR.rgb tinta, COLOR.a cosa e: 0 legno, 0.5 lamiera verniciata, 1 acciaio. UV.x: 1 se la vena del legno corre di traverso. Nebbia uguale a uber.gdshader.
uniform sampler2D fog_map : filter_linear, repeat_disable, hint_default_white;
uniform vec2 map_size = vec2(24.0, 18.0);
uniform float seme = 0.0;
varying vec3 op; varying vec3 wp; varying float su;
float h(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float vn(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void vertex() { op = VERTEX; wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; su = normalize(MODEL_NORMAL_MATRIX * NORMAL).y; }
void fragment() {
	vec3 c = pow(COLOR.rgb, vec3(1.45)); float r; float m = 0.0; vec2 p = op.xy + seme * 7.0; float sporco = vn(p * 6.0) * 0.6 + vn(p * 21.0) * 0.4;
	float basso = smoothstep(0.22, 0.0, op.y);
	if (COLOR.a < 0.25) {   // legno: vene lunghe, qualche anello
		vec2 q = UV.x > 0.5 ? op.yx : op.xy; q += seme * 3.7; float onda = vn(vec2(q.x * 5.0, q.y * 1.3)) * 2.0;
		float vena = 0.5 + 0.5 * sin((q.x * 34.0 + onda * 5.0)); float fine = vn(vec2(q.x * 150.0, q.y * 5.0));
		c *= 0.70 + 0.34 * vena * (0.55 + 0.45 * fine) + 0.26 * fine; c *= 0.86 + 0.28 * sporco; c = mix(c, c * 0.45, basso * 0.6); r = 0.48 + 0.25 * fine;
	} else if (COLOR.a < 0.75) {   // vernice, scrostata in basso
		float via = smoothstep(0.80, 0.86, vn(p * 13.0) * 0.65 + vn(p * 41.0) * 0.35 + basso * 0.16); c *= 0.84 + 0.32 * sporco; c *= 1.0 - 0.35 * smoothstep(0.55, 0.0, op.y) * sporco; c = mix(c, vec3(0.09, 0.07, 0.06), via * 0.8); r = 0.42 + 0.3 * via; m = 0.15;
	} else { c *= 0.80 + 0.35 * vn(vec2(op.x * 6.0, op.y * 170.0)) + 0.1 * sporco; r = 0.30 + 0.25 * sporco; m = 0.75; }
	c *= mix(0.88, 1.35, smoothstep(0.2, 0.9, su));   // il taglio di sopra prende luce: dall'alto l'anta si legge
	float seen = smoothstep(0.15, 0.85, texture(fog_map, wp.xz / map_size).r);
	ALBEDO = c * mix(vec3(0.05, 0.06, 0.074), vec3(1.15), seen) + dot(c, vec3(0.3, 0.59, 0.11)) * vec3(0.094, 0.11, 0.136) * (1.0 - seen);
	ROUGHNESS = clamp(r, 0.05, 1.0); METALLIC = m; SPECULAR = 0.45 * mix(0.15, 1.0, seen);
	float bordo = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0); EMISSION = vec3(0.10, 0.12, 0.15) * bordo * seen;
}
