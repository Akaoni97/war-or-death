shader_type spatial;
render_mode unshaded, shadows_disabled;
// La carta topografica sotto la mappa: accennata vicino al bordo, poi sfuma nel buio. Una lettura di texture sola.
uniform sampler2D carta : filter_linear_mipmap_anisotropic, repeat_enable, hint_default_black;
uniform vec2 misura = vec2(24.0, 18.0);
varying vec3 mondo;

void vertex() { mondo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

void fragment() {
	vec2 p = mondo.xz;
	float lontano = length(max(max(-p, p - misura), vec2(0.0)));
	float forza = exp(-lontano / 13.0) * smoothstep(0.7, 2.6, lontano);
	vec3 t = texture(carta, p / 26.0 + vec2(0.13, 0.31)).rgb;
	vec3 col = vec3(0.0040, 0.0048, 0.0060);
	col += vec3(0.0110, 0.0150, 0.0190) * t.b * forza;
	col += vec3(0.0300, 0.0440, 0.0520) * t.r * forza;
	col += vec3(0.0620, 0.0400, 0.0160) * t.g * forza;
	ALBEDO = col;
}
