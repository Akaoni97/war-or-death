shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled;
// Il fumo di una casella: poche nuvole girate verso la camera, mosse qui. Nessun calcolo per la CPU.
// INSTANCE_CUSTOM: x = caso, y = misura, z = altezza relativa
uniform sampler2D nuvola : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 chiaro : source_color = vec3(0.66, 0.69, 0.74);
uniform vec3 scuro : source_color = vec3(0.25, 0.28, 0.35);
uniform float densita = 0.85;
instance uniform float quanto = 1.0;
varying float caso;
varying float alto;
void vertex() {
	caso = INSTANCE_CUSTOM.x; alto = INSTANCE_CUSTOM.z;
	float t = TIME * 0.35 + caso * 40.0; float s = INSTANCE_CUSTOM.y * mix(0.35, 1.0, quanto) * (1.0 + 0.07 * sin(t * 1.3));
	vec3 p = MODEL_MATRIX[3].xyz + vec3(sin(t), 0.35 * sin(t * 0.8 + 2.0), cos(t * 0.9)) * 0.10;
	p.y *= mix(0.4, 1.0, quanto);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * s, INV_VIEW_MATRIX[1] * s, INV_VIEW_MATRIX[2], vec4(p, 1.0));
}
void fragment() {
	float g = caso * 6.28 + TIME * (caso - 0.5) * 0.16; vec2 q = UV - 0.5; q = mat2(vec2(cos(g), sin(g)), vec2(-sin(g), cos(g))) * q + 0.5;
	vec4 n = texture(nuvola, q);
	ALBEDO = mix(scuro, chiaro, clamp(n.r * 0.75 + alto * 0.4 - UV.y * 0.35, 0.0, 1.0));
	ALPHA = n.a * densita * quanto;
}
