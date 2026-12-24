shader_type spatial;
render_mode depth_draw_never, shadows_disabled, cull_back;
// Vernice, carte e macchie appoggiate su pavimento e muri. Prende le luci e si scurisce dove la squadra non vede, come la mappa.
uniform sampler2D disegno : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D fog_map : filter_linear, repeat_disable, hint_default_white;
uniform vec2 map_size = vec2(24.0, 18.0);
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec4 d = texture(disegno, UV); float visto = max(texture(fog_map, wp.xz / map_size).r, step(UV2.y, -0.5) * 0.72);   // UV2.y: sopra zero fa luce, -1 si vede sempre
	ALBEDO = d.rgb * COLOR.rgb * mix(0.28, 1.0, visto); ALPHA = d.a * COLOR.a; ROUGHNESS = UV2.x; SPECULAR = 0.4; EMISSION = d.rgb * max(UV2.y, 0.0) * visto;
}
