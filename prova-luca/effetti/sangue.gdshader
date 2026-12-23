shader_type spatial;
render_mode depth_draw_never, shadows_disabled, cull_disabled;
// Tutte le macchie di sangue in un solo disegno. INSTANCE_CUSTOM: x riquadro + 32 * chi la puo vedere, y quando nasce, z in quanti secondi si allarga, w quanto e piena.
uniform sampler2D disegno : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D fog_map : filter_linear, repeat_disable, hint_default_white;
uniform vec2 map_size = vec2(24.0, 18.0);
uniform float ora = 0.0;
uniform int chi = 1;
varying vec3 wp; varying float muro; varying vec3 dati;   // quanto si e allargata, quanto e piena, quanto e secca
void vertex() {
	int c = int(INSTANCE_CUSTOM.x + 0.5); int r = c & 31; float eta = ora - INSTANCE_CUSTOM.y;
	if (r < 4 || r > 19) UV = (UV + vec2(float(r % 4), r < 4 ? 0.0 : 2.0)) / vec2(4.0, 3.0); else { r -= 4; UV = (UV + vec2(float(r % 8), 2.0 + float(r / 8))) / vec2(8.0, 6.0); }
	float su = clamp(eta / max(INSTANCE_CUSTOM.z, 0.001), 0.0, 1.0); dati = vec3(1.0 - pow(1.0 - su, 2.2), INSTANCE_CUSTOM.w, smoothstep(8.0, 70.0, eta));
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	muro = 1.0 - abs(normalize(MODEL_NORMAL_MATRIX * NORMAL).y);
	if (eta < 0.0 || ((c >> 5) & chi) == 0) VERTEX = vec3(0.0);
}
void fragment() {
	vec2 d = texture(disegno, UV).rg; vec2 px = 1.5 / vec2(textureSize(disegno, 0));
	float s = mix(0.97, 0.05 + 0.55 * (1.0 - dati.y) * d.g * 1.6, dati.x); float a = smoothstep(s, s + 0.10, d.r);
	if (a < 0.01) discard;
	float spesso = smoothstep(s, s + 0.20, d.r) * dati.y;
	// il bordo e in rilievo: prende la luce come un liquido
	vec2 g = vec2(texture(disegno, UV + vec2(px.x, 0.0)).r - d.r, texture(disegno, UV + vec2(0.0, px.y)).r - d.r) * (1.0 - spesso);
	NORMAL_MAP = vec3(clamp(0.5 - g * vec2(3.0, -3.0), 0.0, 1.0), 1.0); NORMAL_MAP_DEPTH = 0.8;
	vec3 fresco = mix(vec3(0.250, 0.0070, 0.0055), vec3(0.088, 0.0022, 0.0018), spesso); vec3 secco = mix(vec3(0.105, 0.0100, 0.0065), vec3(0.042, 0.0042, 0.0032), spesso);
	ALBEDO = mix(fresco, secco, dati.z) * mix(0.82, 1.18, d.g) * mix(1.0, 1.9, muro) * mix(0.28, 1.0, texture(fog_map, wp.xz / map_size).r);
	ALPHA = a * mix(0.86, 0.97, spesso) * mix(0.75, 1.0, dati.y); ROUGHNESS = mix(mix(0.42, 0.32, spesso), 0.65, dati.z); SPECULAR = 0.28;
}
