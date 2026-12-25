shader_type spatial;
// La superficie dei morti. Stessi vertici di mappe/uber.gdshader, con in piu il sangue: COLOR.rgb colore, COLOR.a occlusione | UV = ruvidita, metallo | UV2.x = tipo + sangue (da 0 a 0.45), UV2.y = usura.
// Tipi: 0 duro (osso, metallo, plastica), 2 stoffa, 4 pelle, 5 lente, 7 occhi, 9 carne viva, 10 capelli, 11 carbone, 12 pustola, 13 flanella a quadri, 14 righe, 15 pelo corto. +20: al posto del sangue c'e la bile.
// Il disegno del sangue sta nell'immagine e non nei triangoli: il vertice dice solo quanto ce n'e, cosi il bordo cola e non ha spigoli. Immagini: strumenti/carne_texture.py
uniform vec3 team : source_color = vec3(0.9, 0.55, 1.0);   // lo sguardo
uniform float fog_on = 0.0;
uniform sampler2D fog_map : filter_linear, repeat_disable, hint_default_white;
uniform vec2 map_size = vec2(24.0, 18.0);
uniform sampler2D stoffa : filter_linear_mipmap_anisotropic, repeat_enable, hint_default_black;
uniform sampler2D carne : filter_linear_mipmap_anisotropic, repeat_enable, hint_default_black;
uniform sampler2D rilievo : filter_linear_mipmap_anisotropic, repeat_enable, hint_default_black;
uniform float ossa = 1.0;
uniform float brace = 1.0;                       // quanto sono accese le crepe del bruciato
instance uniform float ferite : hint_range(0.0, 1.0) = 0.0;   // piu colpi prende, piu sangue ha addosso
varying vec3 op; varying vec3 rn; varying float su; varying vec3 wp;   // op, rn: punto e normale del corpo a riposo
void vertex() { op = CUSTOM0.xyz; rn = CUSTOM1.xyz; wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; su = normalize(MODEL_NORMAL_MATRIX * NORMAL).y; }
void fragment() {
	float tutto = UV2.x; float bile = step(19.5, tutto); tutto -= 20.0 * bile; float kind = floor(tutto + 0.5); float quanto = clamp((tutto - kind) / 0.45, 0.0, 1.0);
	vec3 c = pow(COLOR.rgb, vec3(1.45)); float ao = COLOR.a; float r = UV.x; float lucido = 0.45; vec3 luce = vec3(0.0);
	// le immagini si posano sul corpo a riposo, dai due lati che la superficie guarda di piu: restano ferme mentre si muove
	vec3 ax = dFdx(op); vec3 ay = dFdy(op); vec3 nr = normalize(abs(rn) + 1e-4); float px = length(fwidth(op));
	int a1 = nr.x > nr.y && nr.x > nr.z ? 0 : (nr.y > nr.z ? 1 : 2); int a3 = nr.x <= nr.y && nr.x <= nr.z ? 0 : (nr.y <= nr.z ? 1 : 2); if (a3 == a1) a3 = (a1 + 1) % 3; int a2 = 3 - a1 - a3;
	mat3 eu_ = mat3(vec3(0.0, 0.0, 1.0), vec3(1.0, 0.0, 0.0), vec3(1.0, 0.0, 0.0)); mat3 ev_ = mat3(vec3(0.0, 1.0, 0.0), vec3(0.0, 0.0, 1.0), vec3(0.0, 1.0, 0.0));
	vec3 eu = eu_[a1]; vec3 ev = ev_[a1]; vec2 uv = vec2(dot(op, eu), dot(op, ev)); vec2 ux = vec2(dot(ax, eu), dot(ax, ev)); vec2 uy = vec2(dot(ay, eu), dot(ay, ev));
	vec4 t = textureGrad(carne, uv * 3.1 + 0.31 * float(a1), ux * 3.1, uy * 3.1); vec2 p = vec2(0.0); float w2 = clamp((nr[a2] - 0.5) / 0.2071, 0.0, 1.0) * 0.5;
	if (w2 > 0.02) { vec3 fu = eu_[a2]; vec3 fv = ev_[a2]; t = mix(t, textureGrad(carne, vec2(dot(op, fu), dot(op, fv)) * 3.1 + 0.31 * float(a2), vec2(dot(ax, fu), dot(ax, fv)) * 3.1, vec2(dot(ay, fu), dot(ay, fv)) * 3.1), w2); }   // dove la superficie gira le due vedute si fondono: niente cuciture
	if (kind == 4.0) {   // pelle: lividi, vene, giallo dove e tesa
		p = (textureGrad(rilievo, uv * 4.2, ux * 4.2, uy * 4.2).rg * 2.0 - 1.0) * mix(0.30, 0.52, smoothstep(1.36, 1.50, op.y));
		c = mix(c, c * vec3(0.66, 0.50, 0.68), smoothstep(0.48, 0.88, t.b) * 0.62); c = mix(c, c * vec3(1.12, 1.02, 0.70), smoothstep(0.50, 0.12, t.b) * 0.40);
		c = mix(c, c * vec3(0.38, 0.30, 0.48), t.g * 0.62); c *= 0.80 + 0.40 * t.a; r += (t.a - 0.5) * 0.25; lucido = 0.40;
	} else if (kind == 9.0) {   // muscolo: fibre, membrana chiara, bagnato
		vec2 f = textureGrad(rilievo, uv * 4.0, ux * 4.0, uy * 4.0).ba * 2.0 - 1.0; p = f * 0.75; c *= 0.62 + 0.75 * t.a; c = mix(c, vec3(0.42, 0.24, 0.19), smoothstep(0.55, 0.95, abs(f.x)) * 0.30); r = 0.26; lucido = 0.60;
	} else if (kind == 10.0) {   // capelli: ciocche per il lungo
		float f = textureGrad(carne, uv * vec2(31.0, 1.1), ux * vec2(31.0, 1.1), uy * vec2(31.0, 1.1)).a * 0.6 + textureGrad(carne, uv * vec2(8.0, 0.8) + 0.4, ux * vec2(8.0, 0.8), uy * vec2(8.0, 0.8)).a * 0.4; p.x = (f - 0.5) * 1.1; c *= 0.40 + 1.20 * f; r = 0.58; lucido = 0.20;
	} else if (kind == 15.0) {   // pelo corto: ciuffi brevi, che seguono il corpo
		float f = textureGrad(carne, uv * vec2(24.0, 5.5), ux * vec2(24.0, 5.5), uy * vec2(24.0, 5.5)).a * 0.55 + textureGrad(carne, uv * vec2(10.0, 3.0) + 0.4, ux * vec2(10.0, 3.0), uy * vec2(10.0, 3.0)).a * 0.45; p = vec2((f - 0.5) * 1.3, (t.a - 0.5) * 0.35); c *= 0.42 + 1.15 * f; r = 0.70; lucido = 0.16;
	} else if (kind == 11.0) {   // carbone: placche nere, e sotto ancora la brace
		vec4 g = textureGrad(carne, uv * 2.3 + 0.37, ux * 2.3, uy * 2.3); p = (textureGrad(rilievo, uv * 3.0, ux * 3.0, uy * 3.0).rg * 2.0 - 1.0) * 1.1;
		float crepa = max(g.g, smoothstep(0.80, 0.97, g.r) * 0.55); float vivo = smoothstep(0.42, 0.85, g.b + 0.10 * sin(TIME * 1.7 + op.y * 9.0)); c *= 0.60 + 0.80 * t.a; c = mix(c, vec3(0.20, 0.17, 0.15), smoothstep(0.62, 0.95, t.a) * 0.35); c = mix(c, vec3(0.33, 0.31, 0.285), smoothstep(0.30, 0.95, su) * smoothstep(0.35, 0.72, t.a * 0.55 + t.b * 0.45) * 0.80);   // la cenere posata sopra: dall'alto si legge
		luce = mix(vec3(0.75, 0.07, 0.005), vec3(1.25, 0.42, 0.06), crepa * vivo) * crepa * vivo * brace; r = 0.92; lucido = 0.20;
	} else if (kind == 12.0) { c *= 0.75 + 0.5 * t.b; luce = c * 0.10; r = 0.22; lucido = 0.55; }
	else if (kind == 2.0 || kind == 13.0 || kind == 14.0) {   // stoffa
		p = (textureGrad(stoffa, uv * 3.6, ux * 3.6, uy * 3.6).rg * 2.0 - 1.0) * 0.22; float netto = clamp(1.0 - px * 60.0, 0.0, 1.0);
		if (kind == 13.0) { vec2 q = abs(fract(uv * 13.0) - 0.5); vec2 b = smoothstep(vec2(0.30 + px * 13.0), vec2(0.24), q); vec2 l = smoothstep(vec2(0.035 + px * 9.0), vec2(0.015), abs(q - 0.40)); c = mix(c * 0.62, c * mix(1.0, 0.16, (b.x + b.y) * 0.5) + vec3(0.10, 0.09, 0.07) * max(l.x, l.y), netto); }
		if (kind == 14.0) { float q = abs(fract(op.y * 11.0) - 0.5); c = mix(c * 0.70, mix(c, c * 0.22, smoothstep(0.27 + px * 11.0, 0.23, q)), netto); }
		c *= 0.72 + 0.50 * t.a; c = mix(c, c * vec3(0.62, 0.55, 0.42), smoothstep(0.50, 0.90, t.b) * 0.55); r = 1.0; lucido = 0.12;
	} else if (kind == 0.0) { c *= 0.70 + 0.55 * t.a; c = mix(c, c * 1.8 + 0.035, clamp(UV2.y * (0.15 + t.a) * 0.8, 0.0, 1.0)); r += (t.a - 0.5) * 0.35; }
	if (kind != 7.0 && kind != 5.0) {   // sporco di chi cammina da giorni, piu in basso
		c += vec3(0.026, 0.022, 0.016) * smoothstep(0.55, 0.0, op.y) * t.a; c *= mix(0.86, 1.10, smoothstep(0.1, 1.5, op.y)) * mix(0.86, 1.34, smoothstep(0.0, 0.9, su));
	}
	// sangue: l'alone che ha bevuto la stoffa, il velo sottile, il grumo scuro e bagnato
	quanto = clamp(quanto + ferite * smoothstep(0.35, 0.75, t.b) * 0.55, 0.0, 1.0); float bagnato = 0.0;
	if (quanto > 0.004 && kind != 7.0) {
		float s = 1.0 - quanto; float dove = t.r; float velo = max(fwidth(dove), 0.03); float m = smoothstep(s - velo, s + velo, dove); float spesso = clamp((dove - s) / 0.42 + (quanto - 0.6) * 0.8, 0.0, 1.0);
		vec3 sg = mix(mix(vec3(0.165, 0.013, 0.009), vec3(0.052, 0.0028, 0.0024), spesso), mix(vec3(0.170, 0.225, 0.022), vec3(0.070, 0.105, 0.008), spesso), bile);
		c = mix(c, c * mix(vec3(0.62, 0.30, 0.26), vec3(0.62, 0.72, 0.28), bile), smoothstep(s - 0.30, s, dove) * quanto * 0.75); c = mix(c, sg, m * mix(0.70, 0.97, spesso)); bagnato = m * smoothstep(0.25, 0.9, spesso);
		r = mix(r, mix(0.62, 0.24, spesso), m); lucido = mix(lucido, 0.42, bagnato); p *= 1.0 - 0.6 * bagnato;
	}
	if (p != vec2(0.0)) {   // dalla pendenza sulla superficie alla normale
		vec3 g = eu * p.x + ev * p.y; vec3 dx = dFdx(VERTEX); vec3 dy = dFdy(VERTEX); vec3 r1 = cross(dy, NORMAL); vec3 r2 = cross(NORMAL, dx); float det = dot(dx, r1);
		NORMAL = normalize(abs(det) * NORMAL - sign(det) * (dot(g, ax) * r1 + dot(g, ay) * r2) + NORMAL * 1e-9);
	}
	c *= mix(0.22, 1.0, ao); float seen = smoothstep(0.15, 0.85, mix(1.0, texture(fog_map, wp.xz / map_size).r, fog_on));
	if (kind == 7.0) { float b = c.r / 0.35; c = mix(c, team * 0.45, 0.10); luce = mix(vec3(1.0, 0.92, 0.80), team, 0.25 + 0.45 * UV2.y) * b * mix(0.10, 0.85, UV2.y); r = 0.12; lucido = 0.7; }
	ALBEDO = c * mix(vec3(0.05, 0.06, 0.074), vec3(mix(1.0, 1.15, fog_on)), seen) + dot(c, vec3(0.3, 0.59, 0.11)) * vec3(0.094, 0.11, 0.136) * (1.0 - seen);
	AO = ao; AO_LIGHT_AFFECT = 0.55; SPECULAR = lucido * mix(0.15, 1.0, seen) * mix(0.15, 1.0, ao); METALLIC = UV.y * (1.0 - bagnato); ROUGHNESS = clamp(r, 0.06, 1.0);
	// la luna sulle spalle: un filo freddo dall'alto, che stacca la sagoma dal pavimento. Non e un neon e non ha colore di squadra
	float fr = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.6); EMISSION = (vec3(0.19, 0.22, 0.27) * smoothstep(-0.3, 0.7, su) * fr * ao + luce) * seen;
}
