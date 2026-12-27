shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never,shadows_disabled;
uniform sampler2D fog_map : filter_linear,repeat_disable,hint_default_white;
uniform sampler2D fumo : source_color;
uniform vec2 map_size;
uniform vec2 corrente;
uniform float chiuso;
uniform float eta;
varying vec4 tinta;
varying vec2 origine;
varying vec2 luogo;
varying float fiocco;

void vertex(){
	vec4 s=INSTANCE_CUSTOM;
	float a=s.x*6.283185;
	vec2 d=vec2(cos(a),sin(a));
	vec3 pos=MODEL_MATRIX[3].xyz;
	origine=pos.xz/map_size;
	vec2 off=VERTEX.xy;
	float limite=s.y*3.2;
	float t=eta;
	float fase=s.z*6.28;
	float vento=dot(d,corrente);
	float estensione=limite*(0.62+0.2*s.z+0.18*vento);
	float vita=10.4+3.6*chiuso;
	fiocco=0.0;
	if(s.w<0.12){
		// Fronte basso e diseguale che si arresta contro i muri.
		float r=1.0-exp(-3.8*t);
		pos.xz+=d*estensione*r;
		pos.y+=0.08+0.15*r+0.23*t*s.z;
		off*=min(limite,0.28+1.23*r+0.46*s.z);
		off.y*=0.43+0.18*s.z;
		tinta=vec4(mix(vec3(0.38,0.31,0.22),vec3(0.65,0.55,0.41),s.z),0.64*smoothstep(0.02,0.23,t)*(1.0-smoothstep(0.29,3.8,t)));
	}else if(s.w<0.38){
		// La sospensione rimane più a lungo negli angoli chiusi.
		float u=clamp(t/vita,0.0,1.0);
		float r=0.15+0.64*(1.0-exp(-t))+0.14*sin(fase+2.6*u);
		pos.xz+=d*estensione*r;
		pos.y+=0.18+0.82*s.z+u*(0.78+0.55*chiuso);
		float ang=0.31*sin(fase+t*0.41);
		off=mat2(vec2(cos(ang),sin(ang)),vec2(-sin(ang),cos(ang)))*off;
		off*=vec2(1.0,0.59)*min(limite*1.25,1.1+s.z+1.38*u);
		tinta=vec4(mix(vec3(0.25,0.25,0.26),vec3(0.51,0.46,0.38),s.z),(0.22+chiuso*0.15)*smoothstep(0.22,1.9,t)*(1.0-smoothstep(0.17,1.0,u)));
	}else{
		fiocco=1.0;
		float u=clamp(t/(5.2+7.5*s.z),0.0,1.0);
		float r=clamp(0.13+0.75*(1.0-exp(-t*1.9))+0.12*sin(t+fase),0.0,1.0);
		pos.xz+=d*estensione*r;
		pos.y+=0.036+(0.53+1.61*s.z)*(1.0-exp(-3.0*t))*(1.0-u)+0.06*sin(fase+t*2.7)*(1.0-u);
		off*=vec2(0.019+0.016*s.z,0.034)*(0.71+0.29*cos(5.3*t+fase));
		tinta=vec4(mix(vec3(0.83,0.69,0.47),vec3(0.36,0.32,0.29),u),smoothstep(0.09,0.61,t)*(1.0-smoothstep(0.61,1.0,u)));
	}
	luogo=pos.xz/map_size;
	POSITION=PROJECTION_MATRIX*(VIEW_MATRIX*vec4(pos,1.0)+vec4(off,0,0));
	if(tinta.a<0.004 || limite<0.12) POSITION=vec4(2,2,2,1);
}
void fragment(){
	vec2 p=UV*2.0-1.0;
	float opacita=fiocco>0.5?1.0-smoothstep(0.08,1.0,dot(p,p)):texture(fumo,UV).a;
	ALBEDO=tinta.rgb;
	ALPHA=tinta.a*opacita*smoothstep(0.15,0.85,min(texture(fog_map,origine).r,texture(fog_map,luogo).r));
}
