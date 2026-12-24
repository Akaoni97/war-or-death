shader_type spatial;
// Uffici, pianta grigia: muri e pavimenti lisci, una tinta per stanza. La grafica vera arriva quando la pianta va bene.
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
		c = wn.y > 0.5 ? vec3(0.62) : vec3(0.36) * (0.7 + 0.3 * smoothstep(0.0, 0.5, wp.y)); r = 0.9;
	} else {
		vec2 p = wp.xz; vec4 cd = texture(cells, p / map_size); int zone = int(cd.r * 255.0 + 0.5); int mark = int(cd.g * 255.0 + 0.5);
		vec2 f = fract(p); vec2 e = min(f, 1.0 - f); float ed = min(e.x, e.y); float px = fwidth(p.x) + fwidth(p.y);
		vec3 tinta[6] = { vec3(0.17, 0.17, 0.18), vec3(0.24, 0.24, 0.23), vec3(0.27, 0.25, 0.20), vec3(0.18, 0.23, 0.27), vec3(0.20, 0.25, 0.20), vec3(0.25, 0.20, 0.22) };
		c = tinta[clamp(zone, 0, 5)]; float gl = 1.0 - smoothstep(0.012, 0.012 + px, ed); c = mix(c, c * 0.5, gl * 0.65 * grid);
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
