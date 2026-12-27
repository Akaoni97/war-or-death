// BE-020. Coordinate locali, così anche il materiale segue il riparo che cade.
instance uniform float officina = 0.0;
uniform sampler2D marcature : source_color, filter_linear_mipmap_anisotropic, repeat_disable;

void timbro(inout vec3 c,vec2 uv,vec2 centro,vec2 dim,vec2 casella,float usura,float px){
	vec2 t=(uv-centro)/dim+0.5;
	t.y=1.0-t.y;
	if(min(t.x,t.y)>0.0 && max(t.x,t.y)<1.0){
		vec4 decal=textureLod(marcature,(casella+t)*0.5,max(0.0,log2(max(0.001,px*280.0/dim.x))));
		float segno=decal.a*smoothstep(0.14,0.44,usura)*(1.0-smoothstep(dim.y*0.16,dim.y*0.42,px));
		c=mix(c,decal.rgb*0.86,segno*0.97);
	}
}

void finiture(inout vec3 c,inout float r,vec3 p,float px,float grigio,float metallo,float bordo,vec3 faccia){
	vec3 a=abs(faccia);
	bool sopra=a.y>max(a.x,a.z);
	bool fianco=!sopra && a.x>a.z;
	vec2 uv=sopra?vec2(p.x,-p.z):(fianco?vec2(p.z*sign(faccia.x),p.y):vec2(-p.x*sign(faccia.z),p.y));
	vec3 t=texture(grana,uv*0.94).rgb;
	float segni=smoothstep(0.48,0.77,t.b+bordo*0.22+0.14*(grigio-0.5));
	float vis=1.0-smoothstep(0.008,0.042,px);
	float base=1.0-smoothstep(0.03,0.31,p.y+0.12*(t.b-0.5));
	float sporco=grigio*0.46+t.b*0.54;
	float striscia=texture(grana,uv*vec2(0.19,7.3)).b;
	float graffi=smoothstep(0.62,0.76,striscia)*vis;
	// BE-027. Materiali condivisi, senza le tracce del pavimento del deposito.
	if(officina>=8.0){
		float spigolo=smoothstep(0.52,0.92,bordo);
		float scalfito=spigolo*smoothstep(0.44,0.74,t.b);
		float grana_fine=(t.b-0.5)*vis;
		if(officina==8.0 && metallo<0.44){
			float fibra=sin(uv.y*129.0+2.6*t.b+sin(uv.x*13.0+uv.y*4.0));
			c*=1.0+vis*(0.092*fibra+0.53*(striscia-0.5));
			c=mix(c,vec3(0.44,0.29,0.16),0.38*scalfito+0.16*graffi);
			r=mix(r,0.68+0.18*t.b,0.65);
		}else if(officina==9.0){
			// Smalto sanitario e segni di lavaggio.
			c*=1.0+0.33*grana_fine;
			c=mix(c,vec3(0.19,0.24,0.26),0.48*scalfito+0.075*graffi);
			r=clamp(r*0.78+0.18*segni+0.11*graffi,0.21,0.86);
		}else if(officina==10.0){
			float trama=sin(uv.x*210.0)*sin(uv.y*187.0);
			c*=0.97+0.6*grana_fine+0.16*trama*(1.0-smoothstep(0.006,0.014,px));
			c=mix(c,vec3(0.32,0.22,0.12),base*segni*0.38);
			r=0.93;
		}else if(officina==11.0){
			float pori=smoothstep(0.62,0.76,texture(grana,uv*3.1).b);
			c*=0.99+0.68*grana_fine-0.32*pori*vis+0.15*scalfito;
			r=0.88+0.1*segni;
		}else if(officina==12.0){
			c*=1.0+0.38*grana_fine;
			c=mix(c,vec3(0.45,0.38,0.26),scalfito*0.26+graffi*0.12);
			r=clamp(r+0.25*grana_fine,0.29,0.9);
		}else{
			float colata=texture(grana,uv*vec2(4.5,0.23)).b;
			float ruggine=smoothstep(0.61,0.86,colata+base*0.08+spigolo*0.09);
			c*=1.0+0.45*grana_fine;
			c=mix(c,vec3(0.29,0.102,0.037),0.32*ruggine+0.19*scalfito);
			c+=vec3(0.058)*graffi;
			r=clamp(r+0.21*ruggine-0.14*graffi,0.15,0.98);
		}
		c*=1.0-base*0.18;
		return;
	}
	// I sacchi sul pallet sono tela, non assi: si riconoscono dal colore, meno carico del legno.
	bool tela=officina==1.0 && metallo<0.44 && c.r>c.b*1.15 && c.r<c.b*2.2;
	if(tela){
		float trama=sin(uv.x*210.0)*sin(uv.y*187.0);
		c*=0.97+0.6*(t.b-0.5)*vis+0.16*trama*(1.0-smoothstep(0.006,0.014,px));
		r=0.93;
	}else if(officina==1.0 && metallo<0.44){
		float vena=uv.y*112.0+sin(uv.x*10.0+uv.y*7.0)+t.b*1.6;
		float fibra=sin(vena)+0.48*sin(vena*2.85);
		c*=1.02+vis*(0.14*fibra+0.8*(striscia-0.5));
		c=mix(c,vec3(0.49,0.31,0.14),graffi*0.48+0.14*segni);
		r=0.78+0.15*t.b;
		if(sopra) timbro(c,uv,vec2(-0.15,-0.085),vec2(0.25,0.104),vec2(0,1),t.b,px);
		else if(abs(uv.x)<0.345){
			float clavo=length(vec2(abs(uv.x)-0.301,mod(uv.y,0.175)-0.088));
			c=mix(c,vec3(0.043,0.035,0.023),1.0-smoothstep(0.009,0.014+px,clavo));
		}
	}else{
		vec3 ossido=vec3(0.32,0.104,0.037);
		float riga=texture(grana,uv*vec2(3.9,0.17)).b;
		c*=0.91+0.24*grigio;
		c+=vec3(0.016,0.019,0.022)*(0.4+sporco);
		c=mix(c,ossido,clamp(segni*(0.1+base*0.65+bordo*0.25),0.0,0.73));
		c=mix(c,vec3(0.39,0.375,0.334),graffi*(0.16+0.52*bordo));
		r=mix(r,0.78,segni);
		if(officina==2.0){
			// Contenitori: colature dalla cornice, rivetti e fascia riflettente.
			c*=1.0-0.41*smoothstep(0.49,0.72,riga)*smoothstep(0.4,1.58,p.y);
			if(!sopra){
				float dist=min(abs(p.y-0.135),abs(p.y-1.482));
				float dado=length(vec2(mod(uv.x+0.08,0.24)-0.12,dist));
				c=mix(c,vec3(0.41,0.36,0.27),1.0-smoothstep(0.012,0.02+px,dado));
				if(abs(p.y-0.24)<0.035 && fract(uv.x*1.8)<0.58) c=mix(c,vec3(0.89,0.65,0.28),sporco);
				timbro(c,uv,vec2(fianco?0.98:0.31,1.108),vec2(0.90,0.44),vec2(1,0),t.b,px);
				timbro(c,uv,vec2(fianco?-1.40:-0.50,0.76),vec2(0.37,0.19),vec2(1,1),t.b,px);
			}
		}else if(officina==3.0 && !sopra){
			if(abs(p.y-0.36)<0.054)c=mix(c,vec3(0.87,0.64,0.23),0.38+0.43*t.b);
			c*=1.0-0.36*smoothstep(0.5,0.67,riga);
		}else if(officina==4.0 && !sopra){
			if(c.r>c.g*1.8 && c.g<0.1){
				float testa=length(vec2(mod(uv.x,0.45)-0.22,mod(p.y,0.51)-0.09));
				c=mix(c,vec3(0.45),1.0-smoothstep(0.013,0.021+px,testa));
			}
			if(!fianco && c.r>c.b*1.7 && c.g>0.065 && abs(p.z)>0.14 && uv.x>0.05){
				vec2 cell=vec2(mod(uv.x+0.22,0.46),mod(p.y,0.51));
				timbro(c,cell,vec2(0.25,0.28),vec2(0.113,0.061),vec2(0,1),t.b,px);
			}
		}else if(officina==5.0){
			if(!sopra && p.y>0.245 && p.y<0.32 && c.r>0.21){
				float chevron=smoothstep(0.44,0.53,fract((uv.x+p.y)*8.0));
				c=mix(c,vec3(0.028),chevron*0.87);
			}
			if(fianco) timbro(c,uv,vec2(-0.14*sign(faccia.x),0.429),vec2(0.32,0.155),vec2(0),t.b,px);
		}else if(officina==6.0 && !sopra){
			if(abs(p.y-0.56)<0.037 && abs(uv.x)<2.44){
				c=mix(c,fract(uv.x*2.2)<0.5?vec3(0.81,0.73,0.57):vec3(0.67,0.065,0.024),0.76);
			}
			if(fianco) timbro(c,uv,vec2(0.96*sign(faccia.x),0.89),vec2(0.365,0.174),vec2(0),t.b,px);
		}else if(officina==7.0 && !sopra){
			timbro(c,uv,vec2(0.0,0.44),vec2(0.33,0.17),vec2(1),t.b,px);
		}
	}
	c*=1.0-base*0.24;
}
