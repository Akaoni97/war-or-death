shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// La corsia del Carrellista: frecce dipinte sul pavimento, dalla parte in cui partira. Colore spento, niente luce.
uniform vec3 tinta : source_color;
uniform float lungo = 4.0;              // caselle
uniform float quanto = 1.0;             // si srotola dal carrello in avanti
void fragment() {
	float v = (1.0 - UV.y) * lungo; float x = abs(UV.x * 2.0 - 1.0); float px = fwidth(v) * 1.5;
	float f = fract(v * 1.5 - TIME * 0.60 + x * 0.55);
	float freccia = smoothstep(0.0, 0.04 + px, f) * smoothstep(0.46, 0.42 - px, f) * smoothstep(0.80, 0.76, x);
	float riga = smoothstep(0.87, 0.89, x) * smoothstep(1.0, 0.98, x);
	float lontano = 1.0 - 0.40 * v / max(lungo, 1.0); float nato = smoothstep(v, v + 0.25, quanto * (lungo + 0.25));
	ALBEDO = tinta * (1.0 + 0.35 * freccia); ALPHA = max(freccia * 0.66, max(riga * 0.85, 0.16 * step(x, 0.88))) * lontano * nato * smoothstep(0.30, 0.62, v);
}
