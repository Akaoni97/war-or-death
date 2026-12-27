shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never,shadows_disabled;
uniform sampler2D fog_map : filter_linear,repeat_disable,hint_default_white;
uniform sampler2D fumo : source_color;
uniform vec2 map_size;
uniform float eta=0.0;
uniform bool tubo=false;
uniform vec3 verso;
varying vec4 tinta;
varying vec2 iniziale;
varying vec2 cella;

void vertex(){
	vec4 s=INSTANCE_CUSTOM;
	vec3 pos=MODEL_MATRIX[3].xyz;
	iniziale=pos.xz/map_size;
	vec2 off=VERTEX.xy;
	vec3 lato=cross(verso,vec3(0,1,0));
	if(tubo){
		float u=fract(eta*0.68+s.x);
		float pressione=1.0-smoothstep(3.0,11.0,eta);
		float ang=s.y*6.28+u*1.95;
		pos+=verso*pressione*(1.0-exp(-3.2*u))*0.79+lato*(s.z-0.5)*u*0.66;
		pos.y+=u*u*1.1+0.12*u*sin(ang);
		off=mat2(vec2(cos(ang),sin(ang)),vec2(-sin(ang),cos(ang)))*off;
		off*=0.09+u*(0.6+s.z*0.44);
		tinta=vec4(0.68,0.83,0.91,pressione*0.55*(1.0-smoothstep(0.24,1.0,u))*smoothstep(0.0,0.13,eta));
	}else{
		float t=eta-s.x*0.16-(s.w>0.63?0.48:0.0);
		vec3 v=verso*(0.46+1.7*s.y)+lato*(s.x-0.5)*3.1+vec3(0,3.8*s.z-0.48,0);
		pos+=v*t-vec3(0,5.6*t*t,0);
		vec2 asse=(VIEW_MATRIX*vec4(v-vec3(0,11.2*t,0),0)).xy;
		float len=length(asse);
		asse/=max(len,0.001);
		off=asse*off.y*(0.035+len*0.042)+vec2(-asse.y,asse.x)*off.x*(0.009+0.015*s.z);
		tinta=vec4(mix(vec3(0.57,1.64,3.7),vec3(2.4,0.72,0.1),smoothstep(0.02,0.23,t)),1.0-smoothstep(0.19,0.65,t));
		if(t<0.0 || pos.y<0.015)tinta.a=0.0;
		if(s.w<0.05){
			pos=MODEL_MATRIX[3].xyz;
			float k=eta-(s.w<0.01?0.0:0.48);
			off=VERTEX.xy*0.64;
			tinta=vec4(0.28,1.2,2.7,k<0.0?0.0:0.84*(1.0-smoothstep(0.0,0.23,k)));
		}
	}
	cella=pos.xz/map_size;
	POSITION=PROJECTION_MATRIX*(VIEW_MATRIX*vec4(pos,1.0)+vec4(off,0,0));
	if(tinta.a<=0.0) POSITION=vec4(2,2,2,1);
}
void fragment(){
	vec2 p=UV*2.0-1.0;
	float a=tubo?texture(fumo,UV).a:pow(max(0.0,1.0-dot(p,p)),2.0);
	ALBEDO=tinta.rgb;
	ALPHA=a*tinta.a*smoothstep(0.15,0.85,min(texture(fog_map,iniziale).r,texture(fog_map,cella).r));
}
