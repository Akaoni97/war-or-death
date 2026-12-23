shader_type spatial;
render_mode depth_draw_never, shadows_disabled, cull_disabled;
// Fori e rotture: tanti quadretti in un solo disegno. INSTANCE_CUSTOM: x colonna, y riga, z bruciato.
uniform sampler2D disegno : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D fog_map : filter_linear, repeat_disable, hint_default_white;
uniform vec2 map_size = vec2(24.0, 18.0);
varying vec3 wp; varying float nero;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; UV = (UV + INSTANCE_CUSTOM.xy) / vec2(4.0, 2.0); nero = INSTANCE_CUSTOM.z; }
void fragment() {
	vec4 d = texture(disegno, UV);
	ALBEDO = d.rgb * mix(1.0, 0.5, nero) * mix(0.28, 1.0, texture(fog_map, wp.xz / map_size).r); ALPHA = d.a; ROUGHNESS = 0.85; SPECULAR = 0.3;
}
