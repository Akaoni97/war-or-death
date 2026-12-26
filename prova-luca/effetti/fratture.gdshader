shader_type spatial;
render_mode cull_disabled, shadows_disabled;
uniform sampler2D fog_map : filter_linear, repeat_disable, hint_default_white;
uniform vec2 map_size = vec2(24.0, 18.0);
varying vec3 mondo;
varying vec2 muratura;
void vertex() {
	muratura = VERTEX.xy;
	mondo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	float luce = smoothstep(0.15, 0.85, texture(fog_map, mondo.xz / map_size).r);
	ALBEDO = COLOR.rgb;
	// Solo i triangoli interni marcati dal generatore della parete.
	if (UV.x > 1.5) {
		vec2 p = (muratura + vec2(0.56,0.46)) / vec2(0.195,0.078);
		p.x += mod(floor(p.y),2.0) * 0.5;
		vec2 cella = floor(p);
		float variazione = fract(dot(cella,vec2(0.391,0.713)));
		vec2 bordo = min(fract(p),1.0-fract(p))*vec2(0.195,0.078);
		float dist = min(bordo.x,bordo.y);
		float mattone = smoothstep(0.002,0.005,dist);
		vec3 cotto = mix(vec3(0.245,0.126,0.084),vec3(0.46,0.245,0.146),variazione);
		float labbro = 0.74+0.26*smoothstep(0.004,0.009,dist);
		ALBEDO *= mix(vec3(0.32,0.30,0.264),cotto*labbro,mattone);
	}
	// Fuori dalla vista scuro e freddo come i muri interi (arch.gdshader).
	vec3 ombra = mix(vec3(dot(ALBEDO, vec3(0.3, 0.59, 0.11))), ALBEDO, 0.35) * vec3(0.125, 0.145, 0.185);
	ALBEDO = mix(ombra, ALBEDO, luce);
	METALLIC = COLOR.a;
	SPECULAR = 0.4 * mix(0.15, 1.0, luce);
	ROUGHNESS = mix(0.94, 0.34, COLOR.a);
}
