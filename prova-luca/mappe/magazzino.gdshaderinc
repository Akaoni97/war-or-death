// Canali lineari. Le due mappe di dati sono caricate solo dal Magazzino.
uniform bool deposito = false;
uniform sampler2D tracce : filter_linear_mipmap, repeat_disable;
uniform sampler2D grana : filter_linear_mipmap, repeat_enable;

void cemento(inout vec3 c, inout float r, inout float m, inout vec3 pendio,
		vec2 p, int zona, float n, float g, float px) {
	vec3 d=texture(tracce,p/vec2(24.0,18.0)).rgb;
	vec3 pori=texture(grana,p*0.49).rgb;
	float fine=pori.b-0.5;
	float usura=d.r-0.62745;
	float rilievo=0.48;
	if(zona==0){
		// Piazzale: asfalto aggregato, giunti rattoppati e zone bagnate.
		c=c*1.12+vec3(0.026,0.027,0.029)*(0.7+g);
		float bordo=min(abs(p.x-6.65),abs(p.y-14.34));
		c*=1.0-0.23*(1.0-smoothstep(0.012,0.048,bordo))*smoothstep(0.21,0.43,n);
		rilievo=0.82;
	}else if(zona==1){
		// Calcestruzzo levigato, bordi delle lastre e riprese di getto.
		vec2 f=fract((p-vec2(7.0,3.0))/vec2(3.0,2.5));
		vec2 dist=min(f,1.0-f)*vec2(3.0,2.5);
		float giunto=min(dist.x,dist.y);
		float id=h21(floor((p-vec2(7.0,3.0))/vec2(3.0,2.5)));
		c=mix(vec3(0.174,0.183,0.187),vec3(0.31,0.299,0.26),n)*(0.90+0.16*id);
		c*=0.88+0.25*g;
		c*=0.98-0.21*smoothstep(0.57,0.76,fbm(p*0.8+50.0));
		float linea=1.0-smoothstep(0.004,0.012+px*0.45,giunto);
		c*=1.0-0.54*linea+0.12*(1.0-smoothstep(0.02,0.035+px,giunto));
		float lato=min(min(p.x-7.0,17.0-p.x),min(p.y-3.0,14.0-p.y));
		c*=mix(0.68,1.0,smoothstep(0.0,0.33,lato+fine*0.14));
		r=0.63+0.13*n+linea*0.17;
	}else{
		vec2 f=fract(p*2.0);
		vec2 dist=min(f,1.0-f);
		float bordo=min(dist.x,dist.y)*0.5;
		float fuga=1.0-smoothstep(0.004,0.008+px*0.5,bordo);
		if(zona==2){
			c*=1.0-0.55*fuga;
			r=0.32+0.47*fuga;
		}else if(zona==3){
			float trama=mix(p.x,p.y,mod(floor(2.0*p.x)+floor(2.0*p.y),2.0));
			c*=1.0-0.21*fuga+0.11*sin(trama*231.0)*(1.0-smoothstep(0.008,0.042,px));
		}else if(zona==4){
			float vite=1.0-smoothstep(0.011,0.018+px*0.25,length(dist*0.5-vec2(0.047)));
			c*=1.0-0.61*vite;
			r=0.39+0.16*g;
		}
		rilievo=0.23;
	}
	float vernice=smoothstep(0.20,0.46,n*0.48+g*0.33+fine*1.33);
	c*=clamp(1.0+usura*1.36,0.22,1.35);
	c*=1.0+fine*0.85;
	r=mix(r,0.31,clamp(-usura*1.75,0.0,0.88));
	c=mix(c,vec3(0.68,0.406,0.047)*(0.8+0.35*n),d.g*vernice);
	c=mix(c,vec3(0.72,0.70,0.58),d.b*vernice);
	r=clamp(r+fine*0.44-0.12*max(d.g,d.b),0.09,0.99);
	pendio=vec3(pori.x-0.5,0.0,pori.y-0.5)*rilievo;
}

void muratura_mag(inout vec3 c,inout float r,inout vec3 pendio,vec3 pos,vec3 norm){
	bool fianco=abs(norm.x)>0.5;
	vec2 p=norm.y>0.5?pos.xz:(fianco?pos.zy:pos.xy);
	vec3 t=texture(grana,p*0.76).rgb;
	float n=vn(p*vec2(11.0,1.8));
	c*=0.82+0.30*n+(t.b-0.5)*1.12;
	if(norm.y>0.5){
		vec2 a=fract(pos.xz);
		float bordo=min(min(a.x,1.0-a.x),min(a.y,1.0-a.y));
		c*=mix(0.51,1.0,smoothstep(0.002,0.014,bordo));
		pendio=vec3(t.x-0.5,0.0,t.y-0.5)*0.66;
	}else{
		float colatura=smoothstep(0.56,0.82,n+t.b*0.16)*smoothstep(0.18,0.96,p.y);
		c=mix(c,c*vec3(0.57,0.48,0.38),colatura);
		vec2 b=p*vec2(3.2,7.5);
		b.x+=0.5*mod(floor(b.y),2.0);
		vec2 uv=fract(b);
		float vicino=min(uv.x*2.35,uv.y);
		float fuga=1.0-smoothstep(0.07,0.135,vicino+(t.b-0.5)*0.16);
		bool ufficio=pos.x>17.02 && pos.x<22.98 && pos.z>3.02 && pos.z<13.98;
		if(!ufficio){
			c*=1.0-0.36*fuga+0.21*smoothstep(0.84,1.0,uv.y);
			c=mix(c,vec3(0.22,0.185,0.15),0.35*smoothstep(0.62,0.84,t.b));
		}
		vec2 g=(t.rg-0.5)*0.72;
		if(!ufficio)g.y+=0.13*fuga-0.09*smoothstep(0.86,1.0,uv.y);
		pendio=fianco?vec3(0.0,g.y,g.x):vec3(g.x,g.y,0.0);
	}
	r=clamp(r+0.45*(t.b-0.5),0.22,1.0);
}
