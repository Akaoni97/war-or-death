shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform sampler2D fumo : filter_linear, repeat_disable;
uniform float tempo = 0.0;
uniform float seme = 0.0;
varying vec2 piano;
varying float nube;
void vertex(){
	piano=VERTEX.xz;
	nube=0.0;
	if (UV.y>1.5) {
		float d=length(piano);
		float k=fract(sin(dot(piano,vec2(17.129,9.546))+seme)*943.4);
		float t=max(0.0,tempo-0.054*k);
		float avance=2.58*(1.0-exp(-t*7.1));
		float contacto=smoothstep(d-0.2,d+0.12,avance);
		float h=(0.12+0.46*k+0.26*contacto)*smoothstep(0.0,0.55,t);
		vec3 centro=vec3(piano.x/d,0.0,piano.y/d)*min(d,avance*(0.78+0.21*k));
		centro.y=h;
		float tam=(0.47+0.67*k)*smoothstep(0.0,0.31,t)*(1.0+0.32*contacto);
		vec2 uv=UV-vec2(0.5,2.5);
		// I veli guardano chi gioca: di taglio si vedrebbero come lame.
		VERTEX=centro+INV_VIEW_MATRIX[0].xyz*uv.x*tam;
		VERTEX.y+=uv.y*tam*0.76;
		nube=(0.27+0.43*k+0.2*contacto)*smoothstep(0.02,0.18,t);
	}
}
void fragment(){
	if(UV.y>1.5){
		vec2 uv=UV-vec2(0.,2.);
		float f=texture(fumo,uv).a;
		ALBEDO=mix(vec3(0.34,0.285,0.24),vec3(0.79,0.685,0.56),uv.y);
		ALPHA=f*nube*(1.0-smoothstep(0.33,0.82,tempo));
	}else{
	float r=length(piano);
	vec2 dir=piano/max(0.001,r);
	float fronte=2.61*(1.0-exp(-tempo*7.6));
	vec2 rot=vec2(cos(seme*6.28),sin(seme*6.28));
	vec2 v=vec2(dot(dir,rot),dot(dir,vec2(-rot.y,rot.x)));
	float grana=texture(fumo,0.5+v*(0.21+0.06*r-0.15*tempo)).a;
	float n=texture(fumo,0.5+v.yx*(0.35-0.12*r+0.09*tempo)).a;
	float onda=fronte-r+(grana-0.5)*0.18;
	float lama=1.0-smoothstep(0.0,0.085+tempo*0.16,abs(onda));
	float polvere=smoothstep(-0.15,0.18,onda)*(1.0-smoothstep(0.19,1.18,onda));
	float bordo=smoothstep(0.66,1.0,UV.y)*smoothstep(-0.12,0.1,onda);
	float densita=clamp(0.21+grana*1.35+n*0.55,0.0,1.0);
	float impulso=lama*(1.0-smoothstep(0.04,0.39,tempo));
	vec3 cenere=mix(vec3(0.37,0.32,0.265),vec3(0.64,0.55,0.43),n);
	ALBEDO=mix(cenere,vec3(1.0,0.79,0.52),impulso*0.84);
	ALPHA=clamp((0.55*impulso+0.52*polvere+0.49*bordo)*densita,0.0,0.86)*(1.0-smoothstep(0.27,0.84,tempo))*smoothstep(0.04,0.28,r)*COLOR.a;
	}
}
