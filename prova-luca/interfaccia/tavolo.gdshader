shader_type spatial;
render_mode unshaded, shadows_disabled;
// Il tavolo tattico sotto la mappa nella scelta: griglia tenue che si perde nel buio.
uniform vec2 misura = vec2(24.0, 18.0);
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float riga(vec2 p, float passo, float largo) { vec2 q = abs(fract(p / passo + 0.5) - 0.5) * passo; vec2 w = fwidth(p) * 1.2 + largo; vec2 a = 1.0 - smoothstep(vec2(0.0), w, q); return max(a.x, a.y) * clamp(largo * 6.0 / (fwidth(p.x) + fwidth(p.y) + 0.001), 0.25, 1.0); }
void fragment() {
	vec2 c = misura * 0.5; float lato = max(misura.x, misura.y); vec2 p = wp.xz - c; float k = lato / 24.0; float via = 1.0 - smoothstep(0.35, 1.25, length(p) / lato);
	float g = riga(p, 2.0 * k, 0.012 * k) * 0.35 + riga(p, 8.0 * k, 0.03 * k);
	vec2 b = abs(p) - misura * 0.5; float bordo = length(max(b, 0.0)); vec3 col = vec3(0.020, 0.024, 0.028) + vec3(0.10, 0.075, 0.04) * g * 0.55 + vec3(0.10, 0.055, 0.02) * exp(-bordo * 1.1 / k) * 0.55;
	ALBEDO = mix(vec3(0.0035, 0.0042, 0.0055), col, via);
}
