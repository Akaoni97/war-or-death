shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled, skip_vertex_transform;
// Polvere, fumo, braci: quadretti che nascono, si spostano e svaniscono da soli. Tutto sulla scheda video, il processore non fa niente.
// INSTANCE_CUSTOM: x fase, y misura, z velocita, w seme.
uniform sampler2D disegno : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 tinta : source_color = vec4(1.0);
uniform float forza = 1.0;
uniform float luce = 1.0;          // 1 si somma (polvere, braci), 0 copre (fumo)
uniform float vita = 8.0;
uniform vec3 deriva = vec3(0.0, 0.2, 0.0);   // metri percorsi in una vita
uniform float ondeggia = 0.15;
uniform vec2 crescita = vec2(1.0, 1.0);
varying float opaco;
void vertex() {
	float s = INSTANCE_CUSTOM.w * 6.283;
	float t = fract(TIME / vita * INSTANCE_CUSTOM.z + INSTANCE_CUSTOM.x);
	vec3 o = MODEL_MATRIX[3].xyz + deriva * t + vec3(sin(t * 7.0 + s), sin(t * 5.0 + s * 2.0) * 0.4, cos(t * 6.0 + s * 3.0)) * ondeggia;
	float a = s + t * 1.2; vec2 v = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * VERTEX.xy * INSTANCE_CUSTOM.y * mix(crescita.x, crescita.y, t);
	VERTEX = (VIEW_MATRIX * vec4(o, 1.0)).xyz + vec3(v, 0.0);
	opaco = smoothstep(0.0, 0.2, t) * (1.0 - smoothstep(0.45, 1.0, t));
}
void fragment() {
	vec4 d = texture(disegno, UV); float a = d.a * tinta.a * opaco;
	ALBEDO = d.rgb * tinta.rgb * forza * a; ALPHA = a * (1.0 - luce);
}
