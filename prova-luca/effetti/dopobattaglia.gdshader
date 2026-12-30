shader_type spatial;
render_mode cull_disabled, depth_draw_never;
uniform sampler2D fog_map : filter_linear, repeat_disable, hint_default_white;
uniform vec2 misura = vec2(24.,18.);
uniform float ora;
uniform int occhio = 1;
varying flat vec4 param;
varying vec3 mondo;
void vertex(){
	param = INSTANCE_CUSTOM;
	mondo = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
}
void fragment(){
	if ((int(param.y+.5) & occhio)==0 || ora<param.z) discard;
	float vis = smoothstep(.5,.94,texture(fog_map,mondo.xz/misura).r);
	vec2 p = UV*2.-1.;
	float a = COLOR.a*vis;
	if (param.x < 3.) {
		float grana = fract(sin(dot(floor(UV*vec2(42.,86.)),vec2(32.51,5.21))+param.w)*401.33);
		if(param.x < 2.){
			p.x *= param.x<.5 ? 1. : -1.;
			float punta = length((p-vec2(.02,-.35))/vec2(.96,.64));
			float tallone = length((p-vec2(-.07,.62))/vec2(.83,.37));
			float r = min(punta,tallone);
			float righe = abs(fract(5.*p.y-.34*abs(p.x))-.5);
			float suola = 1.-smoothstep(.88,1.,r+.12*grana);
			a *= suola*(.28+.72*smoothstep(.10,.19,righe))*(.50+.50*grana);
		}else{
			a *= (1.-smoothstep(.32,1.,abs(p.y)))*pow(abs(sin(p.x*11.)),4.)*grana;
		}
	}else if(param.x<3.5){
		a *= 1.-smoothstep(.12,1.,length(p));
	}else if(param.x<4.5){
		EMISSION = COLOR.rgb * max(0.,COLOR.r-.19)*3.;
	}
	ALBEDO = COLOR.rgb;
	ROUGHNESS = .91;
	ALPHA = a;
}
