shader_type spatial;
// Gli stipiti gialli delle porte dietro al menu: al buio si spengono come i muri (menu_vivo.gd).
uniform vec3 tinta : source_color = vec3(0.75, 0.48, 0.05);
uniform sampler2D fog_map : filter_linear, repeat_disable, hint_default_white;
uniform vec2 map_size = vec2(24.0, 18.0);
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	// il bordo sta tra due caselle: basta che se ne veda una
	float s = 0.0;
	for (int i = 0; i < 4; i++) {
		vec2 d = vec2(i < 2 ? -0.45 : 0.45, i % 2 == 0 ? -0.45 : 0.45);
		s = max(s, texture(fog_map, (wp.xz + d) / map_size).r);
	}
	ALBEDO = tinta * mix(0.06, 1.0, smoothstep(0.15, 0.85, s)); ROUGHNESS = 0.5; METALLIC = 0.3 * s;
}
