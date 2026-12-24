shader_type spatial;
// La radio del menu, vista da vicino: vernice sbucciata sugli spigoli, graffi, sporco negli angoli, metallo nudo, gomma, tela.
// COLOR.rgb colore, COLOR.a angoli chiusi | UV ruvidita, metallo | UV2 tipo, spigolo. Pezzi da strumenti/radio.py.
uniform float accesa = 1.0;
varying vec3 op;
float h31(vec3 p) { p = fract(p * vec3(0.1031, 0.1030, 0.0973)); p += dot(p, p.yxz + 33.33); return fract((p.x + p.y) * p.z); }
float vn(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h31(i), h31(i + vec3(1,0,0)), f.x), mix(h31(i + vec3(0,1,0)), h31(i + vec3(1,1,0)), f.x), f.y),
		mix(mix(h31(i + vec3(0,0,1)), h31(i + vec3(1,0,1)), f.x), mix(h31(i + vec3(0,1,1)), h31(i + vec3(1,1,1)), f.x), f.y), f.z);
}
// un graffio: righe lunghe e sottili, solo a tratti
float graffi(vec3 p, float a) { float c = cos(a); float s = sin(a); vec2 q = vec2(c * p.x - s * p.y, s * p.x + c * p.y); return smoothstep(0.86, 0.93, vn(vec3(q.x * 5.0, q.y * 190.0, p.z * 4.0))) * smoothstep(0.55, 0.75, vn(vec3(q * 7.0, 3.0))); }
void vertex() { op = VERTEX; }
void fragment() {
	int tipo = int(UV2.x + 0.5); vec3 c = pow(COLOR.rgb, vec3(1.6)); float ao = COLOR.a; float r = UV.x; float m = UV.y; float rilievo = 0.0;
	float n = vn(op * 9.0) * 0.6 + vn(op * 31.0) * 0.4; float fino = vn(op * 260.0);
	if (tipo == 0) {
		c *= 0.72 + 0.50 * n; c = mix(c, c * vec3(1.25, 1.12, 0.85), smoothstep(0.55, 0.8, vn(op * 4.0 + 7.0)));
		float via = smoothstep(0.42, 0.60, UV2.y * (0.45 + 0.85 * vn(op * 42.0)) + 0.12 * vn(op * 150.0)); via = max(via, max(graffi(op, 0.35), graffi(op + 5.0, -0.9)) * 0.75);
		via = max(via, smoothstep(0.80, 0.84, vn(op * 21.0 + 3.0)) * smoothstep(0.52, 0.66, vn(op * 3.3 + 11.0)));   // scrostature
		c = mix(c, vec3(0.30, 0.285, 0.26) * (0.7 + 0.5 * fino), via); m = mix(m, 0.92, via); r = mix(r + 0.18 * (n - 0.5) + 0.10 * fino, 0.36 + 0.2 * fino, via); rilievo = fino * 0.35 - via * 1.2;
	} else if (tipo == 1) { c *= 0.70 + 0.45 * n; c = mix(c, c * 1.5, clamp(UV2.y, 0.0, 1.0) * 0.7); r += 0.28 * (n - 0.45) + 0.10 * fino; rilievo = fino * 0.3; }
	else if (tipo == 2) { c = mix(c, c * 2.6 + 0.012, clamp(UV2.y * n * 1.3, 0.0, 1.0)); c += 0.010 * smoothstep(0.55, 0.8, n); rilievo = fino * 0.6; }
	else if (tipo == 3) { float t = sin((op.x + op.z) * 620.0) * sin(op.y * 620.0); c *= 0.75 + 0.25 * t + 0.35 * (n - 0.5); rilievo = t * 0.8; }
	c = mix(vec3(0.030, 0.024, 0.016), c, smoothstep(0.12, 0.72, ao));   // sporco dove la mano non arriva
	if (tipo == 0 || tipo == 1) r = mix(0.9, r, smoothstep(0.2, 0.7, ao));
	vec3 dx = dFdx(VERTEX); vec3 dy = dFdy(VERTEX); vec3 r1 = cross(dy, NORMAL); vec3 r2 = cross(NORMAL, dx); float det = dot(dx, r1); float h = rilievo * 0.0011;
	vec3 g = sign(det) * (dFdx(h) * r1 + dFdy(h) * r2); NORMAL = normalize(abs(det) * NORMAL - g + NORMAL * 1e-9);
	ALBEDO = c; METALLIC = m; ROUGHNESS = clamp(r, 0.08, 1.0); SPECULAR = 0.5; AO = ao; AO_LIGHT_AFFECT = 0.45;
	if (tipo == 5) { ALBEDO = COLOR.rgb * 0.15; METALLIC = 0.0; EMISSION = pow(COLOR.rgb, vec3(1.6)) * accesa; AO = 1.0; }
}
