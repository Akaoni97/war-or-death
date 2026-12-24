shader_type canvas_item;
// Cambio di mappa: l'immagine perde il segnale e lo ritrova. Scuro, senza lampi. disturbo 0 = pulita.
uniform float disturbo = 0.0;
float h(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void fragment() {
	float d = disturbo; float banda = floor(UV.y * 46.0); float t = floor(TIME * 18.0); vec2 uv = UV + vec2((h(vec2(banda, t)) - 0.5) * 0.10 * d * d, 0.0);
	vec3 c = texture(TEXTURE, clamp(uv, 0.0, 1.0)).rgb; c *= 1.0 - 0.92 * smoothstep(0.35, 0.85, d);
	c += vec3(0.10, 0.075, 0.040) * h(floor(UV * vec2(420.0, 240.0)) + t) * smoothstep(0.0, 0.7, d); COLOR = vec4(c, 1.0);
}
