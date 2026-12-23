shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled, fog_disabled;
// Il fascio di un faro nella polvere: pieno vicino alla lampada, svanisce ai bordi e lontano.
uniform vec4 tinta : source_color = vec4(1.0, 0.92, 0.75, 1.0);
uniform float forza = 0.2;
void fragment() {
	float bordo = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 1.6);
	float lungo = pow(1.0 - UV.y * 2.0, 1.5);   // il fianco del cilindro usa mezza texture
	ALBEDO = tinta.rgb * forza * bordo * max(lungo, 0.0); ALPHA = 1.0;
}
