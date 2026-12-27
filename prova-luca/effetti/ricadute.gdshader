shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform sampler2D fumo : source_color;
uniform sampler2D fog_map : filter_linear, repeat_disable, hint_default_white;
uniform vec2 dimensione;
uniform float eta;
uniform bool onda;
uniform float peso;
varying vec4 colore;
varying vec2 cella;

void vertex(){
	vec4 s=INSTANCE_CUSTOM;
	vec3 p=MODEL_MATRIX[3].xyz;
	vec2 q=VERTEX.xy;
	float t=eta-s.z*(onda?0.095:0.21);
	float u=clamp(t/(0.76+0.58*s.w),0.0,1.0);
	vec3 via=vec3(s.x,0.0,s.y);
	float r=length(via);
	bool granello=s.w<0.39;
	vec3 calce=mix(vec3(0.26,0.202,0.15),vec3(0.67,0.608,0.49),s.z);
	if(onda){
		p+=via*(1.0-pow(1.0-u,4.0));
		p.y+=0.012+u*(0.068+0.22*s.w);
	}else{
		p+=via*(1.0-pow(1.0-u,2.0));
		p.y+=u*(0.18*s.w-0.085);
	}
	float a=s.z*6.28+u*(s.w-0.5)*2.8;
	q=mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)))*q;
	if(granello){
		p.y+=u*(0.95+1.4*s.z)-3.4*u*u;
		q*=vec2(0.006+0.009*s.z,0.016+0.012*s.z);
		colore=vec4(calce,0.87*(1.0-smoothstep(0.15,0.50,u)));
	}else{
		q*=(onda?0.22+0.48*u:0.105+0.40*u)*(0.55+s.w)*peso;
		colore=vec4(calce,(onda?0.31:0.54)*smoothstep(0.0,0.065,u)*(1.0-smoothstep(0.13,1.0,u)));
	}
	if(t<0.0 || (onda && r<0.05)) colore.a=0.0;
	cella=p.xz/dimensione;
	POSITION=PROJECTION_MATRIX*(VIEW_MATRIX*vec4(p,1.0)+vec4(q,0.0,0.0));
}
void fragment(){
	ALBEDO=colore.rgb;
	ALPHA=colore.a*texture(fumo,UV).a*smoothstep(0.23,0.85,texture(fog_map,cella).r);
}
