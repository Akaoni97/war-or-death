shader_type spatial;
render_mode cull_disabled;
// I muri del Comando (comando_muri.gd): un materiale per tipo, la tinta sta nel colore del vertice (gia lineare). Macchie e fughe seguono il posto nel mondo.
uniform int tipo = 0; // 0 intonaco 1 pietra 2 assi 3 coppi 4 terra 5 legno base 6 tinta 7 mattone 8 pino 9 bandiera
uniform float elmetto = 0.0; // un pezzo sferico, senza colori suoi
uniform sampler2D stemma : source_color, hint_default_black;
varying vec3 w; varying vec3 n; varying vec3 tinta;
float h2(vec2 p){ p = fract(p*vec2(0.1031,0.1130)); p += dot(p,p.yx+33.33); return fract((p.x+p.y)*p.x*7.31+p.y); }
float vn(vec2 p){ vec2 i=floor(p); vec2 f=fract(p); f=f*f*(3.-2.*f); return mix(mix(h2(i),h2(i+vec2(1,0)),f.x),mix(h2(i+vec2(0,1)),h2(i+vec2(1,1)),f.x),f.y); }
float fb(vec2 p){ return vn(p)*.5+vn(p*2.1+3.)*.3+vn(p*4.7+9.)*.2; }
void vertex(){ tinta = mix(COLOR.rgb, vec3(0.05, 0.065, 0.04), elmetto); if(tipo==9){ VERTEX.z += sin(VERTEX.x*5.0+0.6-TIME*2.4)*0.09*(VERTEX.x+0.75); VERTEX.y -= 0.05*(VERTEX.x+.75)*(VERTEX.x+.75); } w=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz; n=normalize((MODEL_MATRIX*vec4(NORMAL,0.)).xyz); }
vec3 mattoni(vec2 p, out float fuga){ p*=vec2(4.0,9.0); float r=floor(p.y); p.x+=mod(r,2.)*.5; vec2 f=fract(p); fuga=max(smoothstep(.06,.0,min(f.x,1.-f.x)),smoothstep(.14,.02,min(f.y,1.-f.y))); return mix(vec3(.17,.08,.055),vec3(.27,.14,.095),h2(vec2(floor(p.x),r)))*(.8+.4*vn(p*4.)); }
void fragment(){
	vec3 a=abs(n); vec2 p = a.y>.6 ? w.xz : (a.x>a.z ? w.zy : w.xy); vec3 c=tinta; float r=.9; float g=fb(p*3.); float fine=vn(p*38.); float gr=0.;
	if(tipo==0){ c=tinta*(.72+.42*g)*(.93+.14*fine); float col=smoothstep(.55,.95,vn(vec2(p.x*5.,p.y*.5))); c*=1.-.25*col; float m=fb(p*1.15+7.); if(m>.645&&a.y<.6){ float f; vec3 b=mattoni(p,f); b=mix(b,vec3(.36,.33,.29),f); c=mix(c,b,smoothstep(.645,.657,m)); c*=1.-.45*smoothstep(.025,.0,abs(m-.651)); } }
	else if(tipo==1){ vec2 q=p*vec2(2.6,4.6); float rr=floor(q.y); q.x+=h2(vec2(rr,3.))*2.; vec2 f=fract(q); float e=min(min(f.x,1.-f.x)*1.6,min(f.y,1.-f.y)); float id=h2(vec2(floor(q.x),rr)); c=mix(vec3(.125,.115,.10),vec3(.27,.245,.205),id)*(.75+.5*g); c=mix(vec3(.055,.05,.045),c,smoothstep(.02,.13,e)); c=mix(c,vec3(.13,.17,.07),.55*smoothstep(.55,.8,fb(p*1.7+20.))*(a.y>.6?1.:.45)); }
	else if(tipo==2){ vec2 q=vec2(p.x*.7,p.y*4.4); float rr=floor(q.y); float f=fract(q.y); c=tinta*(.65+.55*h2(vec2(rr,floor(q.x+h2(vec2(rr,1.))*3.))))*(.72+.5*vn(vec2(p.x*3.,p.y*60.))); c*=smoothstep(.0,.07,min(f,1.-f))*.75+.25; r=.7; c*=.85+.3*g; }
	else if(tipo==3){ vec2 q=UV; float x=fract(q.x); float y=fract(q.y); float id=h2(floor(q)); float o=sin(x*3.14159); c=mix(vec3(.27,.10,.055),vec3(.47,.215,.12),id)*(.32+.85*o)*(.55+.5*smoothstep(0.,.35,y)); c=mix(c,vec3(.15,.16,.09),.6*smoothstep(.56,.8,fb(q*.35+4.))); c*=.8+.4*fine; }
	else if(tipo==4){ float e=fb(w.xz*.55+2.); c=mix(vec3(.225,.165,.105),vec3(.33,.255,.17),fb(w.xz*2.2)); float erba=smoothstep(.50,.62,e+.18*(fb(w.xz*3.)-.5)+.10*smoothstep(4.,7.5,abs(w.x))-.22*smoothstep(2.3,.6,abs(w.x-4.2-.25*sin(w.z*.8)))); c=mix(c,mix(vec3(.085,.115,.045),vec3(.16,.18,.075),vn(w.xz*17.)),erba); float s=abs(abs(w.x-4.2-.25*sin(w.z*.8))-.36); c*=1.-.45*smoothstep(.17,.05,s)*(.6+.4*step(.5,fract(w.z*4.5)))*step(1.9,w.z); c*=.8+.4*fine; if(a.y<.6) c=mix(vec3(.15,.10,.065),vec3(.24,.17,.11),fb(p*vec2(1.5,7.)))*(.7+.6*fine); }
	else if(tipo==5){ float v=vn(vec2(p.x*.6,p.y*16.)); c=mix(vec3(.085,.042,.02),vec3(.20,.105,.052),v)*(.8+.4*vn(vec2(p.x*2.,p.y*70.))); r=.42; }
	else if(tipo==6){ c=tinta*(.78+.44*g)*(.92+.16*fine); r=.75; }
	else if(tipo==7){ float f; c=mattoni(p,f); c=mix(c,vec3(.33,.30,.26),f); }
	else if(tipo==8){ c=mix(vec3(.022,.055,.03),vec3(.065,.125,.055),vn(p*9.))*(.7+.6*fine); }
	else if(tipo==9){ c=mix(vec3(.07,.085,.06),vec3(.10,.12,.08),g); vec4 s=texture(stemma,(UV-vec2(.5))*vec2(1.7,1.13)+vec2(.5)); vec2 u=abs(UV-.5); c=mix(c,s.rgb,s.a*step(max(u.x*1.7,u.y*1.13),.5)); c*=.85+.3*sin(UV.x*7.+.8)*.5+.1; }
	ALBEDO=c; ROUGHNESS=r; SPECULAR=.25;
}
