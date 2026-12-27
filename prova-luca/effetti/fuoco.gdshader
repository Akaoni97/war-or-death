shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled, skip_vertex_transform;
// Una fila di lingue di fuoco: un rettangolo dritto verso la camera, largo e alto quanto la sua scala. I lati sfumano, cosi due caselle vicine fanno un fuoco solo.
// Copre quello che ha dietro invece di sommarsi: resta arancione anche sopra un pavimento chiaro.
uniform float forza = 1.0;
uniform float copre = 0.80;   // quanto nasconde quello che ha dietro: addosso a qualcuno meno
uniform float fisso = -1.0;   // chi si muove tiene il suo disegno; il fuoco a terra lo prende dal posto
uniform float radice = 0.14;   // quanto sfuma alla base
uniform float avanti = 0.0;   // metri verso chi guarda: cosi avvolge un oggetto invece di restarci dentro
varying float largo;   // metri lungo la fila
varying float seme;
float h(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float n(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz; seme = fisso >= 0.0 ? fisso : fract(sin(dot(o.xz, vec2(12.9898, 78.233))) * 437.5453) * 41.0;
	vec3 lato = normalize(vec3(INV_VIEW_MATRIX[0].x, 0.0, INV_VIEW_MATRIX[0].z)); vec3 su = normalize(vec3(0.0, 1.0, 0.0) + INV_VIEW_MATRIX[1].xyz);
	largo = VERTEX.x * length(MODEL_MATRIX[0].xyz);
	VERTEX = (VIEW_MATRIX * vec4(o + lato * largo + su * (VERTEX.y + 0.5) * length(MODEL_MATRIX[1].xyz), 1.0)).xyz; VERTEX *= 1.0 - avanti / max(length(VERTEX), 1.0);
}
void fragment() {
	float y = 1.0 - UV.y; float t = TIME * 1.08 + seme; float x = largo * 5.6 + seme; float q = UV.x * 2.0 - 1.0; float lati = 1.0 - smoothstep(0.28, 1.0, abs(q));
	x += (n(vec2(x * 0.6, y * 2.2 - t * 1.6)) - 0.5) * 1.5 * y;                                                                        // si piegano salendo
	float cima = (0.23 + 0.77 * smoothstep(0.30, 0.86, n(vec2(x, t * 1.1)) * 0.72 + n(vec2(x * 2.1 + 7.0, t * 2.3)) * 0.28)) * lati;   // quanto e alta la lingua, qui e adesso
	float r = n(vec2(x * 1.3, y * 3.6 - t * 2.9)) * 0.62 + n(vec2(x * 3.1, y * 7.4 - t * 4.6)) * 0.38;                                  // e quanto e strappata
	float ricciolo=n(vec2(x*2.7+r,y*8.4-t*5.2));
	float dentro = (cima * (0.40 + r * 0.99 + 0.21*(ricciolo-.5)) - y) / max(cima, 0.10);
	float piede = smoothstep(0.0, radice, y - 0.5 * radice * q * q - 0.05 * r);                                                                  // alla base sfuma, tonda: niente taglio dritto
	float f = smoothstep(0.0, 0.34, dentro) * piede * (1.0-smoothstep(0.86,1.0,y)); float caldo = clamp(dentro * 0.85 + (r - 0.5) * 0.7, 0.0, 1.0) * mix(0.55, 1.0, piede);
	vec3 c = mix(vec3(0.40, 0.018, 0.002), vec3(0.95, 0.165, 0.006), smoothstep(0.02, 0.38, caldo)); c = mix(c, vec3(1.20, 0.47, 0.050), smoothstep(0.42, 0.95, caldo));
	// Le punte si staccano entro il profilo della casella.
	float lembo=smoothstep(.70,.89,ricciolo)*smoothstep(-.26,.0,dentro)*lati;
	f=max(f,lembo*.72*piede*(1.-smoothstep(.72,1.,y)));
	c=mix(c,vec3(1.65,.91,.26),smoothstep(.65,.97,caldo)*(1.-smoothstep(.08,.47,y)));
	vec2 g = vec2(largo * 13.0 + sin(y * 5.0 + t) * 0.8, y * 6.0 - t * 1.4 + seme); vec2 k = fract(g) - 0.5;                              // e qualche favilla che scappa
	float favilla = step(0.93, h(floor(g))) * (1.-smoothstep(.04,.22,length(k*vec2(1.35,.76)))) * lati * (1.-smoothstep(.6,1.,y)) * smoothstep(0.2, 0.4, y);
	ALBEDO = c * f * forza + vec3(1.3, 0.50, 0.10) * favilla * forza; ALPHA = f * copre;
}
