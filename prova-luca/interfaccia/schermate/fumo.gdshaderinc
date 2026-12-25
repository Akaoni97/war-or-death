// Fumo colorato, fasci di luce e scintille dietro ai soldati delle schermate. Lo usano scena_viva.gd (3D) e i riquadri di GIOCA (2D).
uniform vec3 tinta_a = vec3(0.06, 0.26, 1.0);
uniform vec3 tinta_b = vec3(1.0, 0.07, 0.04);
uniform float taglio = 0.0;        // 1 = meta e meta, divise da una lama di luce in diagonale
uniform vec2 faro = vec2(0.5, 0.25); // da dove scendono i fasci
uniform vec2 faro_b = vec2(0.76, 0.25);
uniform float lungo = 3.26;        // larghezza / altezza
uniform float forza = 1.0;
uniform float scintille = 1.0;
uniform float corre = 0.0;         // il fumo scappa via di lato: loro corrono
uniform float ora = 0.0;
float h21(vec2 p) { p = fract(p * vec2(123.34, 345.45)); p += dot(p, p + 34.345); return fract(p.x * p.y); }
float vn(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y); }
vec3 alone(vec2 uv, vec2 da, vec3 c, float f) {
	vec2 d = vec2((uv.x - da.x) * lungo, uv.y - da.y); float al = exp(-dot(d, d) / 0.34); float an = atan(uv.y + 0.35, d.x);
	float ra = max(0.0, 0.5 * sin(an * 23.0 + ora * 0.13) + 0.5 * sin(an * 41.0 - ora * 0.09)); return c * (0.045 + 0.10 * f * (1.0 - uv.y * 0.6) + al * (0.26 + 0.85 * f) + 0.24 * ra * al);
}
vec3 fondo(vec2 uv) {
	vec2 q = vec2(uv.x * lungo, uv.y) * 2.6 + vec2(ora * (0.05 + corre), -ora * 0.02); float f = vn(q) * 0.55 + vn(q * 2.1 + 7.0) * 0.30 + vn(q * 4.3 - ora * 0.05) * 0.15; f = smoothstep(0.25, 0.85, f);
	vec3 c = alone(uv, faro, tinta_a, f); float s = (uv.x - 0.5) * lungo + (uv.y - 0.5) * 0.42;
	if (taglio > 0.5) { c = mix(c, alone(uv, faro_b, tinta_b, f), smoothstep(-0.004, 0.004, s)); float t = 0.85 + 0.15 * sin(ora * 2.3) * sin(ora * 7.1); c += (vec3(1.0, 0.78, 0.6) * exp(-pow(s / 0.0065, 2.0)) + vec3(0.42, 0.18, 0.15) * exp(-abs(s) / 0.045)) * t; }
	for (int k = 0; k < 2; k++) {   // scintille che salgono
		vec2 g = vec2(uv.x * lungo + (corre * 0.5) * ora, uv.y) * (9.0 + 5.0 * float(k)) + vec2(sin(ora * 0.4 + float(k)) * 0.4, ora * (0.55 + 0.3 * float(k))); vec2 i = floor(g); float r = h21(i + float(k) * 17.0);
		if (r > 0.80) { vec2 p = fract(g) - 0.5 - 0.32 * vec2(sin(r * 90.0), cos(r * 70.0)); c += scintille * mix(tinta_a, vec3(1.0, 0.6, 0.25), taglio > 0.5 ? 0.8 : 0.35) * smoothstep(0.05, 0.0, length(p * vec2(1.6, 1.0))) * (0.5 + 0.5 * sin(ora * 3.0 + r * 60.0)) * 1.3; }
	}
	float v = 1.12 - 0.62 * pow(abs(uv.x - 0.5) * 2.0, 4.0) - 1.4 * max(0.18 - uv.y, 0.0); return c * v * forza;
}
