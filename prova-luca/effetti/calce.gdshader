shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform sampler2D fumo : source_color;
uniform sampler2D fog_map : filter_linear, repeat_disable, hint_default_white;
uniform vec3 asse;
uniform bool forte;
uniform float eta;
varying vec4 tinta;
varying vec2 cella;
void vertex(){
	vec4 s=INSTANCE_CUSTOM;
	bool fine=s.w<0.24;
	float attesa=s.z<0.32?s.z*2.15:(s.z<0.81?1.14+(s.z-0.32)*1.32:1.88+(s.z-0.81)*2.1);
	float t=max(0.0,eta-attesa);
	float h=fine?t*(0.6+s.x)+t*t*0.95:t*(0.22+s.x)+4.8*t*t;
	vec3 p=MODEL_MATRIX[3].xyz+asse*((s.x-0.5)*(forte?1.12:0.72)+t*(s.y-0.5)*0.49);
	p+=cross(asse,vec3(0.,1.,0.))*(s.y-0.5)*(0.52+t*0.33);
	p.y-=min(2.42,h);
	float op=smoothstep(0.,0.06,t)*(1.-smoothstep(1.91,2.46,h));
	vec2 q=VERTEX.xy;
	float ang=s.y*6.28+t*(s.z-0.5)*(fine?2.:14.);
	q=mat2(vec2(cos(ang),sin(ang)),vec2(-sin(ang),cos(ang)))*q;
	q*=fine?vec2(0.14+0.52*t,0.22+0.82*t):vec2(.011+.018*s.x,.023+.047*s.y);
	tinta=vec4(mix(vec3(.32,.276,.23),vec3(.88,.81,.70),s.y),op*(fine?.36:.96));
	cella=p.xz/vec2(24.,18.);
	POSITION=PROJECTION_MATRIX*(VIEW_MATRIX*vec4(p,1.)+vec4(q,0.,0.));
}
void fragment(){
	ALBEDO=tinta.rgb;
	ALPHA=tinta.a*texture(fumo,UV).a*smoothstep(.23,.85,texture(fog_map,cella).r);
}
