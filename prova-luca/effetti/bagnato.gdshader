shader_type spatial;
render_mode cull_disabled,depth_draw_never;
uniform sampler2D fog_map : filter_linear,repeat_disable,hint_default_white;
uniform float eta;
uniform float portata;
uniform vec3 origine;
uniform float iniziale;
varying vec2 locale;
varying vec2 cella;
void vertex(){
	locale=VERTEX.xz+vec2(0.,.62);
	cella=(MODEL_MATRIX*vec4(VERTEX,1.)).xz/vec2(24.,18.);
}
float rumore(vec2 v){
	vec2 i=floor(v);
	vec2 t=fract(v);
	t=t*t*(3.-2.*t);
	vec4 r=fract(sin(dot(i,vec2(18.14,73.64))+vec4(0.,18.14,73.64,91.78))*3764.7);
	return mix(mix(r.x,r.y,t.x),mix(r.z,r.w,t.x),t.y);
}
void fragment(){
	float f=smoothstep(.15,.85,min(texture(fog_map,cella).r,texture(fog_map,origine.xz/vec2(24.,18.)).r));
	float t=max(0.,eta-.35);
	float zona=mix(iniziale,1.,smoothstep(0.,5.8,t));
	float d=portata*(.055+.945*(1.-smoothstep(3.,10.4,eta)));
	vec2 onda=locale-vec2(0.,d);
	float lung=length(onda);
	vec2 v=locale-vec2(0.,mix(portata,.52*portata,zona));
	float g=rumore(locale*13.)*.27+rumore(locale*39.)*.08;
	float bordo=length(v/vec2(.08+.33*zona,.09+portata*.47*zona+.21*zona))+g;
	float a=(1.-smoothstep(.94,1.,bordo))*smoothstep(-.075,.035,locale.y);
	float anelli=sin(lung*101.-eta*15.)*exp(-lung*8.)*(1.-smoothstep(6.5,10.7,eta));
	NORMAL=normalize(NORMAL+vec3(.13*anelli,.02*g,.075*anelli));
	ROUGHNESS=.12+.21*g;
	float riflesso=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
	EMISSION=vec3(.32,.44,.53)*riflesso*(.8+g)+vec3(.14,.19,.22)*max(0.,anelli);
	SPECULAR=.64;
	ALBEDO=vec3(.042,.073,.093)+.044*g+.18*max(0.,anelli);
	ALPHA=f*a*(iniziale>0.?1.:smoothstep(0.,.16,t))*.48;
}
