shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never,shadows_disabled;
uniform sampler2D fog_map : filter_linear,repeat_disable,hint_default_white;
uniform sampler2D fumo : source_color;
uniform bool vapore;
uniform vec3 via;
uniform float portata;
uniform float eta;
varying vec4 tinta;
varying vec4 cella;
void vertex(){
	vec4 s=INSTANCE_CUSTOM;
	vec3 p=MODEL_MATRIX[3].xyz;
	cella.xy=p.xz/vec2(24.,18.);
	vec3 lato=cross(vec3(0.,1.,0.),via);
	vec2 q=VERTEX.xy;
	float forza=1.-smoothstep(3.,10.4,eta);
	float fade=1.-smoothstep(8.7,10.95,eta);
	if(vapore){
		float u=fract(eta*.75+s.w);
		float a=s.x*6.28+u*(s.y-.5)*3.;
		p+=via*portata*forza*(1.-exp(-5.*u))+lato*(s.z-.5)*u*.84;
		p.y+=u*u*1.35+.32*u*(s.x-.36);
		q=mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)))*q;
		q*=.046+u*(.54+s.z*.4);
		tinta=vec4(.8,.87,.93,.139*fade*(1.-smoothstep(.15,1.,u))*smoothstep(0.,.12,eta-u*1.33));
	}else{
		bool spruzzo=s.w>.66;
		float u=fract(eta*(spruzzo?3.8:2.55)+s.w*1.51515);
		float gittata=portata*(.055+.945*forza)*(1.+.035*sin(eta*13.));
		float d=gittata*(1.+(s.y-.5)*.11);
		float r=(s.z-.5)*.15;
		if(spruzzo){
			p+=via*(d+u*(s.x-.5)*.4)+lato*(r+u*(s.z-.5)*.44);
			p.y=.012+u*(1.-u)*(.09+.46*s.y)*forza;
			q*=vec2(.007+.012*s.x,.016+.016*s.z);
			tinta=vec4(.78,.89,.98,(1.-u)*fade*forza*smoothstep(.35,.47,eta));
		}else{
			vec3 v=via*d+lato*r*u;
			float h=p.y-.012;
			p+=v*u;
			p.y+=.42*u*(1.-u)*forza-h*u*u;
			v.y=.42*(1.-2.*u)*forza-2.*h*u;
			vec2 asse=(VIEW_MATRIX*vec4(v,0.)).xy;
			vec2 tang=asse/max(.001,length(asse));
			q=asse*q.y*.082+vec2(-tang.y,tang.x)*q.x*(.013+.018*s.x);
			tinta=vec4(mix(vec3(.32,.54,.67),vec3(.9,.95,1.),s.x),(.29+.19*s.y)*fade*smoothstep(0.,.035,eta-u*.39));
			if(s.y>forza+.09)tinta.a=0.;
		}
	}
	cella.zw=p.xz/vec2(24.,18.);
	POSITION=PROJECTION_MATRIX*(VIEW_MATRIX*vec4(p,1.)+vec4(q,0.,0.));
}
void fragment(){
	vec2 d=UV*2.-1.;
	float a=vapore?texture(fumo,UV).a:1.-smoothstep(.05,1.,dot(d,d));
	ALBEDO=tinta.rgb;
	ALPHA=a*tinta.a*smoothstep(.15,.85,min(texture(fog_map,cella.xy).r,texture(fog_map,cella.zw).r));
}
