shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, unshaded, shadows_disabled;
// L'Ombra sparita, come la vede chi gioca con lei: resta il contorno, il corpo e un velo che trema. Al nemico non si disegna proprio.
uniform vec3 team : source_color = vec3(0.1, 0.35, 0.9);
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float bordo = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.2);
	float riga = 0.5 + 0.5 * sin(wp.y * 62.0 - TIME * 2.6);
	ALBEDO = mix(team * 0.55 + 0.05, team * 0.5 + 0.62, bordo);
	ALPHA = clamp(0.10 + 0.07 * riga + 0.72 * bordo, 0.0, 0.92);
}
