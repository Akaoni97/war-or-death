shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled, skip_vertex_transform;
// Pioggia: ogni goccia nasce in alto, cade storta col vento e ogni volta cambia posto dentro la sua casella. Con anelli = true e lo schizzo a terra. Tutto sulla scheda video.
// INSTANCE_CUSTOM: x fase, y lunghezza o raggio, z velocita, w seme. L'origine e il punto a terra.
uniform bool anelli = false;
uniform sampler2D fog_map : filter_linear, repeat_disable, hint_default_white;
uniform vec2 map_size = vec2(24.0, 16.0);
uniform vec4 tinta : source_color = vec4(0.62, 0.74, 0.90, 1.0);
uniform float forza = 0.2;
uniform float alto = 3.4;          // da quanto in alto cade
uniform float sparge = 1.0;        // quanto cambia posto a ogni giro
uniform vec2 vento = vec2(0.10, -0.05);
uniform vec3 lampada_a = vec3(-99.0);   // vicino alle lampade la pioggia si accende
uniform vec3 lampada_b = vec3(-99.0);
varying vec4 col; varying vec2 q;
float h(float n) { return fract(sin(n * 78.233 + 1.7) * 43758.5453); }
void vertex() {
	float g = TIME * INSTANCE_CUSTOM.z + INSTANCE_CUSTOM.x; float t = fract(g); float giro = mod(floor(g), 512.0) + INSTANCE_CUSTOM.w * 97.0; q = UV * 2.0 - 1.0;
	vec3 o = MODEL_MATRIX[3].xyz; float chiaro;
	if (anelli) {
		float s = clamp(t * 3.4, 0.0, 1.0); vec3 w = o + vec3(VERTEX.x, 0.0, VERTEX.y) * INSTANCE_CUSTOM.y * (0.25 + 0.75 * sqrt(s)); chiaro = (1.0 - s) * step(t, 0.294); VERTEX = (VIEW_MATRIX * vec4(w, 1.0)).xyz; o = w;
	} else {
		o.xz += (vec2(h(giro), h(giro + 31.0)) - 0.5) * sparge; vec3 giu = normalize(vec3(-vento.x, -1.0, -vento.y)); vec3 w = o - giu * alto * (1.0 - t); vec3 v = (VIEW_MATRIX * vec4(w, 1.0)).xyz; vec3 a = (VIEW_MATRIX * vec4(giu, 0.0)).xyz;
		VERTEX = v + a * VERTEX.y * INSTANCE_CUSTOM.y + normalize(cross(a, vec3(0.0, 0.0, 1.0))) * VERTEX.x * 0.011; chiaro = smoothstep(0.0, 0.25, t) * smoothstep(1.0, 0.97, t); o = w;
	}
	vec3 da = o - lampada_a; vec3 db = o - lampada_b; float caldo = clamp(exp(-dot(da, da) * 0.55) + exp(-dot(db, db) * 0.55), 0.0, 1.0);
	float visto = mix(0.30, 1.0, textureLod(fog_map, o.xz / map_size, 0.0).r); col = vec4(mix(tinta.rgb, vec3(1.0, 0.72, 0.42), caldo) * forza * (1.0 + 2.2 * caldo) * chiaro * visto, 1.0);
}
void fragment() {
	float f = anelli ? smoothstep(0.62, 0.82, length(q)) * (1.0 - smoothstep(0.86, 1.0, length(q))) : (1.0 - q.x * q.x) * (1.0 - abs(q.y));
	ALBEDO = col.rgb * f; ALPHA = 1.0;
}
