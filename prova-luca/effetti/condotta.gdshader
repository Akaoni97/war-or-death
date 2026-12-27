shader_type spatial;
render_mode cull_disabled;
uniform sampler2D fog_map : filter_linear,repeat_disable,hint_default_white;
uniform bool buco=false;
varying vec2 cella;
varying vec3 locale;
void vertex(){
	cella=(MODEL_MATRIX*vec4(VERTEX,1.)).xz/vec2(24.,18.);
	locale=VERTEX;
}
void fragment(){
	float f=texture(fog_map,cella).r;
	if(f<.18)discard;
	float grana=fract(sin(dot(floor(locale*180.),vec3(13.71,7.653,14.22)))*143.64);
	ALBEDO=(buco?vec3(.008):COLOR.rgb)*(.73+.34*grana)*smoothstep(.15,.83,f);
	ROUGHNESS=.42+.31*grana;
	METALLIC=.37;
}
