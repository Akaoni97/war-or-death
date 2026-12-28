// BE-066/067. Dati lineari periodici: RG pendenze, B rilievo, A macchie.
// Coordinate mondo per raccordare lastre vicine e pareti spezzate.
uniform sampler2D minerali : filter_linear_mipmap, repeat_enable;
uniform float usura_minerale : hint_range(0.0, 1.0) = 1.0;

void finitura_minerale(inout vec3 colore, inout float ruvido, inout vec3 normale,
		vec3 mondo, vec3 asse, mat3 vista, float forza, float piastrelle) {
	if (usura_minerale <= 0.0 || forza <= 0.0) return;
	bool parete = abs(asse.y) < 0.55;
	bool laterale = abs(asse.x) > abs(asse.z);
	vec2 uv = parete ? vec2(laterale ? mondo.z : mondo.x, mondo.y) : mondo.xz;
	vec2 st = uv * (parete ? 0.41 : 0.31);
	vec4 fine = texture(minerali, st);
	vec4 fondo = texture(minerali, mat2(vec2(0.39,0.22),vec2(-0.22,0.39))*st+0.27);
	float peso = forza * usura_minerale * (piastrelle > 0.0 ? 0.61 : 0.86);
	// Mantieni la brillantezza di pozzanghere, vetri e smalti.
	peso *= mix(0.18,1.0,smoothstep(0.05,0.42,ruvido));
	float grumo = fine.b-0.5;
	float velo = fondo.a-0.5;
	float poro = 1.0-smoothstep(0.12,0.37,fine.b);
	float macchia = smoothstep(0.54,0.79,0.63*fondo.a+0.37*fine.a);
	float umido = 0.0;
	if (parete) {
		float umidita_base = 1.0-smoothstep(0.015,0.13+0.28*fondo.a,mondo.y);
		umido = umidita_base*(0.38+fine.a)+macchia*0.52;
	}
	if (piastrelle > 0.0) {
		// Usura delle fughe gia presenti, attenuata quando si allontana la camera.
		vec2 bordo = abs(fract(uv*piastrelle+0.5)-0.5)/piastrelle;
		float fuga = 1.0-smoothstep(0.004,0.028,min(bordo.x,bordo.y));
		umido += (1.0-smoothstep(0.013,0.047,length(fwidth(uv))))*fuga*max(fine.a-0.2,0.0)*1.5;
	}
	float segno = 0.69*grumo+0.47*velo+0.21*(fine.a-0.5)-0.19*poro;
	colore *= max(vec3(0.48),vec3(1.0+peso*segno)-peso*(vec3(0.25,0.27,0.30)*umido+vec3(0.10,0.13,0.16)*macchia));
	ruvido = clamp(ruvido+peso*(0.22*grumo+0.18*velo+0.14*poro-0.20*umido),0.035,1.0);
	vec2 grad = (fine.rg-0.5)*0.34;
	vec3 g = parete ? (laterale ? vec3(0.0,grad.y,grad.x) : vec3(grad,0.0)) : vec3(grad.x,0.0,grad.y);
	normale = normalize(normale-peso*(vista*g));
}
// Smusso dei corsi sfalsati. Il passo viene dallo shader della mappa.
void bordo_laterizio(inout vec3 colore, inout vec3 normale, vec2 pos, vec2 passo,
		float copertura, vec3 asse, mat3 vista) {
	vec2 b = pos*passo;
	float peso = usura_minerale*copertura*(1.0-smoothstep(0.009,0.038,length(fwidth(pos))));
	b.x += 0.5*mod(floor(b.y),2.0);
	vec2 d = fract(b);
	vec2 lato = (1.0-smoothstep(vec2(0.0),vec2(0.013),abs(d-vec2(0.058,0.123))/passo))
		-(1.0-smoothstep(vec2(0.0),vec2(0.009),(1.0-d)/passo));
	colore *= 1.0-peso*(lato.y*0.19+lato.x*0.11);
	vec3 g = abs(asse.x)>0.5 ? vec3(0.0,lato.y,lato.x) : vec3(lato,0.0);
	normale = normalize(normale-0.18*peso*(vista*g));
}
