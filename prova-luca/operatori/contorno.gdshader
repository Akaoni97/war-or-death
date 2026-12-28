shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled, ambient_light_disabled, fog_disabled;
// Il filo scuro intorno agli operatori: largo poco piu di un punto sullo schermo a qualunque distanza, mai piu di due centimetri. Seconda passata di operatori/soldato.gdshader.
uniform float fog_on = 0.0;
uniform sampler2D fog_map : filter_linear, repeat_disable, hint_default_white;
uniform vec2 map_size = vec2(24.0, 18.0);
varying vec3 wp;
void vertex() {
	vec4 v = MODELVIEW_MATRIX * vec4(VERTEX, 1.0); wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float punto = 2.0 * max(-v.z, 0.1) / (PROJECTION_MATRIX[1][1] * VIEWPORT_SIZE.y) * VIEWPORT_SIZE.y / 900.0;
	v.xyz += normalize(MODELVIEW_NORMAL_MATRIX * NORMAL) * min(punto * 1.25, 0.02) + vec3(0.0, 0.0, -0.055 * smoothstep(0.4, 3.2, -v.z));   // da vicinissimo (vista POV) lo stacco farebbe una macchia
	POSITION = PROJECTION_MATRIX * v;
}
void fragment() {
	if (texture(fog_map, wp.xz / map_size).r * fog_on + 1.0 - fog_on < 0.3) discard;
	ALBEDO = vec3(0.006, 0.008, 0.012);
}
