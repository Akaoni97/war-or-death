shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform sampler2D fumo : source_color;
uniform sampler2D fog_map : filter_linear,repeat_disable,hint_default_white;
uniform vec2 map_size;
uniform float eta=0.0;
uniform float forza;
uniform bool terra;
uniform vec2 corrente=vec2(0.67,-0.23);
uniform vec3 urto=vec3(0.0);
varying vec4 colore;
varying float tipo;
varying float seme;
varying vec2 cella;
varying vec2 origine;

float hash21(vec2 p){
	vec3 q=fract(p.xyx*vec3(0.1031,0.1030,0.0973));
	q+=dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
float rumore(vec2 p){
	vec2 i=floor(p),u=fract(p);
	u=u*u*(3.0-2.0*u);
	return mix(mix(hash21(i),hash21(i+vec2(1,0)),u.x),mix(hash21(i+vec2(0,1)),hash21(i+1.0),u.x),u.y);
}
void vertex(){
	vec4 s=INSTANCE_CUSTOM;
	seme=s.z*37.0;
	vec3 pos=MODEL_MATRIX[3].xyz;
	origine=pos.xz/map_size;
	float a=s.x*6.283185;
	vec2 d=vec2(cos(a),sin(a));
	float t=eta;
	float ritardo=max(0.0,t-urto.z);
	vec2 spinta=urto.xy*(smoothstep(0.0,0.28,ritardo)*(1.0-smoothstep(0.28,1.94,ritardo)));
	// Fiamme vive solo per poco: quelle che restano sono il fuoco vero (carte/incendio.gd), che fa danno. Dopo: brace e fumo.
	float caldo=1.0-smoothstep(terra?3.0:2.0,terra?8.0:6.5,t);
	float cenere=1.0-smoothstep(35.0,90.0,t);
	float guizzo=0.84+0.12*sin(14.1*t+seme)+0.085*sin(22.7*t+a);
	vec2 off=VERTEX.xy;
	colore=vec4(1);
	if(s.w<0.24){
		tipo=0.0;
		pos.xz+=d*s.y*0.48*forza;
		off.y+=0.425;
		off*=vec2(0.49+0.21*s.x,0.57+0.64*(1.0-s.y))*forza*caldo*guizzo;
		off.x+=off.y*0.13*sin(6.7*t+seme);
		colore.a=caldo*smoothstep(0.0,0.52,t);
	}else if(s.w<0.45){
		tipo=1.0;
		float dur=2.3+1.7*s.y;
		float u=fract(t/dur+s.x);
		float a2=seme+u*1.7;
		pos.xz+=d*(0.14+u*0.31)+(corrente+vec2(0.13*sin(t*0.88),0.11*cos(t*0.73)))*u*u+spinta*u;
		pos.y+=u*(2.5+0.8*s.y)*forza;
		off=mat2(vec2(cos(a2),sin(a2)),vec2(-sin(a2),cos(a2)))*off;
		off*=forza*(0.45+1.75*u)*(0.47+0.53*caldo);
		colore=vec4(mix(vec3(0.079,0.071,0.069),vec3(0.42,0.41,0.39),u),smoothstep(0.0,0.21,u)*(1.0-smoothstep(0.35,1.0,u))*smoothstep(0.0,1.5,t)*(0.40+0.41*caldo)*(1.0-smoothstep(28.0,69.0,t)));
	}else if(s.w<0.72){
		tipo=2.0;
		float u=fract(t*(0.45+0.51*s.z)+s.y);
		pos.xz+=d*forza*(0.18+0.35*u)+vec2(0.26*u*u,0.054*sin(t*8.0+a));
		pos.xz+=(corrente*0.25+spinta*0.74)*u;
		pos.y+=u*(1.0+s.z)*forza;
		off*=vec2(0.018,0.041)*guizzo;
		colore=vec4(2.9,0.55+0.62*s.z,0.068,sin(3.14159*u)*cenere*(0.24+0.76*caldo));
	}else{
		tipo=3.0;
		pos.xz+=d*(0.12+0.48*s.y)*forza;
		off*=vec2(0.018+0.034*s.x,0.028+0.068*s.y);
		off=mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)))*off;
		colore=vec4(1.7,0.17,0.008,cenere*guizzo*(terra?1.0:0.0));
		if(s.w>0.97){
			off=VERTEX.xy*2.35;
			colore=vec4(1.2,0.27,0.036,caldo*guizzo*(terra?0.41:0.0));
		}
		pos.xz+=off;
		off=vec2(0.0);
	}
	cella=pos.xz/map_size;
	if(colore.a<0.001) colore.a=0.0;
	POSITION=PROJECTION_MATRIX*(VIEW_MATRIX*vec4(pos,1.0)+vec4(off,0,0));
	if(colore.a<=0.0) POSITION=vec4(2,2,2,1);
}
void fragment(){
	vec2 p=UV*2.0-1.0;
	vec4 c=colore;
	if(tipo<0.5){
		float h=1.0-UV.y;
		vec2 q=vec2(p.x*2.0+seme,h*3.1-eta*4.4);
		float n=rumore(q)*0.68+rumore(q*2.32)*0.32;
		float x=p.x+(n-0.5)*(0.52+1.35*h);
		float b=0.88-abs(x)-h*1.14+(n-0.5)*1.12;
		c.rgb=mix(vec3(1.2,0.055,0.003),vec3(2.8,0.58,0.023),smoothstep(0.0,0.59,b));
		c.rgb=mix(c.rgb,vec3(3.1,2.1,0.65),smoothstep(0.57,1.08,b));
		c.a*=smoothstep(-0.15,0.26,b)*smoothstep(0.01,0.24,h-0.12*abs(x)+0.085*(n-0.5))*(1.0-smoothstep(0.72,1.0,h))*(1.0-smoothstep(0.73,1.0,abs(p.x)));
	}else if(tipo<1.5){
		c.a*=texture(fumo,UV).a;
	}else{
		c.a*=pow(max(0.0,1.0-dot(p,p)),2.0);
	}
	ALBEDO=c.rgb;
	ALPHA=c.a*smoothstep(0.15,0.85,min(texture(fog_map,origine).r,texture(fog_map,cella).r));
}
