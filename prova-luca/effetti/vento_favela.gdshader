shader_type spatial;
render_mode cull_disabled;
uniform bool attivo;
uniform float tempo;
uniform vec4 onde[4];
uniform int rotte;
uniform sampler2D nebbia : filter_linear, repeat_disable;
uniform vec2 misura;
varying vec2 mappa;
varying float tipo;
void vertex(){
	vec3 p = VERTEX;
	mappa = p.xz / misura;
	tipo = round(UV2.x);
	if(tipo >= 2.0 && (rotte & (1 << max(0,int(tipo)-2))) != 0){
		VERTEX = vec3(0.0);
	} else if(attivo){
		vec3 impulso = vec3(0.0);
		for(int i=0;i<4;i++){
			float eta = tempo-onde[i].w;
			if(eta<1.6){
				vec3 r = p-onde[i].xyz;
				float d = length(r);
				float t = eta-d*0.065;
				if(t>0.0 && d<4.2){
					float forza = exp(-3.7*t)*(1.0-smoothstep(0.6,4.2,d));
					impulso += r/max(0.1,d)*forza*sin(t*(tipo>1.5?45.0:13.0));
				}
			}
		}
		if(tipo>1.5){
			VERTEX.y += 0.06*impulso.y*(0.25+sin(UV.y*3.14159));
		}else{
			float fase = dot(p.xz,vec2(1.7,0.93))-tempo*2.35;
			float vento = 0.56*sin(fase)+0.29*sin(0.54*fase+tempo*0.28)+0.15*sin(fase*2.1);
			VERTEX += UV2.y*(vec3(0.036,0.009,0.021)*vento+0.065*impulso);
			if(abs(tipo)>0.5){
				float piega = sin(fase*2.6+UV.y*4.0+UV.x*5.0);
				float corsa = UV.y*UV.y*(0.078*vento+0.021*piega);
				VERTEX += NORMAL*corsa+UV.y*(vec3(0.0,abs(corsa)*0.38,0.0)+impulso*0.14);
				NORMAL = normalize(NORMAL+vec3(0.0,4.0*corsa,0.0));
			}
		}
	}
}
void fragment(){
	float luce = texture(nebbia,mappa).r;
	vec3 c = COLOR.rgb;
	if(!OUTPUT_IS_SRGB){ c = pow(c,vec3(2.2)); }
	if(tipo>1.5){
		float bordo = smoothstep(0.43,0.50,abs(UV.y-0.5));
		c = mix(c,vec3(0.19,0.055,0.017),bordo*0.53);
		METALLIC = 0.38;
		ROUGHNESS = 0.54+bordo*0.35;
	}else{
		if(abs(tipo)>0.5){
			if(tipo<0.0){
				float collo = length((UV-vec2(0.5,0.0))*vec2(1.0,1.4));
				float orlo = max(1.0-smoothstep(0.13,0.15,collo),step(0.915,UV.x)*step(UV.y,0.42));
				orlo = max(orlo,step(UV.x,0.085)*step(UV.y,0.42));
				c = mix(c,vec3(0.85,0.77,0.56),orlo*0.78);
				c *= smoothstep(0.07,0.10,collo);
			}else if(UV.y>0.78 && UV.y<0.84){ c = mix(c,vec3(0.84),0.38); }
			c *= 0.95+0.05*sin(UV.x*14.0+UV.y*2.5);
			c *= 1.0-0.24*smoothstep(0.93,0.97,UV.y);
		}
		ROUGHNESS = 0.94;
	}
	ALBEDO = c*mix(0.22,1.0,luce);
}
