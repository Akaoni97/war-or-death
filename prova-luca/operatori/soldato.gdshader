shader_type spatial;
// Il materiale degli operatori (28/12/2026), tolto da mappe/uber.gdshader che resta alla mappa. Stessi vertici e stessi nomi: COLOR.rgb colore, COLOR.a occlusione | UV = ruvidita, metallo | UV2 = tipo, usura.
// Da vicino: tela, cordura, graffi, cuciture, bordi consumati. Da lontano quei dettagli diventano rumore: si spengono, e al loro posto crescono gli stacchi tra i pezzi, il bordo di luce e la luce dall'alto.
uniform vec3 team : source_color = vec3(0.1, 0.35, 0.9);
uniform vec3 camo_a : source_color = vec3(0.36, 0.37, 0.26);
uniform vec3 camo_b : source_color = vec3(0.23, 0.26, 0.17);
uniform vec3 camo_c : source_color = vec3(0.45, 0.39, 0.28);
uniform vec3 camo_d : source_color = vec3(0.13, 0.12, 0.09);
uniform float detail = 1.0;
uniform float rim = 0.0;
uniform float fog_on = 0.0;
uniform sampler2D fog_map : filter_linear, repeat_disable, hint_default_white;
uniform vec2 map_size = vec2(24.0, 18.0);
uniform sampler2D stoffa : filter_linear_mipmap_anisotropic, repeat_enable, hint_default_black;   // da strumenti/tessuti_texture.py
uniform sampler2D attacchi : filter_linear_mipmap_anisotropic, repeat_enable, hint_default_black;
uniform float ossa = 1.0;   // CUSTOM0 e la posizione a riposo
varying vec3 op; varying vec3 wp; varying float su;
float h31(vec3 p) { p = fract(p * vec3(0.1031, 0.1030, 0.0973)); p += dot(p, p.yxz + 33.33); return fract((p.x + p.y) * p.z); }
float vn(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h31(i), h31(i + vec3(1,0,0)), f.x), mix(h31(i + vec3(0,1,0)), h31(i + vec3(1,1,0)), f.x), f.y),
		mix(mix(h31(i + vec3(0,0,1)), h31(i + vec3(1,0,1)), f.x), mix(h31(i + vec3(0,1,1)), h31(i + vec3(1,1,1)), f.x), f.y), f.z);
}
void vertex() { op = mix(VERTEX, CUSTOM0.xyz, ossa); wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; su = normalize(MODEL_NORMAL_MATRIX * NORMAL).y; }
void fragment() {
	float kind = floor(UV2.x + 0.5); float ao = COLOR.a; float r = UV.x; float px = length(fwidth(op));
	float lon = smoothstep(0.0035, 0.013, px);   // 0 da vicino, 1 alla distanza a cui si gioca
	vec3 c = pow(COLOR.rgb, vec3(1.45));
	bool panno = kind == 1.0 || kind == 2.0 || kind == 6.0 || kind == 8.0;
	if (kind == 1.0) {   // divisa: chiazze larghe, coi bordi dritti da vicino e quasi fuse da lontano
		vec3 q = op * vec3(5.6, 8.0, 5.6); float n1 = vn(q) * 0.65 + vn(q * 2.7) * 0.35; float n2 = vn(q * 1.25 + 17.0) * 0.6 + vn(q * 3.1 + 5.0) * 0.4;
		c = mix(mix(camo_a, camo_b, smoothstep(0.50, 0.53, n1)), camo_c, smoothstep(0.56, 0.59, n2));
		c = mix(c, mix(camo_d, camo_b, 0.45), smoothstep(0.64, 0.66, vn(q * 1.7 + 41.0)));
		c = mix(c, camo_a, 0.50 * lon) * 1.22; c = max(mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))), c, mix(1.15, 1.5, lon)), vec3(0.0));   // da lontano un po' piu di colore: blu e ruggine, non grigio
	}
	else if (kind == 2.0 || kind == 8.0) c *= 1.22;
	else if (kind == 3.0) c = team;
	else if (kind == 6.0) c = mix(vec3(dot(team, vec3(0.3, 0.55, 0.15))), team, 0.80) * 0.60 * (c.r / 0.4767);   // tela consumata, non plastica
	else if (kind == 7.0) c = team * 0.15;
	else if (kind == 4.0) c *= 1.08;
	float cuce = 1.0 - smoothstep(0.0026, 0.0065, px); vec2 riga = vec2(0.0); float sp = max(0.0, px * 0.5 - 0.0006);   // cuciture: x la piega scura, y il filo chiaro. Solo da vicino
	if (cuce > 0.0 && kind == 1.0) {
		float d = 1.0; float lungo = op.y;
		if (op.y < 0.86) { float m = mix(0.055, 0.0, smoothstep(0.10, 0.90, op.y)) * sign(op.x) + 0.045 * (1.0 - abs(op.y - 0.50) * 2.2) * step(0.0, op.x); d = abs(op.z - m); if (abs(op.x) < 0.115) d = 1.0; }   // fianco dei pantaloni
		float rinf = min(abs(op.y - 0.655), abs(op.y - 0.355)); if (op.y < 0.8 && op.z > 0.0 && rinf < d) { d = rinf; lungo = op.x; }   // toppa di rinforzo al ginocchio
		if (op.y > 1.02 && op.z < 0.0 && abs(op.x) < 0.2 && abs(op.y - 1.405) < d) { d = abs(op.y - 1.405); lungo = op.x; }   // carre dietro le spalle
		if (op.y > 0.98 && op.z > 0.03 && abs(op.x) < 0.02) { d = 1.0; float z = abs(op.x); riga.x = 1.0 - smoothstep(0.0035, 0.0045, z); riga.y = (1.0 - smoothstep(0.0022, 0.003, z)) * step(0.45, fract(op.y * 130.0)); }   // cerniera
		riga.x = max(riga.x, 1.0 - smoothstep(0.0014 + sp, 0.0032 + sp, d)); riga.y = max(riga.y, (1.0 - smoothstep(0.0007 + sp * 0.5, 0.0018 + sp * 0.5, abs(d - 0.0068))) * step(0.35, fract(lungo * 95.0)));
	}
	else if (cuce > 0.0 && kind == 6.0) {   // spalle e risvolti trapuntati a rombi
		vec2 q = vec2(op.y + (op.x + op.z) * 0.7, op.y - (op.x + op.z) * 0.7) * 26.0; vec2 l = abs(fract(q) - 0.5); float d = 0.5 - max(l.x, l.y);
		riga.x = 1.0 - smoothstep(0.03, 0.10 + sp * 26.0, d); riga.y = (1.0 - smoothstep(0.012, 0.03, d)) * step(0.4, fract((q.x + q.y) * 2.5)) * 0.6;
	}
	c = mix(c, c * 0.45, riga.x * cuce * 0.85); c = mix(c, c * 1.5 + 0.06, riga.y * cuce * 0.7);
	float grime = vn(op * 7.0) * 0.6 + vn(op * 23.0) * 0.4;
	if (kind != 5.0 && kind != 7.0) c *= mix(0.82 + 0.36 * grime, 1.0, 0.6 * lon);
	// bordi consumati: chiari, e piu forti da lontano, dove sono loro a disegnare i pezzi
	c = mix(c, c * 1.9 + 0.045, clamp(UV2.y * (0.18 + grime) * mix(0.85, 1.5, lon), 0.0, 1.0));
	if (kind != 7.0) {
		vec3 ax = dFdx(op); vec3 ay = dFdy(op); vec3 nr = abs(cross(ax, ay)); vec3 eu; vec3 ev;
		if (nr.y > nr.x && nr.y > nr.z) { eu = vec3(1.0, 0.0, 0.0); ev = vec3(0.0, 0.0, 1.0); }
		else if (nr.x > nr.z) { eu = vec3(0.0, 0.0, 1.0); ev = vec3(0.0, 1.0, 0.0); }
		else { eu = vec3(1.0, 0.0, 0.0); ev = vec3(0.0, 1.0, 0.0); }
		vec2 uv = vec2(dot(op, eu), dot(op, ev)); vec2 ux = vec2(dot(ax, eu), dot(ax, ev)); vec2 uy = vec2(dot(ay, eu), dot(ay, ev));
		vec2 p = vec2(0.0); vec4 at = textureGrad(attacchi, uv * 3.1, ux * 3.1, uy * 3.1);
		if (kind == 1.0 || kind == 6.0) p = (textureGrad(stoffa, uv * 3.6, ux * 3.6, uy * 3.6).rg * 2.0 - 1.0) * (kind == 1.0 ? 0.70 : 0.38);
		else if (kind == 2.0 || kind == 8.0) {
			p = (textureGrad(stoffa, uv * 5.0, ux * 5.0, uy * 5.0).ba * 2.0 - 1.0) * 0.60;
			if (kind == 8.0) { vec4 m = textureGrad(attacchi, uv * 3.3, ux * 3.3, uy * 3.3); p += (m.rg * 2.0 - 1.0) * 1.1; }
		}
		// dalla pendenza sulla stoffa alla normale: le derivate sullo schermo fanno da ponte
		p *= 1.0 - 0.7 * lon;
		vec3 g = eu * p.x + ev * p.y; vec3 dx = dFdx(VERTEX); vec3 dy = dFdy(VERTEX); vec3 r1 = cross(dy, NORMAL); vec3 r2 = cross(NORMAL, dx); float det = dot(dx, r1);
		NORMAL = normalize(abs(det) * NORMAL - sign(det) * (dot(g, ax) * r1 + dot(g, ay) * r2) + NORMAL * 1e-9);
		c *= mix(0.80 + 0.40 * at.a, 1.0, 0.6 * lon);
		if (kind == 0.0) { c = mix(c, c * 2.2 + 0.05, at.b * (0.35 + 0.65 * step(0.05, UV2.y)) * (1.0 - 0.6 * lon)); r += (at.a - 0.5) * 0.35; }
		c += vec3(0.055, 0.049, 0.040) * smoothstep(0.42, 0.0, op.y) * at.a;   // polvere sugli stivali
	}
	// luce dall'alto dipinta: elmetto e spalle avanti, gambe staccate dal busto
	c *= mix(1.0, mix(0.80, 1.24, smoothstep(-0.1, 0.9, su)), mix(0.75, 1.0, lon));
	float buco = mix(panno ? 0.46 : 0.24, 1.0, ao); buco = mix(buco, buco * smoothstep(0.10, 0.62, ao) + 0.10, 0.55 * lon);   // da lontano le fessure tra i pezzi si scuriscono: e la riga che li separa
	c *= buco;
	float seen = smoothstep(0.15, 0.85, mix(1.0, texture(fog_map, wp.xz / map_size).r, fog_on));
	ALBEDO = c * mix(vec3(0.05, 0.06, 0.074), vec3(mix(1.0, 1.15, fog_on)), seen) + dot(c, vec3(0.3, 0.59, 0.11)) * vec3(0.094, 0.11, 0.136) * (1.0 - seen);
	AO = panno ? 0.25 + 0.75 * ao : ao; AO_LIGHT_AFFECT = 0.55;
	if (panno) { r = 1.0; SPECULAR = 0.12 * mix(0.15, 1.0, seen); } else SPECULAR = 0.5 * mix(0.15, 1.0, seen);
	METALLIC = UV.y; ROUGHNESS = clamp(r + (grime - 0.5) * 0.25, 0.04, 1.0);
	// bordo di luce: fredda e sottile da vicino; da lontano piu larga e un po' nel colore della squadra, cosi la sagoma stacca da qualunque pavimento
	float f = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0); float fr = mix(pow(f, 3.0), pow(f, 2.2), lon); float alto = smoothstep(-0.35, 0.65, su);
	vec3 bordo = team * 0.5 * rim + mix(vec3(0.17, 0.20, 0.25), mix(vec3(0.17, 0.19, 0.22), team, 0.40), lon) * alto;
	EMISSION = (bordo * fr * mix(0.35, 1.0, ao) + c * mix(0.03, 0.07, lon)) * seen;
	if (kind == 5.0) EMISSION += c * 0.25;
	if (kind == 7.0) { SPECULAR = 0.0; EMISSION = (team + 0.02) * 1.0 * seen; }
}
