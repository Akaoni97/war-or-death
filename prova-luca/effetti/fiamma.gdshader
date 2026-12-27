shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled, skip_vertex_transform;
// Una fiamma: un quadretto dritto verso la camera, con la forma che sale e si strappa.
varying float seme;
float h(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float n(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz; seme = o.x * 7.0 + o.z * 3.0;
	vec3 lato = normalize(vec3(INV_VIEW_MATRIX[0].x, 0.0, INV_VIEW_MATRIX[0].z)); vec3 su = normalize(vec3(0.0, 1.0, 0.0) + INV_VIEW_MATRIX[1].xyz);
	VERTEX = (VIEW_MATRIX * vec4(o + (lato * VERTEX.x + su * (VERTEX.y + 0.5)) * length(MODEL_MATRIX[0].xyz), 1.0)).xyz;
}
void fragment() {
	vec2 p = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y); float t = TIME * 1.86 + seme;
	float r = n(vec2(p.x * 2.4 + seme, p.y * 2.6 - t)) * 0.65 + n(vec2(p.x * 5.0, p.y * 5.5 - t * 1.8)) * 0.35;
	p.x += (r - 0.5) * 0.75 * p.y;
	float largo = 0.57 * (1.0 - p.y) * smoothstep(-0.15, 0.22, p.y);
	float f = smoothstep(0.0, 0.34, largo - abs(p.x) + (r - 0.52) * 0.55) * (1.0 - smoothstep(0.6, 1.0, p.y)) * smoothstep(0.0, 0.08, p.y);
	float anima=n(vec2(p.x*6.4+r,p.y*7.7-t*2.3));
	f*=.74+.26*anima;
	ALBEDO = mix(vec3(1.0, 0.16, 0.02), vec3(1.22, 0.78, 0.25), smoothstep(0.45, 1.0, f)) * f * 1.5; ALPHA = 1.0;
}
