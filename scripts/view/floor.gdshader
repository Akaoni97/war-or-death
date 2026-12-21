shader_type spatial;
// Pezzo raccolto da claude/vista (Claude), integrato da Kael 21/12/2026.
// Pavimento unico: un pixel della texture per ogni cella, piu le linee della griglia.
uniform sampler2D cells : source_color, filter_nearest, repeat_disable;
uniform vec2 grid;

void fragment() {
	vec2 inside = fract(UV * grid);
	vec2 border = min(inside, 1.0 - inside);
	float line = smoothstep(0.015, 0.04, min(border.x, border.y));
	vec3 color = texture(cells, UV).rgb;
	ALBEDO = mix(color * 0.45, color, line);
	EMISSION = ALBEDO * 0.12;
	ROUGHNESS = 0.95;
	SPECULAR = 0.1;
}
