shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Le caselle che vedra chi arriva li. UV: dentro la casella. UV2: quante caselle dal centro. Il cono e quello di carte/vista.gd: 60 gradi per lato.
uniform vec3 tinta : source_color;
uniform float angolo = 0.0;
uniform float raggio = 8.5;
uniform float nato = 1.0;               // si apre dal centro
uniform float forza = 1.0;              // piu spento finche non si e scelto un lato
void fragment() {
	vec2 q = UV2 + UV - 0.5; float d = length(q); float dc = length(UV2);
	float scarto = abs(mod(atan(UV2.y, UV2.x) - angolo + PI, TAU) - PI);
	float dentro = dc < 0.5 ? 0.0 : smoothstep(radians(64.0), radians(60.2), scarto);
	float lontano = smoothstep(raggio, 0.8, d); float aperto = smoothstep(dc - 0.6, dc + 0.6, nato * (raggio + 1.0));
	vec2 b = min(UV, 1.0 - UV); float bordo = min(b.x, b.y); float px = max(fwidth(UV.x), fwidth(UV.y));
	float riga = 1.0 - smoothstep(0.035, 0.035 + px * 1.5, bordo - 0.035); riga *= smoothstep(0.02, 0.02 + px, bordo);
	float onda = smoothstep(0.75, 1.0, fract(d * 0.16 - TIME * 0.55)) * step(0.5, dc);
	float a = dentro * lontano * (0.26 + 0.50 * riga + 0.16 * onda) * mix(0.45, 1.0, forza);
	float mia = dc < 0.5 ? 0.16 + 0.75 * riga : 0.0;
	// fondo pieno anche sui pavimenti chiari
	ALBEDO = mix(tinta * vec3(0.10, 0.66, 0.95), tinta, clamp(riga + 0.35 * onda + (dc < 0.5 ? 0.4 : 0.0), 0.0, 1.0)); ALPHA = max(a, mia) * aperto;
}
