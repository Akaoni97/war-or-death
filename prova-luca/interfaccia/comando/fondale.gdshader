shader_type spatial;
render_mode unshaded, shadows_disabled;
// Il buio dietro il diorama: appena piu chiaro al centro.
float h(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void fragment() {
	float d = length((UV - vec2(0.5, 0.47)) * vec2(2.6, 2.9));
	ALBEDO = mix(vec3(0.050, 0.056, 0.062), vec3(0.007, 0.009, 0.013), smoothstep(0.0, 0.62, d)) + (h(FRAGCOORD.xy) - 0.5) * 0.003;
}
