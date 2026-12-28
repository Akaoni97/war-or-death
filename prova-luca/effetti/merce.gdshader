shader_type spatial;
render_mode cull_disabled, depth_draw_never, blend_mix;
uniform sampler2D nebbia : filter_linear, repeat_disable, hint_default_black;
uniform vec2 dimensione;
uniform bool brina;
varying vec4 dati;
varying vec2 mappa;

void vertex() {
	dati = INSTANCE_CUSTOM;
	mappa = MODEL_MATRIX[3].xz / dimensione;
	if (brina) {
		float lato = length(MODEL_MATRIX[0].xyz);
		MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0]*lato, INV_VIEW_MATRIX[1]*lato, INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
		NORMAL = vec3(0.,0.,1.);
	}
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float vista = smoothstep(0.35,0.86,texture(nebbia,mappa).r);
	float fase = dati.y * 6.28318;
	float a = atan(p.y,p.x+0.0001);
	float r = length(p);
	if (brina) {
		float n = sin(p.x*7.0+fase)*cos(p.y*6.0+fase)*0.12 + sin(a*5.0+fase)*0.055;
		ALBEDO = vec3(0.52,0.77,0.89);
		EMISSION = vec3(0.19,0.25,0.32);
		ALPHA = vista * dati.x * (1.0-smoothstep(0.0,0.95,r+n));
	} else {
		float bordo = r + sin(5.0*a+fase)*0.085 + cos(9.0*a-fase)*0.046 + sin(17.0*a)*0.025;
		float gocce = min(length(p-vec2(0.78,0.5))-0.07,length(p+vec2(0.66,0.61))-0.045);
		float sagoma = min(bordo-0.71,gocce);
		float onda = sin(32.0*r - dati.x*21.0)*(1.0-dati.x);
		ALBEDO = mix(vec3(0.31,0.072,0.012),vec3(0.085,0.21,0.24),dati.z);
		ROUGHNESS = 0.13 + 0.06*onda;
		SPECULAR = 0.92;
		EMISSION = vec3(0.05,0.07,0.075)*(1.0-smoothstep(0.0,0.045,abs(sagoma))) + vec3(0.012)*(1.0+onda*0.45);
		ALPHA = vista * (1.0-smoothstep(-0.02,0.015,sagoma)) * (0.73-0.16*dati.z);
	}
}
