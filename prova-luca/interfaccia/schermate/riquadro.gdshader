shader_type canvas_item;
// Un riquadro di GIOCA: fumo della modalita, la sua gente ritagliata, e il nero in basso dove sta scritto il nome.
#include "res://interfaccia/schermate/fumo.gdshaderinc"
uniform sampler2D gente : filter_linear_mipmap, repeat_disable;
uniform sampler2D gente_b : filter_linear_mipmap, repeat_disable;
uniform vec4 dove = vec4(0.0, 0.0, 1.0, 1.0);     // rettangolo della gente dentro il riquadro, da 0 a 1
uniform vec4 dove_b = vec4(0.0, 0.0, 1.0, 1.0);
uniform vec2 sposta = vec2(0.0);                  // la gente si muove meno del fumo
uniform float acceso = 0.0;
vec4 ritaglio(sampler2D t, vec4 r, vec2 uv) {
	vec2 q = (uv - r.xy) / r.zw; q = (q - vec2(0.5, 1.0)) / (1.0 + 0.045 * acceso) + vec2(0.5, 1.0);
	q.y -= 0.0045 * sin(ora * 1.7 + q.x * 5.0) * smoothstep(1.0, 0.2, q.y); q.x += 0.0030 * sin(ora * 0.9 + q.x * 3.0) * smoothstep(1.0, 0.1, q.y);   // respirano
	return (q.x < 0.0 || q.x > 1.0 || q.y < 0.0 || q.y > 1.0) ? vec4(0.0) : texture(t, q);
}
void fragment() {
	vec3 c = fondo(UV - sposta * 0.6); vec4 a = ritaglio(gente, dove, UV - sposta);
	if (taglio > 0.5) { float s = (UV.x - 0.5) * lungo + (UV.y - 0.5) * 0.42; a *= smoothstep(0.012, -0.004, s); vec4 b = ritaglio(gente_b, dove_b, UV - sposta) * smoothstep(-0.012, 0.004, s); a = a.a > b.a ? a : b; }
	c = mix(c, a.rgb * 1.1, a.a); c *= 1.0 - 0.90 * smoothstep(0.50, 0.86, UV.y); COLOR = vec4(c * mix(0.62, 1.08, acceso), 1.0);
}
