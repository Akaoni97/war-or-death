shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform sampler2D fumo : source_color;
uniform sampler2D fog_map : filter_linear, repeat_disable, hint_default_white;
uniform vec2 map_size;
uniform float eta = 0.0;
uniform float peso;
uniform vec3 norma;
uniform int tipo;
varying vec4 tinta;
varying vec2 centro;
varying float scia;

void vertex(){
	vec4 s=INSTANCE_CUSTOM;
	float a=s.x*6.283185;
	vec3 d=vec3(cos(a),0.0,sin(a));
	bool fuoco=tipo==3;
	bool brace=(fuoco && s.w<0.7)||(tipo==2 && s.w<0.88);
	float t=eta-s.z*s.z*(fuoco?0.31:0.12);
	float vita=brace?0.32+s.y*0.68:0.67+0.65*s.y;
	float u=clamp(t/vita,0.0,1.0);
	float k=0.58+0.55*peso;
	vec3 origine=MODEL_MATRIX[3].xyz;
	vec3 pos=origine;
	vec2 off=VERTEX.xy;
	scia=brace?1.0:0.0;
	if(brace){
		vec3 v=(fuoco?d*(0.6+3.1*s.z):norma*2.7+d*1.6)+vec3(0,0.9+s.y*(fuoco?5.3:3.3),0);
		v*=k;
		pos+=v*t+vec3(0,-5.7*t*t,0);
		vec2 asse=(VIEW_MATRIX*vec4(v-vec3(0,11.4*t,0),0)).xy;
		float len=length(asse);
		asse/=max(len,0.001);
		off=asse*off.y*(0.05+len*0.045)+vec2(-asse.y,asse.x)*off.x*(0.014+0.016*s.z);
		tinta=vec4(mix(vec3(4.0,2.1,0.6),vec3(1.7,0.22,0.02),u),1.0-smoothstep(0.35,1.0,u));
	}else{
		vec3 v=fuoco?d*(0.6+2.9*s.z):norma*1.7+d*0.92;
		pos+=k*v*(1.0-exp(-4.3*max(t,0.0)))*0.43;
		pos.y+=max(t,0.0)*(fuoco?1.1+s.y:0.32+s.y*0.37);
		off=mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)))*off;
		off*=k*(fuoco?1.6:0.92)*(0.18+sqrt(u))*(0.52+s.z);
		vec3 base=tipo==1?vec3(0.53,0.31,0.14):vec3(0.51,0.46,0.39);
		if(fuoco){
			base=mix(vec3(3.2,1.6,0.39),vec3(1.7,0.24,0.023),smoothstep(0.0,0.22,u));
			base=mix(base,vec3(0.075,0.058,0.053),smoothstep(0.12,0.41,u));
		}
		tinta=vec4(base*(0.64+0.51*s.x),(fuoco?0.95:0.61)*(1.0-smoothstep(0.08,1.0,u)));
	}
	if(t<0.0 || pos.y<0.015) tinta.a=0.0;
	centro=origine.xz/map_size;
	POSITION=PROJECTION_MATRIX*(VIEW_MATRIX*vec4(pos,1.0)+vec4(off,0,0));
}
void fragment(){
	vec2 p=UV*2.0-1.0;
	float maschera=scia>0.5?1.0-smoothstep(0.1,1.0,dot(p,p)):texture(fumo,UV).a;
	ALBEDO=tinta.rgb;
	ALPHA=tinta.a*maschera*smoothstep(0.15,0.85,texture(fog_map,centro).r);
}
