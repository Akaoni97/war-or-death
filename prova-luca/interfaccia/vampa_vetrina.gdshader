shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// La luce della vampa sopra un fondo trasparente: colore e copertura escono dalla stessa luce,
// cosi il cuore resta bianco e i bordi restano d'arancio come in partita.

uniform sampler2D forma : source_color, filter_linear_mipmap, repeat_disable;
uniform float forza = 1.0;


void vertex() {
	// quadretto rivolto alla camera, con la misura e l'angolo della particella
	mat4 m = mat4(normalize(INV_VIEW_MATRIX[0]), normalize(INV_VIEW_MATRIX[1]), normalize(INV_VIEW_MATRIX[2]), MODEL_MATRIX[3]);
	float s = sin(INSTANCE_CUSTOM.x), c = cos(INSTANCE_CUSTOM.x);
	m = m * mat4(vec4(c, -s, 0.0, 0.0), vec4(s, c, 0.0, 0.0), vec4(0.0, 0.0, 1.0, 0.0), vec4(0.0, 0.0, 0.0, 1.0));
	m = m * mat4(vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0), vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0), vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0), vec4(0.0, 0.0, 0.0, 1.0));
	MODELVIEW_MATRIX = VIEW_MATRIX * m;
}


void fragment() {
	vec4 t = texture(forma, UV);
	vec3 tinta = mix(pow(COLOR.rgb, vec3(2.4)), vec3(1.0, 0.86, 0.62), smoothstep(0.55, 1.0, t.a) * COLOR.a);   // bordi d'arancio, cuore quasi bianco
	vec3 luce = t.rgb * tinta * forza * t.a * COLOR.a;
	float quanta = clamp(max(luce.r, max(luce.g, luce.b)), 0.0, 1.0);
	ALBEDO = luce / max(quanta, 0.001);
	ALPHA = quanta;
}
