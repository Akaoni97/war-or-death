shader_type spatial;
render_mode depth_draw_never, shadows_disabled, cull_disabled;
// Tutte le macchie di sangue in un solo disegno. INSTANCE_CUSTOM: x riquadro + 64 * chi la puo vedere (+ 256 specchiata), y quando nasce, z in quanti secondi si allarga, w quanto e piena.
// Il sangue e un velo di liquido: dove e spesso e quasi nero, dove e sottile lascia vedere il pavimento. Fresco riflette le lampade, poi si asciuga dai bordi e diventa bruno e opaco.
uniform sampler2D disegno : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D grana : filter_linear_mipmap, repeat_enable;
uniform sampler2D fog_map : filter_linear, repeat_disable, hint_default_white;
uniform vec2 map_size = vec2(24.0, 18.0);
uniform float ora = 0.0;
uniform int chi = 1;
varying vec3 wp; varying flat vec4 dati;   // quanto si e allargata, quanto e piena, quanto e secca, muro
varying flat vec4 m;                       // metri per unita di UV, lungo x e y; larghezza del bordo; ogni quanti punti si misura la pendenza (le pozze sono dolci)
varying flat vec3 ax; varying flat vec3 ay;
void vertex() {
	int k = int(INSTANCE_CUSTOM.x + 0.5); int r = k & 63; float eta = ora - INSTANCE_CUSTOM.y; float sp = (k & 256) != 0 ? -1.0 : 1.0; vec2 q = vec2(UV.x, sp < 0.0 ? 1.0 - UV.y : UV.y); vec2 c; float l; bool pozza = r == 2 || (r > 3 && r < 8) || r == 11;
	if (r < 12) { l = 0.25; c = vec2(float(r % 4), r < 4 ? 0.0 : float(r / 4 + 1)); }
	else if (r < 22) { l = 0.125; r -= 12; c = vec2(float(r % 8), float(2 + r / 8)); }
	else { l = 0.0625; r -= 28; int g = 10 + r / 4; c = vec2(float((g % 8) * 2 + r % 2), float(4 + (g / 8) * 2 + (r % 4) / 2)); }
	UV = (q + c) * l; float su = clamp(eta / max(INSTANCE_CUSTOM.z, 0.001), 0.0, 1.0);
	vec3 n = normalize(MODEL_NORMAL_MATRIX * NORMAL); wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec2 grande = vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz)); m = vec4(grande / l, clamp(min(grande.x, grande.y) * 0.05, 0.0022, 0.013), pozza ? 7.0 : 1.0);
	ax = MODEL_MATRIX[0].xyz / grande.x; ay = MODEL_MATRIX[1].xyz / grande.y;
	dati = vec4(1.0 - pow(1.0 - su, 2.2), INSTANCE_CUSTOM.w, smoothstep(12.0, 110.0, eta), 1.0 - smoothstep(0.3, 0.7, abs(n.y)));
	if (eta < 0.0 || (((k >> 6) & 3) & chi) == 0) VERTEX = vec3(0.0);
}
void fragment() {
	vec2 d = texture(disegno, UV).rg; vec2 e = max(fwidth(UV) * 0.75, vec2(m.w / vec2(textureSize(disegno, 0)))); vec2 suolo = mix(wp.xz, vec2(wp.x + wp.z, wp.y), dati.w);
	vec2 cem = texture(grana, suolo * 1.1).rg; float grumi = texture(grana, suolo * 0.55 + 0.3).g;
	// quanto dista dal bordo, in metri: cosi il bordo e largo uguale in una goccia e in una pozza
	vec2 g = vec2(texture(disegno, UV + vec2(e.x, 0.0)).r - texture(disegno, UV - vec2(e.x, 0.0)).r, texture(disegno, UV + vec2(0.0, e.y)).r - texture(disegno, UV - vec2(0.0, e.y)).r) / (2.0 * e * m.xy);
	float ripido = max(length(g), 0.35); float s = mix(0.97, 0.06 + 0.50 * (1.0 - dati.y), dati.x); float px = max(length(fwidth(wp)) * 0.6, 0.0004);
	float dist = (d.r - s) / ripido + (cem.r - 0.5) * m.z * 0.55; float a = smoothstep(-px, px, dist);
	// il cemento beve: attorno resta un alone umido, sottile
	float alone = smoothstep(-m.z * 1.5, 0.0, dist) * step(0.004, d.r) * (0.20 + 0.10 * dati.z) * cem.r;
	if (a + alone < 0.02) discard;
	float bordo = clamp(dist / m.z, 0.0, 1.0); float su = 1.0 - (1.0 - bordo) * (1.0 - bordo); float secco = clamp(dati.z * 1.5 - 0.5 * bordo, 0.0, 1.0);   // asciuga prima dove e sottile
	float spesso = mix(0.30, 1.0, su) * mix(0.40, 1.0, d.g) * mix(0.55, 1.0, dati.y) * mix(0.72, 1.12, grumi) - (cem.r - 0.45) * 0.55 * (1.0 - su * 0.75);
	spesso *= mix(0.80, 1.0, max(smoothstep(0.0, 0.060, dist + (grumi - 0.5) * 0.05), 1.0 - smoothstep(0.004, 0.012, m.z)));   // una pozza e piu fonda in mezzo
	spesso = clamp(spesso + 0.22 * dati.z * (1.0 - smoothstep(0.0, 0.7, abs(bordo - 0.35))), 0.05, 1.0);   // asciugando, il pigmento si ferma sul bordo
	vec3 fresco = mix(vec3(0.165, 0.0085, 0.0062), vec3(0.050, 0.0022, 0.0020), smoothstep(0.15, 0.95, spesso)); vec3 bruno = mix(vec3(0.120, 0.0190, 0.0110), vec3(0.030, 0.0060, 0.0045), smoothstep(0.15, 0.95, spesso));
	float vede = texture(fog_map, wp.xz / map_size).r;
	ALBEDO = mix(fresco, bruno, secco) * mix(1.0, 1.5, dati.w) * mix(0.28, 1.0, vede);
	ALPHA = max(a * mix(0.58, 0.985, smoothstep(0.05, 0.62, spesso)), alone);
	// la superficie: bombata al bordo, appena mossa in mezzo, piu ruvida quando si secca
	vec2 q = suolo * 0.31; float k = 0.05 + 0.14 * dati.z; vec2 t = vec2(texture(grana, q + vec2(0.02, 0.0)).g - texture(grana, q - vec2(0.02, 0.0)).g, texture(grana, q + vec2(0.0, 0.02)).g - texture(grana, q - vec2(0.0, 0.02)).g) * k;
	vec2 pende = -g / ripido * (1.0 - bordo) * 0.85 * a; vec3 n = normalize(cross(ax, ay)); vec3 vw = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz); if (dot(n, vw) < 0.0) n = -n;
	vec3 nw = normalize(n + ax * (pende.x + t.x) + ay * (pende.y + t.y));
	NORMAL = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);
	float bagnato = a * (1.0 - secco) * smoothstep(0.25, 0.75, spesso);
	ROUGHNESS = mix(0.80, 0.20, bagnato); SPECULAR = mix(0.08, 0.20, bagnato);
	// le lampade del soffitto, riflesse: strisce che si muovono con chi guarda. Fioche: il sangue non e una luce
	vec3 r = reflect(-vw, nw); float fr = 0.035 + 0.965 * pow(1.0 - clamp(dot(nw, vw), 0.0, 1.0), 5.0); vec2 l = (wp.xz + r.xz * (3.2 / max(r.y, 0.15))) / vec2(3.1, 2.3); l = abs(fract(l) - 0.5);
	float lampada = (1.0 - smoothstep(0.02, 0.24, l.x)) * (1.0 - smoothstep(0.0, 0.13, l.y)) * smoothstep(0.1, 0.4, r.y);
	EMISSION = vec3(1.0, 0.95, 0.90) * (lampada * lampada * mix(0.5, 1.6, smoothstep(0.004, 0.012, m.z)) + 0.03) * fr * bagnato * smoothstep(0.2, 1.0, vede);
}
