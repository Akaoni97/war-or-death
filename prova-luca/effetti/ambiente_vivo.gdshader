shader_type spatial;
render_mode cull_disabled;
uniform sampler2D nebbia : filter_linear, repeat_disable, hint_default_black;
uniform vec2 dimensione;
uniform float tempo;
uniform int tipo; // 0 etichetta, 1 modulo, 2 banconota, 3 aspiratore
varying vec2 cella;
varying float guasto;

void vertex() {
	cella = MODEL_MATRIX[3].xz / dimensione;
	guasto = INSTANCE_CUSTOM.z;
	if (tipo < 3) {
		float fase = INSTANCE_CUSTOM.x;
		float aria = INSTANCE_CUSTOM.y;
		// Il lembo si solleva prima del foglio intero. Piega lungo la fibra.
		float bordo = UV.y * UV.y;
		float onda = sin(tempo * 3.1 + fase + UV.x * 2.8 + UV.y * 1.7);
		float vento = 0.5 + 0.5 * sin(tempo * 1.4 + fase);
		VERTEX.y += bordo * (0.008 + (1.0 + onda) * (0.014 * vento + 0.026 * aria));
		NORMAL = normalize(NORMAL + vec3(0.0,0.0,bordo * (0.11 + 0.15 * onda)));
	}
}

void fragment() {
	if (guasto > 1.5 || texture(nebbia, cella).r < 0.5) { discard; }
	vec3 tinta = COLOR.rgb;
	if (tipo < 3) {
		vec2 p = UV - 0.5;
		float fibra = fract(sin(dot(floor(UV * 90.0), vec2(17.4,39.6))) * 417.1);
		tinta = vec3(0.60,0.53,0.39);
		if (tipo == 0) {
			if (UV.y < 0.20) { tinta = vec3(0.61,0.135,0.018); }
			if (abs(p.x)<0.4 && UV.y>0.56 && UV.y<0.88 && sin(89.0*p.x)+cos(42.0*p.x)>0.0) { tinta *= 0.09; }
		} else if (tipo == 1) {
			tinta = vec3(0.7,0.72,0.69);
			if (UV.x<0.42 && abs(p.y+0.35)<0.045) { tinta=vec3(0.042,0.125,0.21); }
			if (abs(p.x)<0.39 && UV.y>0.3 && fract(UV.y*14.0)<0.28) { tinta*=0.29; }
			if (abs(length(p-vec2(0.22,0.22))-0.11)<0.02) { tinta=vec3(0.45,0.04,0.015); }
		} else {
			tinta = vec3(0.31,0.43,0.245);
			float cornice = max(abs(p.x),abs(p.y));
			if (abs(cornice-0.395)<0.032 || length(p*vec2(1.9,1.0))<0.26) { tinta*=0.39; }
			if (abs(p.x+0.27)<0.025) { tinta=vec3(0.73,0.58,0.28); }
		}
		tinta *= 0.86 + 0.14*fibra - 0.11*abs(p.y);
	} else {
		METALLIC = 0.42;
		tinta *= 1.0 - 0.74*guasto;
	}
	ALBEDO = tinta;
	ROUGHNESS = tipo == 3 ? 0.58 : 0.9;
}
