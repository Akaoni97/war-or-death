shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform sampler2D fog_map : filter_linear, repeat_disable, hint_default_white;
uniform vec2 map_size;
varying vec4 dati;
varying vec2 zona;

void vertex() {
	dati = INSTANCE_CUSTOM;
	zona = MODEL_MATRIX[3].xz / map_size;
	vec3 dir = MODELVIEW_MATRIX[1].xyz;
	vec2 su = length(dir.xy) > 0.0001 ? normalize(dir.xy) : vec2(0.,1.);
	vec2 asse = vec2(su.y,-su.x);
	vec4 centro = MODELVIEW_MATRIX[3];
	centro.xy += asse * VERTEX.x * length(MODELVIEW_MATRIX[0].xyz) + su * VERTEX.y * length(dir);
	POSITION = PROJECTION_MATRIX * centro;
}

void fragment() {
	vec2 q = UV*2.0-1.0;
	float t = dati.y;
	float seme = dati.z;
	int tipo = int(round(dati.x*8.0));
	float a = 1.0-smoothstep(0.10,1.0,dot(q,q));
	vec3 c = vec3(1.);
	if (tipo == 0) {
		c = mix(vec3(3.5,2.4,1.35), vec3(1.7,0.27,0.03), smoothstep(0.,0.75,t));
	} else if (tipo == 1) {
		c = mix(vec3(0.19,0.54,0.71),vec3(0.95,1.2,1.32),seme);
		a *= 0.8;
	} else if (tipo == 3) {
		q.x += 0.17*sin(q.y*4.+t*9.+seme*6.28);
		float bordo = dot(q,q)+0.13*sin(11.*q.x+7.*q.y+seme*18.);
		a = (1.-smoothstep(0.05,0.99,bordo))*0.77;
		c = mix(vec3(2.8,1.25,0.17),vec3(1.45,0.12,0.01),smoothstep(0.,0.54,t));
		c = mix(c,vec3(0.10,0.085,0.07),smoothstep(0.39,0.75,t));
	} else if (tipo == 2 || tipo == 4) {
		c = tipo==2 ? vec3(0.69,0.80,0.83) : vec3(0.57,0.48,0.37);
		a *= 0.28;
	} else {
		c = tipo==5 ? vec3(0.58,0.33,0.14) : (tipo==7 ? vec3(0.32,0.27,0.21) : vec3(0.57,0.84,0.98));
		a = 1.-smoothstep(0.76,1.,abs(q.x)+abs(q.y)*0.63);
	}
	ALBEDO = c;
	ALPHA = a*dati.w*(1.-smoothstep(0.52,1.,t))*smoothstep(0.25,0.9,texture(fog_map,zona).r);
}
