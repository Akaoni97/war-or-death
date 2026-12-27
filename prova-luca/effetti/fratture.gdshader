shader_type spatial;
render_mode cull_disabled, shadows_disabled;
uniform sampler2D fog_map : filter_linear, repeat_disable, hint_default_white;
uniform vec2 map_size = vec2(24.0, 18.0);
varying vec3 mondo;
varying vec2 muratura;
void vertex() {
	muratura = VERTEX.xy;
	mondo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
float granello(vec3 p){
	p=fract(p*0.1031);
	p+=dot(p,p.yzx+33.33);
	return fract((p.x+p.y)*p.z);
}
float grana_cotto(vec3 p){
	vec3 i=floor(p);
	vec3 u=fract(p);
	u=u*u*(3.0-2.0*u);
	vec3 o=vec3(0,1,0);
	return mix(mix(mix(granello(i),granello(i+o.yxx),u.x),mix(granello(i+o),granello(i+o.yyx),u.x),u.y),
		mix(mix(granello(i+o.xxy),granello(i+o.yxy),u.x),mix(granello(i+o.xyy),granello(i+1.0),u.x),u.y),u.z);
}
void fragment() {
	float luce = smoothstep(0.15, 0.85, texture(fog_map, mondo.xz / map_size).r);
	ALBEDO = COLOR.rgb;
	// Le coordinate mondo tengono la grana continua sulle coste e sulle due facce.
	float px=max(length(dFdx(mondo)),length(dFdy(mondo)));
	float vicino=1.0-smoothstep(0.003,0.014,px);
	if(UV.x>0.5){
		float nube=grana_cotto(mondo*vec3(26.0,61.0,26.0));
		float sabbia=mix(grana_cotto(mondo*174.0),granello(floor(mondo*491.0)),0.39*vicino);
		float pori=smoothstep(0.71,0.85,sabbia)*vicino;
		if(UV.x>2.5){
			vec3 cotto=mix(vec3(0.175,0.092,0.059),vec3(0.384,0.204,0.127),UV.y);
			float calce=smoothstep(0.64,0.92,nube)*0.46;
			ALBEDO*=mix(cotto,vec3(0.38,0.33,0.28),calce);
			if(UV.x>3.5){
				float quota=fract((mondo.y+0.002)*12.5);
				float giunto=1.0-smoothstep(0.026,0.072,min(quota,1.0-quota));
				ALBEDO=mix(ALBEDO,vec3(0.21,0.19,0.154),giunto*vicino);
			}
		}
		ALBEDO*=0.71+0.46*nube+vicino*0.51*(sabbia-0.5)-0.30*pori;
	}
	// Fuori dalla vista scuro e freddo come i muri interi (arch.gdshader).
	vec3 ombra = mix(vec3(dot(ALBEDO, vec3(0.3, 0.59, 0.11))), ALBEDO, 0.35) * vec3(0.125, 0.145, 0.185);
	ALBEDO = mix(ombra, ALBEDO, luce);
	METALLIC = COLOR.a;
	SPECULAR = 0.4 * mix(0.15, 1.0, luce);
	ROUGHNESS = mix(0.94, 0.34, COLOR.a);
}
