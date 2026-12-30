shader_type spatial;
render_mode cull_disabled;
uniform sampler2D nebbia : filter_linear, repeat_disable, hint_default_black;
uniform vec2 dimensione;
uniform int tipo;
varying vec2 cella;
void vertex(){
	cella = MODEL_MATRIX[3].xz / dimensione;
}
void fragment(){
	if (texture(nebbia,cella).r < 0.5) discard;
	vec3 c = COLOR.rgb;
	if(tipo==1){
		float bordo = smoothstep(.74,.82,length(UV-.5)*2.);
		c *= .72 + .28*bordo;
		METALLIC = .8;
	}
	if(tipo==2){
		float riga = step(.35,fract(UV.y*14.)) * step(.14,UV.x) * step(UV.x,.78);
		c *= 1.-.53*riga;
	}
	ALBEDO=c;
	ROUGHNESS=tipo==1 ? .26 : .64;
}
