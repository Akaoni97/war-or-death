shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_always, cull_back, shadows_disabled, fog_disabled;
// L'operatore come sara: un'ombra di luce, piu chiara sui contorni.
uniform vec3 tinta : source_color;
uniform float ossa = 0.0;               // la chiede Pedina.setup; qui non serve
void fragment() {
	float orlo = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 1.6);
	float righe = 0.88 + 0.12 * sin(FRAGCOORD.y * 0.9 - TIME * 5.0);
	ALBEDO = mix(tinta * 0.55, mix(tinta, vec3(1.0), 0.35), orlo); ALPHA = (0.50 + 0.45 * orlo) * righe + 0.0 * ossa;
}
